class_name Jugador
extends CharacterBody2D

## Diana presionó E frente a algo con lo que se puede hablar o que se puede usar
## (un vecino; más adelante un animal). Sirve para lo que no vive en una casilla
## fija, como una gallina que camina: eso no se encuentra con celda_objetivo().
signal interaccion(objetivo: Node2D)
## Diana usó la herramienta en esa casilla (clic o C).
signal herramienta_usada(celda: Vector2i)

## Grupo de las cosas que la zona de interacción reconoce.
const GRUPO_INTERACTUABLE := &"interactuable"
## Distancia entre los pies y el centro de la zona de interacción.
const ALCANCE_ZONA := 12.0
## Los pies quedan un poco por encima del origen (igual que la colisión).
const PIES := Vector2(0, -4)

@export var velocidad: float = 80.0  # píxeles por segundo

## Hacia dónde mira Diana. Se guarda para que al quedarse quieta siga mirando ahí.
var mirando := Vector2.DOWN

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _zona: Area2D = $ZonaInteraccion


func _ready() -> void:
	add_to_group("jugador")
	_mover_zona()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("usar_herramienta"):
		get_viewport().set_input_as_handled()
		var celda := celda_objetivo()
		herramienta_usada.emit(celda)
		EventBus.accion_en_celda.emit(celda, &"usar")
	elif event.is_action_pressed("interactuar"):
		var objetivo := objetivo_de_frente()
		if objetivo:
			interaccion.emit(objetivo)
		# No se marca como atendido: así la cama, los vecinos y otros objetos también lo reciben.
		EventBus.accion_en_celda.emit(celda_objetivo(), &"interactuar")


## Hacia cuál de las 4 direcciones mira (gana el eje que más pesa).
func frente() -> Vector2i:
	if absf(mirando.y) >= absf(mirando.x):
		return Vector2i(0, int(signf(mirando.y)))
	return Vector2i(int(signf(mirando.x)), 0)


## La casilla de enfrente: la de los pies más un paso hacia donde mira.
func celda_objetivo() -> Vector2i:
	var pies := global_position + PIES
	return Vector2i((pies / 16.0).floor()) + frente()


## Lo interactuable más cercano dentro de la zona de enfrente, o null si no hay nada.
func objetivo_de_frente() -> Node2D:
	var mejor: Node2D = null
	var distancia_mejor := INF
	for cosa in _zona.get_overlapping_bodies() + _zona.get_overlapping_areas():
		if cosa == self or not cosa.is_in_group(GRUPO_INTERACTUABLE):
			continue
		var distancia := _zona.global_position.distance_squared_to(cosa.global_position)
		if distancia < distancia_mejor:
			mejor = cosa
			distancia_mejor = distancia
	return mejor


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
		_mover_zona()

	var lado := "abajo"
	if absf(mirando.x) > absf(mirando.y):
		lado = "lado"
	elif mirando.y < 0:
		lado = "arriba"

	_sprite.flip_h = lado == "lado" and mirando.x < 0
	var animacion := ("caminar_" if direccion != Vector2.ZERO else "quieta_") + lado
	if _sprite.animation != animacion:
		_sprite.play(animacion)


## La zona de interacción va siempre delante de los pies, hacia donde mira.
func _mover_zona() -> void:
	_zona.position = PIES + Vector2(frente()) * ALCANCE_ZONA
