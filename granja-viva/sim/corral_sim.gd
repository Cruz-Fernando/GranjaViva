class_name CorralSim
extends InstalacionSim
## El corral de Lucero: la vaca, su comedero de pasto, su bebedero y la leche
## que hay por ordeñar. Lo del comedero y el bebedero es común con el gallinero
## y está en InstalacionSim.
##
## Cada noche (nuevo_dia) la vaca come y bebe, pasa su día (AnimalSim.pasar_dia)
## y produce leche con la fórmula del diseño: Potencial × Nutrición × Salud ×
## Bienestar. Esa leche queda lista para ordeñar al día siguiente, una vez.
## La calidad (corriente, buena, excelente) sale de cómo está la vaca esa noche
## (RazaData.calidad).
##
## Leche sin ordeñar (docs/historia.md, labores: "se pierde el producto del día;
## riesgo de mastitis si no se ordeña"): en la noche se pierde, la salud baja un
## poco y hay una probabilidad de mastitis que crece con las noches seguidas sin
## ordeñar (AnimalSim.quedar_sin_ordenar). Con mastitis no da leche y se cura con
## unos días de cuidado, como cualquier enfermedad. Nunca muere.
##
## Por ahora cabe una sola vaca adulta: la leche y las noches sin ordeñar son del
## corral. Su cría (Aurora, que nace en el corral; ver AnimalesSim) no ocupa ese
## puesto. El primer día la leche de la madre es calostro: Diana lo ordeña y se lo
## da a la cría (dar_calostro). Si no, la cría amanece débil. Mientras lacta, la
## cría se toma parte de la leche (RazaData.leche_para_cria) y no come del pesebre.

## Litros listos para ordeñar (los produjo anoche).
var leche: int = 0
## Calidad de esa leche: &"corriente", &"buena" o &"excelente".
var calidad: StringName = &"corriente"
## Diana ya ordeñó hoy (se borra en la noche).
var ordenada_hoy: bool = false
## Litros que se perdieron anoche por no ordeñar (para avisar).
var leche_perdida: int = 0
## Noches seguidas en que la leche se quedó sin ordeñar.
var noches_sin_ordenar: int = 0
## Si anoche le dio mastitis por no ordeñarla (para avisar).
var mastitis_anoche: bool = false
## Boñigas en el suelo del corral por recoger (para la compostera). Sale una por
## noche que la vaca comió, hasta InstalacionData.max_bonigas.
var bonigas: int = 0
## Boñigas que Diana ha recogido desde el principio (con 3 aprende la compostera).
var bonigas_recogidas: int = 0
## La leche de hoy es calostro: es para la cría que nació anoche, no para la mochila.
var calostro: bool = false
## Si anoche una cría se quedó sin calostro (para avisar).
var cria_sin_calostro_anoche: bool = false


func _init(datos_instalacion: InstalacionData = null, buscar_raza := Callable()) -> void:
	super(datos_instalacion, buscar_raza)


## La vaca del corral (la adulta, no su cría), o null si todavía no ha llegado.
func vaca() -> AnimalSim:
	for animal in animales:
		if animal.madre == "":
			return animal
	return animales[0] if not animales.is_empty() else null


## Las crías nacidas en el corral.
func crias() -> Array[AnimalSim]:
	var lista: Array[AnimalSim] = []
	for animal in animales:
		if animal.madre != "":
			lista.append(animal)
	return lista


## La cría que todavía no ha tomado calostro (o null).
func cria_sin_calostro() -> AnimalSim:
	for cria in crias():
		if not cria.tomo_calostro and cria.edad_dias == 0:
			return cria
	return null


## Hay calostro para darle a la cría recién nacida.
func hay_calostro() -> bool:
	return calostro and leche > 0 and cria_sin_calostro() != null


## Diana ordeña el calostro y se lo da a la cría. Cuenta como el ordeño del día.
## Devuelve false si no hay calostro o no hay cría que lo necesite.
func dar_calostro() -> bool:
	if not hay_calostro():
		return false
	cria_sin_calostro().tomo_calostro = true
	leche = 0
	calostro = false
	noches_sin_ordenar = 0
	ordenada_hoy = true
	cambio.emit()
	return true


