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
## Por ahora cabe una sola vaca: la leche y las noches sin ordeñar son del corral.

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


func _init(datos_instalacion: InstalacionData = null, buscar_raza := Callable()) -> void:
	super(datos_instalacion, buscar_raza)


## La vaca del corral, o null si todavía no ha llegado.
func vaca() -> AnimalSim:
	return animales[0] if not animales.is_empty() else null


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
	if leche <= 0:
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
	pasar_dia_animales()
	for animal in animales:
		var ficha := raza_de(animal)
		if ficha == null:
			continue
		if noches_sin_ordenar > 0 and animal.quedar_sin_ordenar(ficha, noches_sin_ordenar, azar):
			mastitis_anoche = true
		leche += animal.producir(ficha, azar)
		calidad = ficha.calidad(animal.indice_calidad())
		if animal.comio_hoy:
			bonigas = mini(instalacion.max_bonigas, bonigas + 1)
	cambio.emit()


## Diana recoge una boñiga (quien llama la pone en la mochila). False si no hay.
func recoger_boniga() -> bool:
	if bonigas <= 0:
		return false
	bonigas -= 1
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
	return datos


func cargar(datos: Dictionary) -> void:
	cargar_base(datos, "vacas")
	leche = int(datos.get("leche", 0))
	calidad = StringName(datos.get("calidad", "corriente"))
	noches_sin_ordenar = int(datos.get("noches_sin_ordenar", 0))
	ordenada_hoy = bool(datos.get("ordenada_hoy", false))
	bonigas = int(datos.get("bonigas", 0))
	leche_perdida = 0
	mastitis_anoche = false
	cambio.emit()


func _nombre_generico() -> String:
	return "Vaca"
