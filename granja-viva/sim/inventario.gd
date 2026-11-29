class_name Inventario
extends RefCounted
## Cuántos tiene Diana de cada objeto, por id. Las herramientas no se cuentan: siempre están.

signal cambio(id: StringName, cantidad: int)

var _cantidades := {}


func cantidad(id: StringName) -> int:
	return _cantidades.get(id, 0)


func agregar(id: StringName, cuantos := 1) -> void:
	_cantidades[id] = cantidad(id) + cuantos
	cambio.emit(id, _cantidades[id])


## Quita si hay suficientes. Devuelve false si no alcanzan y no quita nada.
func quitar(id: StringName, cuantos := 1) -> bool:
	if cantidad(id) < cuantos:
		return false
	_cantidades[id] -= cuantos
	if _cantidades[id] == 0:
		_cantidades.erase(id)
	cambio.emit(id, cantidad(id))
	return true
