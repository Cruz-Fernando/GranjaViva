extends Node2D
## El corral de Lucero en el mapa: la vaca, su pesebre (comedero de pasto) y su
## bebedero. Dibuja lo que guarda Partida.animales.corral y se redibuja con la
## señal Partida.animales.cambio: la vaca solo aparece si está en el corral.
##
## Es una escena autocontenida para poner en cualquier mapa. Su origen es la esquina
## de arriba a la izquierda del corral, por fuera de la cerca: el corral viejo de
## la finca mide 15 × 11 casillas (240 × 176 px) con la cerca en el borde. No dibuja
## la cerca: esa es de la finca (y de la misión de arreglarla).
## El pesebre y el bebedero van contra la cerca de la izquierda, donde el corral
## viejo no tiene árboles, rocas ni tocones.

const ESCENA_VACA := preload("res://scenes/animals/vaca.tscn")
## Lo que ocupa el corral con su cerca, en píxeles.
const TAMANO := Vector2i(240, 176)

## Dónde camina la vaca (sus patas), relativo a este nodo: por dentro de la cerca
## y dejando libre el frente del pesebre y el bebedero.
@export var zona := Rect2(56, 64, 152, 84)
## Por dónde entra la vaca que acaba de llegar (el hueco de abajo de la cerca).
@export var puerta := Vector2(72, 148)


func _ready() -> void:
	Partida.animales.cambio.connect(_actualizar)
	_actualizar(true)


## La vaca que hay en el mapa (o null).
func vaca() -> Vaca:
	for hijo in get_children():
		if hijo is Vaca and not hijo.is_queued_for_deletion():
			return hijo
	return null


func _actualizar(al_cargar := false) -> void:
	var animal := Partida.animales.corral.vaca()
	var en_mapa := vaca()
	if en_mapa and (animal == null or en_mapa.id != animal.id):
		en_mapa.queue_free()
		en_mapa = null
	if animal == null:
		return
	if en_mapa:
		en_mapa.actualizar()
		return
	var nueva: Vaca = ESCENA_VACA.instantiate()
	nueva.id = animal.id
	nueva.zona = Rect2(global_position + zona.position, zona.size)
	# Al cargar el mapa ya anda por ahí; si acaba de llegar, entra por la puerta.
	nueva.position = _punto_al_azar() if al_cargar else puerta
	add_child(nueva)


func _punto_al_azar() -> Vector2:
	return Vector2(
		roundf(randf_range(zona.position.x, zona.end.x)),
		roundf(randf_range(zona.position.y, zona.end.y)))
