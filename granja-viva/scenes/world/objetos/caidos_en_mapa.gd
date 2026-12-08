class_name CaidosEnMapa
extends Node2D
## Dibuja en un mapa los montoncitos de Partida.caidos (lo que no cupo en la
## mochila). Main agrega uno a cada mapa que carga, como Gente y Enemigos.

## Escena del mapa donde está (la clave de los montoncitos).
var ruta_mapa := ""
var _nodos := {}  # uid -> ObjetoCaido


func _ready() -> void:
	y_sort_enabled = true
	Partida.caidos.cambio.connect(_al_cambiar)
	Partida.caidos.recogido.connect(_al_recoger)
	Partida.caidos.recargado.connect(_rehacer)
	_rehacer()


func _exit_tree() -> void:
	Partida.caidos.cambio.disconnect(_al_cambiar)
	Partida.caidos.recogido.disconnect(_al_recoger)
	Partida.caidos.recargado.disconnect(_rehacer)


func objetos() -> Array:
	return _nodos.values()


func _rehacer() -> void:
	for nodo: Node in _nodos.values():
		nodo.queue_free()
	_nodos.clear()
	for monton in Partida.caidos.en_mapa(ruta_mapa):
		_crear(monton, true)


func _crear(monton: Dictionary, armado: bool) -> void:
	var nodo := ObjetoCaido.new()
	nodo.name = "Caido%d" % monton["uid"]
	nodo.uid = monton["uid"]
	nodo.armado = armado
	add_child(nodo)
	nodo.global_position = CaidosSim.posicion(monton)
	_nodos[monton["uid"]] = nodo


func _al_cambiar(uid: int) -> void:
	var monton := Partida.caidos.buscar(uid)
	if monton.is_empty() or monton["mapa"] != ruta_mapa:
		return
	if _nodos.has(uid):
		_nodos[uid].actualizar()
	else:
		# Acaba de caer junto a Diana: no se recoge solo hasta que ella se aleje.
		_crear(monton, false)


func _al_recoger(uid: int) -> void:
	if _nodos.has(uid):
		_nodos[uid].queue_free()
		_nodos.erase(uid)
