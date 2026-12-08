class_name Manguera
extends Node2D
## Las mangueras de la pila de la abuela a los bebederos que tienen el kit de
## flotador (docs/diseno/mejoras/, el flotador se llena solo). Solo se ven: el agua
## la pone InstalacionSim cada noche. Una Line2D de 1 px por bebedero, del color
## del contorno (la manguera negra de las fincas), que sale de debajo de la pila
## y llega por la izquierda al bebedero, donde el dibujo del flotador ya la trae.
## Se redibuja con Partida.animales.cambio (al poner el flotador).
##
## Va en el mapa antes de Granja, para que la pila, los bebederos y Diana queden
## encima de la manguera.

## De dónde sale, desde el pie de la pila.
const SALIDA_PILA := Vector2(0, -4)
## A dónde llega, desde el pie del bebedero: el borde izquierdo de su dibujo,
## donde bebedero_flotador.png trae la manguera.
const LLEGADA_BEBEDERO := Vector2(-8, -9)
## Cuánto se comba la manguera en el suelo (px) y cada cuánto lleva un punto.
const COMBA := 3.0
const PASO := 8.0
## CONTORNO de la paleta viva (#21140e), como la manguera de bebedero_flotador.png.
const COLOR := Color("21140e")

@export var pila: Node2D
## Los bebederos (escena bebedero.tscn) a los que puede llegar una manguera.
@export var bebederos: Array[Node2D] = []


func _ready() -> void:
	Partida.animales.cambio.connect(_dibujar)
	_dibujar()


## Los puntos de una manguera de [param desde] a [param hasta]: una línea que se
## comba un poco hacia un lado, en píxeles enteros (el centro del píxel, para que
## la Line2D de 1 px no se vea borrosa).
static func puntos(desde: Vector2, hasta: Vector2, comba := COMBA) -> PackedVector2Array:
	var lista := PackedVector2Array()
	var largo := desde.distance_to(hasta)
	var tramos := maxi(1, ceili(largo / PASO))
	var normal := (hasta - desde).orthogonal().normalized() if largo > 0.0 else Vector2.ZERO
	if normal.y < 0.0:
		normal = -normal  # se comba hacia abajo, como algo que cuelga
	for i in tramos + 1:
		var t := float(i) / tramos
		var punto := desde.lerp(hasta, t) + normal * comba * sin(PI * t)
		lista.append(punto.round() + Vector2(0.5, 0.5))
	return lista


## Los bebederos que tienen el flotador puesto.
static func con_flotador(nodos: Array[Node2D]) -> Array[Node2D]:
	var lista: Array[Node2D] = []
	for nodo in nodos:
		if nodo == null or not "instalacion" in nodo:
			continue
		var sim := Partida.animales.instalacion(nodo.instalacion)
		if sim and sim.tiene(&"kit_flotador"):
			lista.append(nodo)
	return lista


func _dibujar() -> void:
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	if pila == null:
		return
	for bebedero in con_flotador(bebederos):
		var linea := Line2D.new()
		linea.name = "Hacia" + bebedero.name
		linea.width = 1.0
		linea.default_color = COLOR
		linea.antialiased = false
		linea.joint_mode = Line2D.LINE_JOINT_ROUND
		var desde := to_local(pila.global_position + SALIDA_PILA)
		var hasta := to_local(bebedero.global_position + LLEGADA_BEBEDERO)
		linea.points = puntos(desde, hasta)
		add_child(linea)
