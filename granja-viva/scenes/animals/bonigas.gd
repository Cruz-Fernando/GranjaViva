extends Node2D
## Las boñigas del corral en el mapa: una escena Boniga por cada boñiga que tenga
## Partida.animales.corral, en los puntos fijos de [member puntos] (relativos a
## este nodo). Va dentro del corral (corral_animales.tscn).

const ESCENA_BONIGA := preload("res://scenes/world/objetos/boniga.tscn")

## Dónde caen, por dentro de la cerca y lejos del pesebre y el bebedero.
@export var puntos: PackedVector2Array = PackedVector2Array([Vector2(120, 96), Vector2(168, 128), Vector2(184, 84)])


func _ready() -> void:
	Partida.animales.cambio.connect(_actualizar)
	_actualizar()


## Las boñigas del mapa que todavía no se han recogido.
func bonigas() -> Array[Boniga]:
	var lista: Array[Boniga] = []
	for hijo in get_children():
		if hijo is Boniga and not hijo.recogida and not hijo.is_queued_for_deletion():
			lista.append(hijo)
	return lista


func _actualizar() -> void:
	var hay := bonigas()
	var deben := mini(Partida.animales.corral.bonigas, puntos.size())
	while hay.size() > deben:
		hay.pop_back().queue_free()
	while hay.size() < deben:
		var boniga: Boniga = ESCENA_BONIGA.instantiate()
		boniga.position = _punto_libre(hay)
		add_child(boniga)
		hay.append(boniga)


func _punto_libre(puestas: Array[Boniga]) -> Vector2:
	for punto in puntos:
		if not puestas.any(func(b: Boniga) -> bool: return b.position == punto):
			return punto
	return puntos[0]
