class_name AnimalesSim
extends RefCounted
## Todos los animales de la finca: el gallinero y el corral de Lucero.
## Partida tiene uno (Partida.animales), le pasa la noche con nuevo_dia() y le
## entrega los animales que llegan por EventBus.animal_llega.
##
## Lucero llega cuando la abuela la regala: EventBus.animal_llega.emit(&"vaca",
## {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 10}). Lo que
## falte sale de la raza; sin "dias_prenez" llega sin preñez.
##
## Las razas se cargan solas de data/breeds/ y las instalaciones de
## data/instalaciones/: para una raza nueva basta con crear su .tres.

## Algo cambió (un animal, el comedero, los huevos). Las escenas se redibujan.
signal cambio
## Anoche nació una cría (el parto de Lucero: la ternera Aurora, docs/historia.md).
signal nacio(cria: AnimalSim, madre: AnimalSim)

const CARPETA_RAZAS := "res://data/breeds/"
const GALLINERO := "res://data/instalaciones/gallinero.tres"
const CORRAL := "res://data/instalaciones/corral.tres"

var gallinero: GallineroSim
var corral: CorralSim
## El azar de toda la simulación de animales. Las pruebas le ponen semilla.
var azar := RandomNumberGenerator.new()
## El último animal que llegó (para que la tienda diga su nombre).
var ultimo: AnimalSim = null

var _razas := {}  # StringName -> RazaData
## Para dar a cada animal un id que no se repita, aunque se vayan y lleguen otros.
var _siguiente_id := 1


func _init() -> void:
	for archivo in ResourceLoader.list_directory(CARPETA_RAZAS):
		if archivo.ends_with(".tres"):
			agregar_raza(load(CARPETA_RAZAS + archivo))
	gallinero = GallineroSim.new(load(GALLINERO), raza)
	corral = CorralSim.new(load(CORRAL), raza)
	azar.randomize()
	for lugar: InstalacionSim in [gallinero, corral]:
		lugar.azar = azar
		lugar.cambio.connect(cambio.emit)


func raza(id: StringName) -> RazaData:
	return _razas.get(id)


## Agrega o reemplaza una raza (las pruebas la usan para tener números fijos).
func agregar_raza(ficha: RazaData) -> void:
	if ficha:
		_razas[ficha.id] = ficha


## La primera raza de una especie, en orden de id: la que llega si no se dice otra.
func raza_de_especie(especie: StringName) -> RazaData:
	var ids := _razas.keys()
	ids.sort()
	for id in ids:
		if _razas[id].especie == especie:
			return _razas[id]
	return null


## La instalación con ese id (InstalacionData.id: &"gallinero", &"corral"), o null.
## La usan el comedero y el bebedero de cada sitio.
func instalacion(id: StringName) -> InstalacionSim:
	match id:
		&"gallinero":
			return gallinero
		&"corral":
			return corral
	return null


## Dónde vive esa especie, o null si no tiene instalación.
func instalacion_de(especie: StringName) -> InstalacionSim:
	match especie:
		&"gallina":
			return gallinero
		&"vaca":
			return corral
	return null


## Hay sitio para [param cuantos] animales de esa especie.
func cabe(especie: StringName, cuantos := 1) -> bool:
	var lugar := instalacion_de(especie)
	return lugar != null and lugar.espacio_libre() >= cuantos


