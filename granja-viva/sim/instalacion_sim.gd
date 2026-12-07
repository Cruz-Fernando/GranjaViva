class_name InstalacionSim
extends RefCounted
## Lo que comparten el gallinero y el corral: los animales que viven ahí, el
## comedero, el bebedero y cómo se reparte la comida cada noche.
## GallineroSim y CorralSim heredan de aquí y solo agregan lo suyo (huevos, leche).
##
## El comedero mezcla lo que se le eche: guarda cuánto alimento hay y el promedio
## de sus nutrientes. Al comer, el promedio no cambia.
##
## Mejoras (MejoraData, data/mejoras/): el nidal, el comedero de tolva y el kit de
## flotador. Se guardan por id en [member mejoras] y sus efectos se suman aquí:
## capacidad_comedero(), el bebedero que se llena solo cada noche, noches_huevos()
## y bienestar_extra().

## Cambió algo que se ve: animales, comedero, bebedero o lo que hay por recoger.
signal cambio

var instalacion: InstalacionData
var animales: Array[AnimalSim] = []
## Unidades de alimento en el comedero y sus nutrientes promedio.
var alimento: float = 0.0
var energia: float = 0.0
var proteina: float = 0.0
var fibra: float = 0.0
## Unidades de agua en el bebedero.
var agua: float = 0.0
## Ids de las mejoras puestas (MejoraData.id). En la Fase 1 no se quitan.
var mejoras: Array[StringName] = []
## El azar de la producción. Las pruebas le ponen una semilla para que den siempre igual.
var azar := RandomNumberGenerator.new()

## Recibe un id de raza y devuelve su RazaData (o null).
var _buscar_raza: Callable


func _init(datos_instalacion: InstalacionData = null, buscar_raza := Callable()) -> void:
	instalacion = datos_instalacion if datos_instalacion else InstalacionData.new()
	_buscar_raza = buscar_raza
	azar.randomize()


func raza_de(animal: AnimalSim) -> RazaData:
	return _buscar_raza.call(animal.raza) if _buscar_raza.is_valid() else null


func esta_vacio() -> bool:
	return animales.is_empty()


## Sitio para animales que llegan. Las crías nacidas aquí no ocupan el puesto de
## una adulta: el corral de Lucero tiene sitio para ella y su ternera.
func espacio_libre() -> int:
	var adultos := 0
	for animal in animales:
		if animal.madre == "":
			adultos += 1
	return maxi(0, instalacion.capacidad - adultos)


## Mete un animal. Devuelve false si ya no cabe.
func agregar(animal: AnimalSim) -> bool:
	if espacio_libre() == 0:
		return false
	animales.append(animal)
	cambio.emit()
	return true


func buscar(id: String) -> AnimalSim:
	for animal in animales:
		if animal.id == id:
			return animal
	return null


## Un nombre de la lista de la raza que ningún animal de aquí tenga todavía.
## Si ya se usaron todos, repite con número ("Pinta 2").
func nombre_libre(ficha: RazaData) -> String:
	var usados := {}
	for animal in animales:
		usados[animal.nombre] = true
	var lista := ficha.nombres if ficha and not ficha.nombres.is_empty() else PackedStringArray([_nombre_generico()])
	for vuelta in range(1, 100):
		for base in lista:
			var nombre := base if vuelta == 1 else "%s %d" % [base, vuelta]
			if not usados.has(nombre):
				return nombre
	return lista[0]


## Cuánto alimento cabe en el comedero, con la tolva si la tiene.
func capacidad_comedero() -> float:
	var total := instalacion.capacidad_comedero
	for ficha in fichas_mejoras():
		total += ficha.capacidad_comedero_extra
	return total


## Cuánto alimento más cabe en el comedero.
func espacio_comedero() -> float:
	return maxf(0.0, capacidad_comedero() - alimento)


## Tiene puesta esa mejora (&"nidal", &"comedero_tolva", &"kit_flotador").
func tiene(id_mejora: StringName) -> bool:
	return id_mejora in mejoras


## Se puede poner: sirve en esta instalación y todavía no la tiene.
func acepta_mejora(ficha: MejoraData) -> bool:
	return ficha != null and ficha.sirve_en(instalacion.id) and not tiene(ficha.id)


## Pone una mejora. Devuelve false si no sirve aquí o ya la tiene (va una de cada una).
func poner_mejora(ficha: MejoraData) -> bool:
	if not acepta_mejora(ficha):
		return false
	mejoras.append(ficha.id)
	cambio.emit()
	return true


## Las fichas de las mejoras puestas (las que ya no existan en data/ se saltan).
func fichas_mejoras() -> Array[MejoraData]:
	var fichas: Array[MejoraData] = []
	for id_mejora in mejoras:
		var ficha := MejoraData.por_id(id_mejora)
		if ficha:
			fichas.append(ficha)
	return fichas


## El bebedero se llena solo cada noche (el flotador).
func bebedero_automatico() -> bool:
	for ficha in fichas_mejoras():
		if ficha.llena_bebedero:
			return true
	return false


## Noches que aguantan los huevos sin recoger: 1, o más con el nidal.
func noches_huevos() -> int:
	var noches := 1
	for ficha in fichas_mejoras():
		noches = maxi(noches, ficha.noches_huevos)
	return noches


## Bienestar extra cada noche bien cuidada (anidar, con el nidal).
func bienestar_extra() -> float:
	var extra := 0.0
	for ficha in fichas_mejoras():
		extra += ficha.bienestar_extra
	return extra


