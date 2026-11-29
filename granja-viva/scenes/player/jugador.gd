class_name Jugador
extends CharacterBody2D

@export var velocidad: float = 80.0  # píxeles por segundo

func _physics_process(_delta: float) -> void:
	var direccion := Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")
	velocity = direccion * velocidad
	move_and_slide()