## Recibe un animal que llega (comprado o regalado) y lo mete en su instalación.
## [param datos] puede traer "raza", "nombre", "edad_dias" y "dias_prenez"; lo que
## falte sale de la raza (sin "dias_prenez", o con -1, no está preñada).
## Devuelve el animal, o null si no hay dónde ponerlo o la raza no existe.
func recibir(especie: StringName, datos: Dictionary = {}) -> AnimalSim:
	var ficha := raza(StringName(datos.get("raza", ""))) if datos.has("raza") else raza_de_especie(especie)
	if ficha == null or ficha.especie != especie or not cabe(especie):
		return null
	var animal := AnimalSim.new()
	animal.id = "%s_%d" % [especie, _siguiente_id]
	animal.especie = especie
	animal.raza = ficha.id
	animal.edad_dias = int(datos.get("edad_dias", ficha.edad_produccion_dias))
	if datos.has("dias_prenez") and ficha.dias_gestacion > 0:
		animal.dias_prenez = clampi(int(datos["dias_prenez"]), -1, ficha.dias_gestacion)
	var lugar := instalacion_de(especie)
	animal.nombre = String(datos.get("nombre", lugar.nombre_libre(ficha)))
	lugar.agregar(animal)
	_siguiente_id += 1
	ultimo = animal
	return animal


## Pasa la noche en todas las instalaciones.
func nuevo_dia() -> void:
	gallinero.nuevo_dia()
	corral.nuevo_dia()
	_partos(corral)


## Las que cumplieron la gestación paren esta noche. La cría nace en la misma
## instalación (aunque esté llena: un parto no se puede atajar), con 0 días, sin
## calostro todavía, y la leche de mañana de la madre es calostro.
func _partos(lugar: InstalacionSim) -> void:
	for madre in lugar.animales.duplicate():
		var ficha := raza(madre.raza)
		if madre.cumplio_gestacion(ficha):
			parir(lugar, madre, ficha)


## La madre pare: nace la cría (un nombre de RazaData.nombres_crias) y la madre
## queda sin preñez. Devuelve la cría.
func parir(lugar: InstalacionSim, madre: AnimalSim, ficha: RazaData) -> AnimalSim:
	var cria := AnimalSim.new()
	cria.id = "%s_%d" % [madre.especie, _siguiente_id]
	_siguiente_id += 1
	cria.especie = madre.especie
	cria.raza = madre.raza
	cria.edad_dias = 0
	cria.madre = madre.id
	cria.tomo_calostro = false
	cria.nombre = _nombre_de_cria(lugar, ficha)
	madre.dias_prenez = -1
	lugar.animales.append(cria)
	if lugar is CorralSim:
		lugar.calostro = true
	lugar.cambio.emit()
	nacio.emit(cria, madre)
	return cria


## Anota la noche [param dia] (Fecha.dia_total()) en el registro de cada animal,
## para la libreta de campo. Partida la llama después de nuevo_dia(). La vaca
## anota la calidad de su leche; las gallinas no tienen calidad todavía.
func anotar_noche(dia: int) -> void:
	for gallina in gallinero.animales:
		gallina.anotar_noche(dia)
	for vaca in corral.animales:
		vaca.anotar_noche(dia, String(corral.calidad) if vaca.produjo > 0 else "")


## Todos los animales de la finca: primero los del corral (Lucero) y después las
## gallinas, como los lista la libreta.
func todos() -> Array[AnimalSim]:
	var lista: Array[AnimalSim] = []
	lista.append_array(corral.animales)
	lista.append_array(gallinero.animales)
	return lista


## La instalación donde vive ese animal (o null si no está en la finca).
func instalacion_del_animal(animal: AnimalSim) -> InstalacionSim:
	for lugar: InstalacionSim in [corral, gallinero]:
		if animal in lugar.animales:
			return lugar
	return null


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	return {"siguiente_id": _siguiente_id, "gallinero": gallinero.guardar(), "corral": corral.guardar()}


## El primer nombre de cría de la raza que no tenga nadie del sitio; si se acaban,
## uno de la lista general.
func _nombre_de_cria(lugar: InstalacionSim, ficha: RazaData) -> String:
	var usados := {}
	for animal in lugar.animales:
		usados[animal.nombre] = true
	for nombre in ficha.nombres_crias:
		if not usados.has(nombre):
			return nombre
	return lugar.nombre_libre(ficha)


func cargar(datos: Dictionary) -> void:
	_siguiente_id = maxi(1, int(datos.get("siguiente_id", 1)))
	gallinero.cargar(datos.get("gallinero", {}))
	corral.cargar(datos.get("corral", {}))
