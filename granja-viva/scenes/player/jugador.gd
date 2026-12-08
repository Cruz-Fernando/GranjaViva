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
## Lo que dura el golpe con una herramienta (4 cuadros a 16 por segundo). Mientras
## tanto Diana no camina; agacharse no la frena: si camina, se levanta.
const PAUSA_GOLPE := 0.25
## Animación de trabajo según la herramienta en la mano.
const ACCION_HERRAMIENTA := {
	ItemData.Herramienta.AZADON: &"azadon",
	ItemData.Herramienta.HACHA: &"hacha",
	ItemData.Herramienta.PICO: &"pico",
	ItemData.Herramienta.REGADERA: &"regar",
	# El machete usa el golpe del hacha hasta que el artista le haga el suyo.
	ItemData.Herramienta.MACHETE: &"hacha",
}
## Sonido de la herramienta cuando no se llama como su animación.
const SONIDO_HERRAMIENTA := {
	ItemData.Herramienta.MACHETE: &"machete",
}

@export var velocidad: float = 80.0  # píxeles por segundo

## Hacia dónde mira Diana. Se guarda para que al quedarse quieta siga mirando ahí.
var mirando := Vector2.DOWN

## La animación de trabajo que se está viendo ("" si camina o está quieta).
var _accion: StringName = &""
## Segundos que le faltan al golpe para soltar a Diana.
var _frenada := 0.0
## Velocidad del retroceso al recibir un golpe de un enemigo, y cuánto le queda.
var _retroceso := Vector2.ZERO
var _segundos_retroceso := 0.0
## Desmayada no se mueve ni usa nada hasta que amanece.
var desmayada := false
var _parpadeo: Tween

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _zona: Area2D = $ZonaInteraccion


func _ready() -> void:
	add_to_group("jugador")
	_mover_zona()
	_sprite.animation_finished.connect(_al_terminar_animacion)
	_sprite.frame_changed.connect(_al_cambiar_cuadro)
	EventBus.diana_golpeada.connect(_al_ser_golpeada)
	EventBus.diana_desmayada.connect(_al_desmayarse)
	TimeManager.dia_empezado.connect(_al_despertar)


func _unhandled_input(event: InputEvent) -> void:
	if desmayada:
		return
	if event.is_action_pressed("usar_herramienta"):
		get_viewport().set_input_as_handled()
		var celda := celda_objetivo()
		var item := Partida.item_en_mano()
		_accion = &""
		herramienta_usada.emit(celda)
		EventBus.accion_en_celda.emit(celda, &"usar")
		# Si al usarla se cosechó algo, ya se está agachando: eso se ve primero.
		if _accion == &"":
			_animar_herramienta(item)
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


func _physics_process(delta: float) -> void:
	var direccion := Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")
	if _frenada > 0.0:
		_frenada -= delta
		direccion = Vector2.ZERO
	if desmayada:
		direccion = Vector2.ZERO
	velocity = direccion * velocidad
	if _segundos_retroceso > 0.0:
		_segundos_retroceso -= delta
		velocity = _retroceso
	move_and_slide()
	if desmayada:
		return
	_animar(direccion)


## Se agacha un momento, como al sembrar o al recoger algo del suelo. Lo llaman
## quienes dan algo a la mano (cosecha, huevo...) con call_group("jugador", ...).
func agacharse() -> void:
	_jugar_accion(&"agacharse")


## Elige la animación según hacia dónde camina. Solo hay dibujos de abajo,
## arriba y lado; para la izquierda se voltea el de lado. Si está trabajando,
## deja terminar la animación salvo que eche a caminar.
func _animar(direccion: Vector2) -> void:
	if direccion != Vector2.ZERO:
		mirando = direccion
		_mover_zona()
	if _accion != &"":
		if direccion == Vector2.ZERO:
			return
		_accion = &""

	_sprite.flip_h = _lado() == "lado" and mirando.x < 0
	var animacion := ("caminar_" if direccion != Vector2.ZERO else "quieta_") + _lado()
	if _sprite.animation != animacion:
		_sprite.play(animacion)


## "abajo", "arriba" o "lado", según hacia dónde mira.
func _lado() -> String:
	if absf(mirando.x) > absf(mirando.y):
		return "lado"
	return "arriba" if mirando.y < 0 else "abajo"


