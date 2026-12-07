class_name RegaderasSim
extends RefCounted
## El agua que lleva cada regadera de Diana, en cargas (docs/diseno/objetos/regadera.md).
##
## Una carga riega una casilla o es una unidad de agua del bebedero. Cuántas le
## caben lo dice la ficha (ItemData.capacidad_agua); una ficha con 0 nunca se
## acaba. La regadera que nunca se ha usado (o que se acaba de comprar) está llena.
## Se cuenta por id: dos regaderas iguales comparten el agua.

## Cambió el agua de una regadera (para la barra de agua de la ranura).
signal cambio(id: StringName, cargas: int, capacidad: int)

## id -> cargas. La que no está aquí está llena.
var _cargas := {}


static func capacidad(ficha: ItemData) -> int:
	return ficha.capacidad_agua if ficha else 0


## Si la regadera lleva la cuenta del agua (las de capacidad 0 nunca se acaban).
static func tiene_capacidad(ficha: ItemData) -> bool:
	return capacidad(ficha) > 0


## Cargas que lleva ahora. Una sin capacidad devuelve 0: preguntar con alcanza().
func cargas(ficha: ItemData) -> int:
	if not tiene_capacidad(ficha):
		return 0
	return clampi(_cargas.get(ficha.id, capacidad(ficha)), 0, capacidad(ficha))


## Cuántas cargas puede soltar de una vez: -1 si nunca se acaba.
func disponibles(ficha: ItemData) -> int:
	return cargas(ficha) if tiene_capacidad(ficha) else -1


func alcanza(ficha: ItemData, cuantas := 1) -> bool:
	return not tiene_capacidad(ficha) or cargas(ficha) >= cuantas


func esta_vacia(ficha: ItemData) -> bool:
	return not alcanza(ficha, 1)


func esta_llena(ficha: ItemData) -> bool:
	return not tiene_capacidad(ficha) or cargas(ficha) >= capacidad(ficha)


## Gasta agua. Devuelve false (y no gasta) si no alcanza.
func gastar(ficha: ItemData, cuantas := 1) -> bool:
	if cuantas <= 0 or not tiene_capacidad(ficha):
		return cuantas >= 0
	if cargas(ficha) < cuantas:
		return false
	_poner(ficha, cargas(ficha) - cuantas)
	return true


## La llena hasta el tope. Devuelve cuántas cargas entraron (0 si ya estaba llena).
func llenar(ficha: ItemData) -> int:
	if esta_llena(ficha):
		return 0
	var entran := capacidad(ficha) - cargas(ficha)
	_poner(ficha, capacidad(ficha))
	return entran


## Para el guardado: id -> cargas (solo las que se han usado).
func guardar() -> Dictionary:
	var datos := {}
	for id: StringName in _cargas:
		datos[String(id)] = _cargas[id]
	return datos


func cargar(datos: Dictionary) -> void:
	_cargas.clear()
	for id in datos:
		_cargas[StringName(id)] = int(datos[id])


func _poner(ficha: ItemData, valor: int) -> void:
	_cargas[ficha.id] = valor
	cambio.emit(ficha.id, valor, capacidad(ficha))
