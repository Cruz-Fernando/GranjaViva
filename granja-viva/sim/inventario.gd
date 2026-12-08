class_name Inventario
extends RefCounted
## La mochila de Diana: 36 espacios y los 5 primeros son la barra de abajo (teclas 1 a 5).
##
## Cada espacio guarda un objeto (su id) y cuántos hay. Lo igual se apila en el
## mismo espacio hasta llenarlo. Al recibir algo, primero completa las pilas que
## ya hay y después ocupa el primer espacio libre, así lo nuevo cae en la barra
## mientras tenga huecos.

## Cambió la cantidad total de un objeto (sumando todos sus espacios).
signal cambio(id: StringName, cantidad: int)
## Cambió lo que hay en un espacio. La mochila y la barra lo usan para redibujar.
signal espacio_cambiado(indice: int)

const ESPACIOS := 36
const ESPACIOS_BARRA := 5
const PILA_MAXIMA := 99

## Cuántos caben en un espacio de cada objeto. Partida lo cambia para que las
## herramientas vayan de a una.
var pila_de: Callable = func(_id: StringName) -> int: return PILA_MAXIMA

var _ids: Array[StringName] = []
var _cantidades: Array[int] = []


func _init() -> void:
	_ids.resize(ESPACIOS)
	_ids.fill(&"")
	_cantidades.resize(ESPACIOS)
	_cantidades.fill(0)


func cantidad(id: StringName) -> int:
	var total := 0
	for i in ESPACIOS:
		if _ids[i] == id:
			total += _cantidades[i]
	return total


## Lo que hay en la mochila sumando sus espacios: id (texto) -> cuántos. Lo usan
## los diálogos (condición tiene_objeto).
func totales() -> Dictionary:
	var por_id := {}
	for i in _ids.size():
		if _ids[i] != &"":
			por_id[String(_ids[i])] = int(por_id.get(String(_ids[i]), 0)) + _cantidades[i]
	return por_id


func id_en(indice: int) -> StringName:
	return _ids[indice] if _es_valido(indice) else &""


func cantidad_en(indice: int) -> int:
	return _cantidades[indice] if _es_valido(indice) else 0


func esta_vacio(indice: int) -> bool:
	return id_en(indice) == &""


## Primer espacio donde está el objeto, o -1 si no lo tiene.
func buscar(id: StringName) -> int:
	return _ids.find(id)


func cabe(id: StringName, cuantos := 1) -> bool:
	var lugar := 0
	for i in ESPACIOS:
		if _ids[i] == id:
			lugar += maxi(0, pila_de.call(id) - _cantidades[i])
		elif _ids[i] == &"":
			lugar += pila_de.call(id)
		if lugar >= cuantos:
			return true
	return false


## Cuántos más de [param id] caben en la mochila (en sus pilas y en los espacios libres).
func cuantos_caben(id: StringName) -> int:
	var lugar := 0
	for i in ESPACIOS:
		if _ids[i] == id:
			lugar += maxi(0, pila_de.call(id) - _cantidades[i])
		elif _ids[i] == &"":
			lugar += pila_de.call(id)
	return lugar


## Guarda lo que quepa. Devuelve cuántos no cupieron (0 si cupo todo).
## [param desde]: el primer espacio libre que se prueba (los de antes se usan de
## último). Partida lo usa para que el regalo de la abuela no tape la barra.
func agregar(id: StringName, cuantos := 1, desde := 0) -> int:
	var faltan := cuantos
	var pila: int = pila_de.call(id)
	for i in ESPACIOS:
		if faltan > 0 and _ids[i] == id and _cantidades[i] < pila:
			faltan -= _poner(i, id, mini(faltan, pila - _cantidades[i]))
	for k in ESPACIOS:
		var i := (k + clampi(desde, 0, ESPACIOS - 1)) % ESPACIOS
		if faltan > 0 and _ids[i] == &"":
			faltan -= _poner(i, id, mini(faltan, pila))
	if faltan < cuantos:
		cambio.emit(id, cantidad(id))
	return faltan


## Quita si hay suficientes, empezando por el espacio de más a la izquierda.
## Devuelve false si no alcanzan y no quita nada.
func quitar(id: StringName, cuantos := 1) -> bool:
	if cantidad(id) < cuantos:
		return false
	var faltan := cuantos
	for i in ESPACIOS:
		if faltan > 0 and _ids[i] == id:
			var de_aqui := mini(faltan, _cantidades[i])
			_poner(i, id, -de_aqui)
			faltan -= de_aqui
	cambio.emit(id, cantidad(id))
	return true


## Quita de un espacio en particular. Devuelve false si ahí no hay tantos.
func quitar_de(indice: int, cuantos := 1) -> bool:
	if cantidad_en(indice) < cuantos or cuantos <= 0:
		return false
	var id := _ids[indice]
	_poner(indice, id, -cuantos)
	cambio.emit(id, cantidad(id))
	return true


## Lleva lo de un espacio a otro. Si en el destino hay lo mismo, junta las pilas
## (lo que no cabe se queda en el origen); si hay otra cosa, los intercambia.
func mover(desde: int, hasta: int) -> void:
	if desde == hasta or not _es_valido(desde) or not _es_valido(hasta) or esta_vacio(desde):
		return
	var id := _ids[desde]
	if _ids[hasta] == id:
		var pasan := mini(_cantidades[desde], pila_de.call(id) - _cantidades[hasta])
		if pasan <= 0:
			return
		_poner(hasta, id, pasan)
		_poner(desde, id, -pasan)
		return
	var id_destino := _ids[hasta]
	var cantidad_destino := _cantidades[hasta]
	_ids[hasta] = id
	_cantidades[hasta] = _cantidades[desde]
	_ids[desde] = id_destino
	_cantidades[desde] = cantidad_destino
	espacio_cambiado.emit(hasta)
	espacio_cambiado.emit(desde)


func vaciar() -> void:
	for i in ESPACIOS:
		var id := _ids[i]
		if id != &"":
			_poner(i, id, -_cantidades[i])
			cambio.emit(id, 0)


## Para el guardado: solo los espacios ocupados, con su número de espacio.
func guardar() -> Array:
	var datos := []
	for i in ESPACIOS:
		if _ids[i] != &"":
			datos.append({"espacio": i, "id": String(_ids[i]), "cantidad": _cantidades[i]})
	return datos


func cargar(datos: Array) -> void:
	vaciar()
	for d: Dictionary in datos:
		var i := int(d["espacio"])
		if _es_valido(i) and int(d["cantidad"]) > 0:
			_ids[i] = StringName(d["id"])
			_cantidades[i] = int(d["cantidad"])
			espacio_cambiado.emit(i)
			cambio.emit(_ids[i], cantidad(_ids[i]))


## Suma (o resta, si es negativo) en un espacio y lo deja vacío al llegar a cero.
## Devuelve lo que sumó.
func _poner(indice: int, id: StringName, cuantos: int) -> int:
	_ids[indice] = id
	_cantidades[indice] += cuantos
	if _cantidades[indice] <= 0:
		_ids[indice] = &""
		_cantidades[indice] = 0
	espacio_cambiado.emit(indice)
	return cuantos


func _es_valido(indice: int) -> bool:
	return indice >= 0 and indice < ESPACIOS
