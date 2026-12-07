class_name CajonEnvio
extends RefCounted
## El cajón de madera junto a la casa de la abuela. Lo que Diana deja ahí se lo
## lleva la chiva de Yeison en la madrugada, y al despertar ya le pagaron (el 80 %
## del precio de venta: Yeison cobra el flete; ver Partida.precio_cajon).
##
## No sabe de precios: quien vende le pasa una función que da el precio de cada id.

signal cambio

var _contenido := {}  # StringName -> cantidad, en el orden en que se dejó


func depositar(id: StringName, cuantos := 1) -> void:
	_contenido[id] = cantidad(id) + cuantos
	cambio.emit()


## Saca del cajón si hay suficientes. Devuelve false si no alcanza y no saca nada.
func sacar(id: StringName, cuantos := 1) -> bool:
	if cantidad(id) < cuantos:
		return false
	_contenido[id] -= cuantos
	if _contenido[id] == 0:
		_contenido.erase(id)
	cambio.emit()
	return true


func cantidad(id: StringName) -> int:
	return _contenido.get(id, 0)


## Copia de lo que hay: id -> cantidad.
func contenido() -> Dictionary:
	return _contenido.duplicate()


func esta_vacio() -> bool:
	return _contenido.is_empty()


## Cuánto se ganaría si se vendiera ahora. [param precio_de] recibe un id y devuelve su precio.
func total(precio_de: Callable) -> int:
	var suma := 0
	for id in _contenido:
		suma += int(precio_de.call(id)) * _contenido[id]
	return suma


## Vende todo y deja el cajón vacío. Devuelve {"total": Duraznos, "vendido": {id: cantidad}}.
func vender(precio_de: Callable) -> Dictionary:
	var venta := {"total": total(precio_de), "vendido": _contenido.duplicate()}
	_contenido.clear()
	cambio.emit()
	return venta


## Para el guardado.
func guardar() -> Dictionary:
	var datos := {}
	for id in _contenido:
		datos[String(id)] = _contenido[id]
	return datos


func cargar(datos: Dictionary) -> void:
	_contenido.clear()
	for id in datos:
		_contenido[StringName(id)] = int(datos[id])
	cambio.emit()
