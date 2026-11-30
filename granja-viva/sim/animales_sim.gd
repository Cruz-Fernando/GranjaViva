class_name AnimalesSim
extends RefCounted
## Todos los animales de la finca: por ahora el gallinero; después el corral de Lucero.
## Partida tiene uno (Partida.animales), le pasa la noche con nuevo_dia() y le
## entrega los animales que llegan por EventBus.animal_llega.
##
## Las razas se cargan solas de data/breeds/ y las instalaciones de
## data/instalaciones/: para una raza nueva basta con crear su .tres.

## Algo cambió (un animal, el comedero, los huevos). Las escenas se redibujan.
signal cambio

const CARPETA_RAZAS := "res://data/breeds/"
const GALLINERO := "res://data/instalaciones/gallinero.tres"

var gallinero: GallineroSim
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
	azar.randomize()
	gallinero.azar = azar
	gallinero.cambio.connect(cambio.emit)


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


## Hay sitio para [param cuantos] animales de esa especie.
func cabe(especie: StringName, cuantos := 1) -> bool:
	match especie:
		&"gallina":
			return gallinero.espacio_libre() >= cuantos
	return false  # El corral de la vaca todavía no existe.


## Recibe un animal que llega (comprado o regalado) y lo mete en su instalación.
## [param datos] puede traer "raza", "nombre" y "edad_dias"; lo que falte sale de la raza.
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
	match especie:
		&"gallina":
			animal.nombre = String(datos.get("nombre", gallinero.nombre_libre(ficha)))
			gallinero.agregar(animal)
	_siguiente_id += 1
	ultimo = animal
	return animal


## Pasa la noche en todas las instalaciones.
func nuevo_dia() -> void:
	gallinero.nuevo_dia()


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	return {"siguiente_id": _siguiente_id, "gallinero": gallinero.guardar()}


func cargar(datos: Dictionary) -> void:
	_siguiente_id = maxi(1, int(datos.get("siguiente_id", 1)))
	gallinero.cargar(datos.get("gallinero", {}))
