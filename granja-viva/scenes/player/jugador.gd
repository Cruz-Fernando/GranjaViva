class_name Jugador
extends CharacterBody2D

@export var velocidad: float = 80.0  # píxeles por segundo

## Hacia dónde mira Diana. Se guarda para que al quedarse quieta siga mirando ahí.
var mirando := Vector2.DOWN

@onready var _sprite: AnimatedSprite2D = $Sprite


func _physics_process(_delta: float) -> void:
	var direccion := Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")
	velocity = direccion * velocidad
	move_and_slide()
	_animar(direccion)


## Elige la animación según hacia dónde camina. Solo hay dibujos de abajo,
## arriba y lado; para la izquierda se voltea el de lado.
func _animar(direccion: Vector2) -> void:
	if direccion != Vector2.ZERO:
		mirando = direccion

	var lado := "abajo"
	if absf(mirando.x) > absf(mirando.y):
		lado = "lado"
	elif mirando.y < 0:
		lado = "arriba"

	_sprite.flip_h = lado == "lado" and mirando.x < 0
	var animacion := ("caminar_" if direccion != Vector2.ZERO else "quieta_") + lado
	if _sprite.animation != animacion:
		_sprite.play(animacion)
