class_name CaidosSim
extends RefCounted
## Los objetos que quedaron en el suelo porque no cabían en la mochila (un regalo,
## la leña de un árbol, una cosecha...). Partida.dar() los suelta junto a Diana y
## se quedan ahí hasta que ella los recoja: no se dañan ni desaparecen al dormir.
##
## Cada montoncito es {"uid", "mapa", "x", "y", "item", "cantidad"}. Si cae algo
## igual muy cerca de otro montoncito del mismo objeto, se suma a ese.
##
## No sabe de escenas: CaidosEnMapa los dibuja con ObjetoCaido.

## Se agregó un montoncito nuevo o cambió su cantidad.
signal cambio(uid: int)
## Se recogió todo lo de un montoncito.
signal recogido(uid: int)
## Se cargó una partida: hay que volver a dibujar todo.
signal recargado

## Si ya hay un montoncito del mismo objeto a menos de esto de Diana (en píxeles),
## lo nuevo se suma a ese en vez de hacer otro.
const RADIO_JUNTAR := 26.0
## Dónde caen alrededor de Diana: el primer sitio libre de esta lista.
const ALREDEDOR: Array[Vector2] = [
	Vector2(12, 2), Vector2(-12, 2), Vector2(0, 12), Vector2(12, 12), Vector2(-12, 12),
	Vector2(0, -10), Vector2(12, -10), Vector2(-12, -10), Vector2(24, 2), Vector2(-24, 2),
]
## Dos montoncitos distintos no caen más cerca que esto.
const SEPARACION := 10.0

var _montones: Array[Dictionary] = []
var _siguiente_uid := 1


## Suelta [param cantidad] de [param item] en el mapa [param mapa] junto a
## [param junto_a] (los pies de Diana). Devuelve el uid del montoncito.
func soltar(mapa: String, junto_a: Vector2, item: StringName, cantidad: int) -> int:
	if cantidad <= 0 or item == &"":
		return 0
	for m in _montones:
		if m["mapa"] == mapa and m["item"] == String(item) and _posicion(m).distance_to(junto_a) <= RADIO_JUNTAR:
			m["cantidad"] += cantidad
			cambio.emit(m["uid"])
			return m["uid"]
	var donde := lugar_libre(mapa, junto_a)
	var monton := {"uid": _siguiente_uid, "mapa": mapa, "x": donde.x, "y": donde.y, "item": String(item), "cantidad": cantidad}
	_siguiente_uid += 1
	_montones.append(monton)
	cambio.emit(monton["uid"])
	return monton["uid"]


## El primer sitio de ALREDEDOR sin otro montoncito cerca (o el primero si todos tienen).
func lugar_libre(mapa: String, junto_a: Vector2) -> Vector2:
	var en_el_mapa := en_mapa(mapa)
	for desvio in ALREDEDOR:
		var punto := junto_a + desvio
		var libre := true
		for m in en_el_mapa:
			if _posicion(m).distance_to(punto) < SEPARACION:
				libre = false
				break
		if libre:
			return punto
	return junto_a + ALREDEDOR[0]


## Diana recoge hasta [param cuantos] de un montoncito. Devuelve cuántos sacó
## (los que queden siguen en el suelo).
func recoger(uid: int, cuantos: int) -> int:
	var m := buscar(uid)
	if m.is_empty() or cuantos <= 0:
		return 0
	var sacados := mini(cuantos, int(m["cantidad"]))
	m["cantidad"] -= sacados
	if m["cantidad"] <= 0:
		_montones.erase(m)
		recogido.emit(uid)
	else:
		cambio.emit(uid)
	return sacados


## El montoncito (o un diccionario vacío si ya no está).
func buscar(uid: int) -> Dictionary:
	for m in _montones:
		if m["uid"] == uid:
			return m
	return {}


## Los montoncitos de un mapa.
func en_mapa(mapa: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for m in _montones:
		if m["mapa"] == mapa:
			lista.append(m)
	return lista


func todos() -> Array[Dictionary]:
	return _montones.duplicate()


## Cuántos de un objeto hay en el suelo, en todos los mapas.
func cantidad(item: StringName) -> int:
	var total := 0
	for m in _montones:
		if m["item"] == String(item):
			total += int(m["cantidad"])
	return total


static func posicion(monton: Dictionary) -> Vector2:
	return Vector2(float(monton.get("x", 0.0)), float(monton.get("y", 0.0)))


## Para el guardado: una lista de montoncitos (solo tipos de JSON).
func guardar() -> Array:
	var lista := []
	for m in _montones:
		lista.append({"mapa": m["mapa"], "x": m["x"], "y": m["y"], "item": m["item"], "cantidad": m["cantidad"]})
	return lista


## Una partida vieja no trae nada: el suelo queda limpio. Los uid se rehacen.
func cargar(datos: Variant) -> void:
	_montones.clear()
	_siguiente_uid = 1
	if not datos is Array:
		recargado.emit()
		return
	for d: Variant in datos:
		if not d is Dictionary or String(d.get("item", "")) == "" or int(d.get("cantidad", 0)) <= 0:
			continue
		_montones.append({
			"uid": _siguiente_uid, "mapa": String(d.get("mapa", "")),
			"x": float(d.get("x", 0.0)), "y": float(d.get("y", 0.0)),
			"item": String(d["item"]), "cantidad": int(d["cantidad"]),
		})
		_siguiente_uid += 1
	recargado.emit()


func _posicion(m: Dictionary) -> Vector2:
	return CaidosSim.posicion(m)