## El objeto que llega a la mochila al ordeñar: "leche_buena"...
func objeto_leche() -> StringName:
	var ficha := raza_de(vaca()) if vaca() else null
	var producto := String(ficha.producto) if ficha else "leche"
	return StringName("%s_%s" % [producto, calidad])


func hay_leche() -> bool:
	return leche > 0


## Diana ordeña (sin eñe en el código): devuelve los litros y deja el corral sin
## leche hasta mañana. 0 si no hay nada que ordeñar. Quien llama pone la leche
## en la mochila con objeto_leche() (y antes mira si cabe).
func ordenar() -> int:
	if leche <= 0 or hay_calostro():
		return 0
	var litros := leche
	leche = 0
	noches_sin_ordenar = 0
	ordenada_hoy = true
	cambio.emit()
	return litros


## Pasa la noche: se pierde la leche sin ordeñar (con su riesgo), la vaca come,
## bebe y pasa su día, y produce la leche de mañana.
func nuevo_dia() -> void:
	leche_perdida = leche
	leche = 0
	noches_sin_ordenar = noches_sin_ordenar + 1 if leche_perdida > 0 else 0
	mastitis_anoche = false
	ordenada_hoy = false
	calostro = false
	_cuidar_recien_nacidas()
	pasar_dia_animales()
	for animal in animales:
		var ficha := raza_de(animal)
		if ficha == null:
			continue
		# Solo la adulta da leche (y le puede dar mastitis): la cría no se ordeña.
		if animal.madre != "" and animal.edad_dias < ficha.edad_produccion_dias:
			continue
		if noches_sin_ordenar > 0 and animal.quedar_sin_ordenar(ficha, noches_sin_ordenar, azar):
			mastitis_anoche = true
		leche += animal.producir(ficha, azar)
		calidad = ficha.calidad(animal.indice_calidad())
		if animal.comio_hoy:
			bonigas = mini(instalacion.max_bonigas, bonigas + 1)
	leche = maxi(0, leche - _leche_de_las_crias())
	cambio.emit()


## Diana recoge una boñiga (quien llama la pone en la mochila). False si no hay.
func recoger_boniga() -> bool:
	if bonigas <= 0:
		return false
	bonigas -= 1
	bonigas_recogidas += 1
	cambio.emit()
	return true


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	var datos := guardar_base("vacas")
	datos["leche"] = leche
	datos["calidad"] = String(calidad)
	datos["noches_sin_ordenar"] = noches_sin_ordenar
	datos["ordenada_hoy"] = ordenada_hoy
	datos["bonigas"] = bonigas
	datos["bonigas_recogidas"] = bonigas_recogidas
	datos["calostro"] = calostro
	return datos


func cargar(datos: Dictionary) -> void:
	cargar_base(datos, "vacas")
	leche = int(datos.get("leche", 0))
	calidad = StringName(datos.get("calidad", "corriente"))
	noches_sin_ordenar = int(datos.get("noches_sin_ordenar", 0))
	ordenada_hoy = bool(datos.get("ordenada_hoy", false))
	bonigas = int(datos.get("bonigas", 0))
	bonigas_recogidas = int(datos.get("bonigas_recogidas", 0))
	calostro = bool(datos.get("calostro", false))
	cria_sin_calostro_anoche = false
	leche_perdida = 0
	mastitis_anoche = false
	cambio.emit()


func _nombre_generico() -> String:
	return "Vaca"


## La cría que nació anoche y hoy no tomó calostro amanece débil (salud y bienestar
## bajan según su raza). Corre antes de pasar el día, cuando todavía tiene 0 días.
func _cuidar_recien_nacidas() -> void:
	cria_sin_calostro_anoche = false
	for cria in crias():
		var ficha := raza_de(cria)
		if ficha == null or cria.tomo_calostro or cria.edad_dias > 0:
			continue
		cria.salud = clampf(cria.salud - ficha.salud_baja_sin_calostro, 0.0, 1.0)
		cria.bienestar = clampf(cria.bienestar - ficha.bienestar_baja_sin_calostro, 0.0, 1.0)
		cria_sin_calostro_anoche = true


## Litros de esta noche que se toman las crías que lactan.
func _leche_de_las_crias() -> int:
	var litros := 0
	for cria in crias():
		var ficha := raza_de(cria)
		if cria.es_lactante(ficha):
			litros += ficha.leche_para_cria
	return litros
