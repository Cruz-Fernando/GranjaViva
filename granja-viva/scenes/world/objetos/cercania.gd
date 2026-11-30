class_name Cercania
extends RefCounted
## Lleva la cuenta de los objetos que tienen a Diana al alcance, para que al
## oprimir E responda solo el más cercano y no todas las moras de un arbusto
## y el árbol de al lado al mismo tiempo.
##
## Un objeto puede ceder el turno con el metadato "cercania_extra" (píxeles que
## se le suman a su distancia): las gallinas lo usan para que un huevo o el
## comedero de al lado ganen aunque una gallina pase más cerca.

const EXTRA := &"cercania_extra"

static var _al_alcance: Array[Node2D] = []


static func entrar(objeto: Node2D) -> void:
	if objeto not in _al_alcance:
		_al_alcance.append(objeto)


static func salir(objeto: Node2D) -> void:
	_al_alcance.erase(objeto)


static func es_el_mas_cercano(objeto: Node2D, jugador: Node2D) -> bool:
	var mejor: Node2D = null
	var mejor_distancia := INF
	for otro in _al_alcance:
		if not is_instance_valid(otro):
			continue
		var distancia := otro.global_position.distance_to(jugador.global_position) + float(otro.get_meta(EXTRA, 0.0))
		if distancia < mejor_distancia:
			mejor = otro
			mejor_distancia = distancia
	return mejor == objeto
