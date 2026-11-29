class_name GenteEnMapa
extends Node2D
## Pone en un mapa a los vecinos que, según su horario, están ahí a esta hora.
## Main agrega uno a cada mapa que carga; cada 10 minutos de juego revisa quién
## llegó y quién se fue.

const ESCENA_VECINO := preload("res://scenes/personajes/vecino.tscn")
## Si dos vecinos van al mismo punto, se paran uno al lado del otro.
const SEPARACION := 18.0

## Escena del mapa donde está (para compararla con los horarios).
var ruta_mapa := ""
var _vecinos := {}  # id -> Vecino


func _ready() -> void:
	y_sort_enabled = true
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	actualizar()


func _al_cambiar_hora(_minuto: int) -> void:
	actualizar()


func vecinos() -> Dictionary:
	return _vecinos


func actualizar() -> void:
	var mapa := get_parent()
	var por_punto := {}
	var presentes := {}
	for clave in Gente.datos:
		var id := StringName(clave)
		var lugar := Gente.lugar_actual(id)
		if lugar == "":
			continue
		var ubicacion := Gente.horarios.ubicacion(lugar)
		if ubicacion.get("mapa", "") != ruta_mapa:
			continue
		var marcador := mapa.get_node_or_null(ubicacion["punto"]) as Node2D
		if marcador == null:
			continue
		var desplazamiento: Array = ubicacion.get("desplazamiento", [0, 0])
		var cuantos: int = por_punto.get(ubicacion["punto"], 0)
		por_punto[ubicacion["punto"]] = cuantos + 1
		presentes[id] = marcador.global_position + Vector2(desplazamiento[0] + SEPARACION * cuantos, desplazamiento[1])

	for id in _vecinos.keys():
		if not presentes.has(id):
			_vecinos[id].queue_free()
			_vecinos.erase(id)
	for id in presentes:
		if not _vecinos.has(id):
			var vecino: Vecino = ESCENA_VECINO.instantiate()
			vecino.id = id
			add_child(vecino)
			_vecinos[id] = vecino
		_vecinos[id].global_position = presentes[id]