## La animación de usar lo que tiene en la mano: golpe, regar o agacharse a
## sembrar o a construir. Con un producto o la mano vacía no hace nada.
func _animar_herramienta(item: ItemData) -> void:
	if item == null:
		return
	match item.tipo:
		ItemData.Tipo.HERRAMIENTA:
			if ACCION_HERRAMIENTA.has(item.herramienta):
				_jugar_accion(ACCION_HERRAMIENTA[item.herramienta])
				Sonido.tocar(SONIDO_HERRAMIENTA.get(item.herramienta, ACCION_HERRAMIENTA[item.herramienta]))
		ItemData.Tipo.SEMILLA, ItemData.Tipo.COLOCABLE:
			_jugar_accion(&"agacharse")
			Sonido.tocar(&"sembrar")


func _jugar_accion(accion: StringName) -> void:
	_accion = accion
	_frenada = 0.0 if accion == &"agacharse" else PAUSA_GOLPE
	_sprite.flip_h = _lado() == "lado" and mirando.x < 0
	# Desde el primer cuadro aunque se repita la misma acción
	_sprite.play(String(accion) + "_" + _lado())
	_sprite.frame = 0


## Al caminar, en los cuadros en que un pie toca el suelo (1 y 3), un polvito y el paso.
func _al_cambiar_cuadro() -> void:
	if _sprite.animation.begins_with("caminar_") and _sprite.frame % 2 == 1:
		Efectos.en(self, &"pasos", global_position + Vector2(0, -1))
		Sonido.tocar(&"pasos")


func _al_terminar_animacion() -> void:
	if _accion != &"":
		_accion = &""
		_frenada = 0.0
		_animar(Vector2.ZERO)


## Un enemigo le quitó un corazón: retrocede un poco alejándose de él, parpadea
## mientras es invulnerable y se queja. Usa la animación "herida" si el artista ya la hizo.
func _al_ser_golpeada(origen: Vector2, _fuente: StringName) -> void:
	var datos := Partida.vida.datos
	var lejos := (global_position - origen).normalized()
	if lejos == Vector2.ZERO:
		lejos = -Vector2(frente())
	if datos.segundos_retroceso > 0.0:
		_retroceso = lejos * datos.retroceso / datos.segundos_retroceso
		_segundos_retroceso = datos.segundos_retroceso
	Sonido.tocar(&"golpe_diana")
	_parpadear(datos.segundos_invulnerable)
	var animacion := _animacion_que_exista(&"herida")
	if animacion != &"":
		_accion = &"herida"
		_sprite.flip_h = _lado() == "lado" and mirando.x < 0
		_sprite.play(animacion)


## Se queda en el suelo (animación "desmayo" si existe; si no, acostada de lado y
## más oscura) hasta que Partida la pasa a la mañana siguiente.
func _al_desmayarse() -> void:
	desmayada = true
	_frenada = 0.0
	_segundos_retroceso = 0.0
	if _parpadeo:
		_parpadeo.kill()
	_sprite.modulate = Color.WHITE
	var animacion := _animacion_que_exista(&"desmayo")
	if animacion != &"":
		_sprite.play(animacion)
		return
	_sprite.stop()
	var tween := create_tween().set_parallel()
	tween.tween_property(_sprite, "rotation", PI / 2.0, 0.25)
	tween.tween_property(_sprite, "modulate", Color(0.75, 0.7, 0.7), 0.25)


func _al_despertar(_fecha: Fecha) -> void:
	if not desmayada:
		return
	desmayada = false
	_accion = &""
	_sprite.rotation = 0.0
	_sprite.modulate = Color.WHITE
	_sprite.play("quieta_" + _lado())


## Parpadea (modulate) durante [param segundos]: el tiempo en que nada le hace daño.
func _parpadear(segundos: float) -> void:
	if _parpadeo:
		_parpadeo.kill()
	_parpadeo = create_tween()
	var veces := maxi(1, roundi(segundos / 0.16))
	for i in veces:
		_parpadeo.tween_property(_sprite, "modulate:a", 0.35, 0.08)
		_parpadeo.tween_property(_sprite, "modulate:a", 1.0, 0.08)


## "herida_abajo" (o "herida" a secas) si está en diana_frames; si no, &"".
func _animacion_que_exista(base: StringName) -> StringName:
	var frames := _sprite.sprite_frames
	if frames == null:
		return &""
	var con_lado := StringName(String(base) + "_" + _lado())
	if frames.has_animation(con_lado):
		return con_lado
	if frames.has_animation(base):
		return base
	return &""


## La zona de interacción va siempre delante de los pies, hacia donde mira.
func _mover_zona() -> void:
	_zona.position = PIES + Vector2(frente()) * ALCANCE_ZONA