## Echa alimento al comedero, de a unidades enteras. Devuelve cuántas entraron
## (0 si no es alimento o si el comedero está lleno).
func echar_alimento(item: ItemData, cuantos := 1) -> int:
	if item == null or not item.es_alimento() or cuantos <= 0:
		return 0
	var entran := mini(cuantos, floori(espacio_comedero() + 0.0001))
	if entran <= 0:
		return 0
	var total := alimento + entran
	energia = (energia * alimento + item.energia * entran) / total
	proteina = (proteina * alimento + item.proteina * entran) / total
	fibra = (fibra * alimento + item.fibra * entran) / total
	alimento = total
	cambio.emit()
	return entran


func bebedero_lleno() -> bool:
	return agua >= instalacion.capacidad_bebedero


## Cuántas cargas de regadera (unidades enteras) le faltan al bebedero.
func agua_que_falta() -> int:
	return maxi(0, ceili(instalacion.capacidad_bebedero - agua - 0.0001))


## Echa hasta [param cargas] cargas de agua (las de la regadera), sin pasarse del
## borde, y devuelve cuántas usó (0 si ya estaba lleno). Con -1 lo llena todo.
## Una carga es una unidad de agua del bebedero (docs/diseno/objetos/regadera.md).
func llenar_bebedero(cargas := -1) -> int:
	var usadas := agua_que_falta()
	if cargas >= 0:
		usadas = mini(usadas, cargas)
	if usadas <= 0:
		return 0
	agua = minf(instalacion.capacidad_bebedero, agua + usadas)
	cambio.emit()
	return usadas


## Cuántos días alcanza lo del comedero para los animales de ahora (0 si no hay).
func dias_de_alimento() -> float:
	var necesita := 0.0
	for animal in animales:
		var ficha := raza_de(animal)
		if ficha:
			necesita += ficha.consumo_diario
	return alimento / necesita if necesita > 0.0 else 0.0


## La comida y el agua de la noche: todos comen y beben de lo que haya (si no
## alcanza, todos reciben la misma parte) y luego cada uno pasa su día
## (AnimalSim.pasar_dia). Las subclases lo llaman en su nuevo_dia().
func pasar_dia_animales() -> void:
	var necesita_comida := 0.0
	var necesita_agua := 0.0
	for animal in animales:
		var ficha := raza_de(animal)
		if ficha and come_del_comedero(animal, ficha):
			necesita_comida += ficha.consumo_diario
			necesita_agua += ficha.agua_diaria
	# El flotador llena el bebedero antes de que beban.
	if bebedero_automatico():
		agua = maxf(agua, instalacion.capacidad_bebedero)
	var fraccion_comida := _fraccion(alimento, necesita_comida)
	var fraccion_agua := _fraccion(agua, necesita_agua)
	# Lo que comen tiene los nutrientes de antes de vaciarse el comedero.
	var racion := [energia, proteina, fibra]
	alimento = maxf(0.0, alimento - necesita_comida * fraccion_comida)
	agua = maxf(0.0, agua - necesita_agua * fraccion_agua)
	if alimento < 0.0001:
		_vaciar_comedero()

	var extra := bienestar_extra()
	for animal in animales:
		var ficha := raza_de(animal)
		if ficha == null:
			continue
		var factor := ficha.factor_racion(racion[0], racion[1], racion[2]) if fraccion_comida > 0.0 else 0.0
		# La cría que lacta toma leche: le va bien si a la madre le alcanzó la comida.
		if not come_del_comedero(animal, ficha):
			factor = 1.0 if fraccion_comida > 0.0 else 0.0
		animal.pasar_dia(ficha, fraccion_comida, fraccion_agua, factor, extra)


## Come del comedero y bebe del bebedero. Una cría que lacta no: toma leche de la madre.
func come_del_comedero(animal: AnimalSim, ficha: RazaData) -> bool:
	return not animal.es_lactante(ficha)


## Los animales, el comedero y el bebedero para el guardado (solo tipos de JSON).
## [param clave] es el nombre de la lista ("gallinas", "vacas").
func guardar_base(clave: String) -> Dictionary:
	var lista := []
	for animal in animales:
		lista.append(animal.guardar())
	var ids := []
	for id_mejora in mejoras:
		ids.append(String(id_mejora))
	return {
		clave: lista, "alimento": alimento, "energia": energia, "proteina": proteina,
		"fibra": fibra, "agua": agua, "mejoras": ids,
	}


func cargar_base(datos: Dictionary, clave: String) -> void:
	animales.clear()
	for d: Dictionary in datos.get(clave, []):
		animales.append(AnimalSim.desde(d))
	alimento = float(datos.get("alimento", 0.0))
	energia = float(datos.get("energia", 0.0))
	proteina = float(datos.get("proteina", 0.0))
	fibra = float(datos.get("fibra", 0.0))
	agua = float(datos.get("agua", 0.0))
	mejoras.clear()
	for id_mejora in datos.get("mejoras", []):
		mejoras.append(StringName(id_mejora))


## El nombre que se usa si la raza no trae lista de nombres.
func _nombre_generico() -> String:
	return "Animal"


func _vaciar_comedero() -> void:
	alimento = 0.0
	energia = 0.0
	proteina = 0.0
	fibra = 0.0


## Qué parte de lo que se necesita hay: 1 si alcanza (o si no se necesita nada).
static func _fraccion(hay: float, necesita: float) -> float:
	if necesita <= 0.0:
		return 1.0
	return clampf(hay / necesita, 0.0, 1.0)
