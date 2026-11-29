class_name Jugador
extends CharacterBody2D

@export var velocidad: float = 80.0  # píxeles por segundo

## Hacia dónde mira Diana. Se guarda para que al quedarse quieta siga mirando ahí.
var mirando := Vector2.DOWN

@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	add_to_group("jugador")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("usar_herramienta"):
		get_viewport().set_input_as_handled()
		EventBus.accion_en_celda.emit(celda_objetivo(), &"usar")
	elif event.is_action_pressed("interactuar"):
		# No se marca como atendido: así la cama u otros objetos también lo reciben.
		EventBus.accion_en_celda.emit(celda_objetivo(), &"interactuar")


## La casilla de enfrente: la de los pies más un paso hacia donde mira.
func celda_objetivo() -> Vector2i:
	var frente := Vector2i(int(signf(mirando.x)), 0)
	if absf(mirando.y) >= absf(mirando.x):
		frente = Vector2i(0, int(signf(mirando.y)))
	var pies := global_position + Vector2(0, -4)
	return Vector2i((pies / 16.0).floor()) + frente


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
