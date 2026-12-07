class_name Copetones
extends Node2D
## Copetones (el pajarito de la cordillera: gorrito gris con rayas y collar canela)
## que picotean y dan saltitos en el pasto cerca de este punto. Si Diana se
## acerca salen volando, y al rato vuelven a bajar. Son adorno: no chocan ni se
## cogen, y solo andan de día.
##
## La textura es una tira de 5 cuadros mirando a la derecha: quieto, picotea,
## salta, vuela con las alas arriba y vuela con las alas abajo.

enum Estado { SUELO, VOLANDO, LEJOS, BAJANDO }

const QUIETO := 0
const PICOTEA := 1
const SALTA := 2
const VUELA := 3
const SUSTO := 40.0  ## A esta distancia de Diana salen volando.
const VUELTA := 90.0  ## Vuelven cuando Diana está más lejos que esto.

@export var textura: Texture2D
@export_range(1, 6) var cantidad := 3
## Qué tan lejos del punto andan picoteando, en píxeles.
@export var radio := 28.0

var _pajaros: Array[Dictionary] = []
var _tiempo := 0.0


func _ready() -> void:
	for i in cantidad:
		var sprite := Sprite2D.new()
		sprite.texture = textura
		sprite.hframes = 5
		sprite.offset = Vector2(0, -4)
		add_child(sprite)
		var pajaro := {"sprite": sprite, "estado": Estado.SUELO, "espera": randf_range(0.2, 1.5),
			"desde": Vector2.ZERO, "hacia": Vector2.ZERO, "t": 0.0}
		sprite.position = _punto_al_azar()
		_pajaros.append(pajaro)
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	_al_cambiar_hora(TimeManager.minuto_del_dia)


func _process(delta: float) -> void:
	if not visible:
		return
	_tiempo += delta
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	for pajaro in _pajaros:
		match pajaro.estado:
			Estado.SUELO:
				_en_el_suelo(pajaro, delta, jugador)
			Estado.VOLANDO, Estado.BAJANDO:
				_en_el_aire(pajaro, delta)
			Estado.LEJOS:
				pajaro.espera -= delta
				if pajaro.espera <= 0.0 and (jugador == null or _distancia(jugador) > VUELTA):
					_bajar(pajaro)


func _en_el_suelo(pajaro: Dictionary, delta: float, jugador: Node2D) -> void:
	var sprite: Sprite2D = pajaro.sprite
	if jugador and jugador.global_position.distance_to(to_global(sprite.position)) < SUSTO:
		_espantar(pajaro, jugador)
		return
	pajaro.espera -= delta
	if pajaro.t > 0.0:
		# Saltito: avanza un poco con un arco de 2 px
		pajaro.t = maxf(float(pajaro.t) - delta, 0.0)
		var avance: float = 1.0 - float(pajaro.t) / 0.18
		sprite.position = (pajaro.desde as Vector2).lerp(pajaro.hacia, avance)
		sprite.offset.y = -4.0 - sin(avance * PI) * 2.0
		sprite.frame = SALTA if pajaro.t > 0.0 else QUIETO
		return
	if pajaro.espera > 0.0:
		return
	var que := randf()
	if que < 0.45:
		sprite.frame = PICOTEA if sprite.frame != PICOTEA else QUIETO
		pajaro.espera = randf_range(0.15, 0.4)
	elif que < 0.8:
		pajaro.desde = sprite.position
		var hacia: Vector2 = sprite.position + Vector2(randf_range(-6, 6), randf_range(-3, 3))
		if hacia.length() > radio:
			hacia = hacia.normalized() * radio * 0.8
		pajaro.hacia = hacia
		sprite.flip_h = hacia.x < sprite.position.x
		pajaro.t = 0.18
		pajaro.espera = randf_range(0.3, 0.9)
	else:
		sprite.flip_h = not sprite.flip_h
		sprite.frame = QUIETO
		pajaro.espera = randf_range(0.6, 1.6)


func _espantar(pajaro: Dictionary, jugador: Node2D) -> void:
	var sprite: Sprite2D = pajaro.sprite
	var lejos := (to_global(sprite.position) - jugador.global_position).normalized()
	if lejos == Vector2.ZERO:
		lejos = Vector2.RIGHT
	pajaro.estado = Estado.VOLANDO
	pajaro.desde = sprite.position
	pajaro.hacia = sprite.position + (lejos + Vector2(0, -1.2)).normalized() * 120.0
	pajaro.t = 0.0
	sprite.flip_h = lejos.x < 0.0


func _bajar(pajaro: Dictionary) -> void:
	var sprite: Sprite2D = pajaro.sprite
	var lado := -1.0 if randf() < 0.5 else 1.0
	pajaro.hacia = _punto_al_azar()
	pajaro.desde = pajaro.hacia + Vector2(70.0 * lado, -70.0)
	pajaro.estado = Estado.BAJANDO
	pajaro.t = 0.0
	sprite.position = pajaro.desde
	sprite.flip_h = lado > 0.0
	sprite.modulate.a = 1.0
	sprite.visible = true


## Vuelo de ida (se aleja y se desvanece) o de vuelta (baja a picotear).
func _en_el_aire(pajaro: Dictionary, delta: float) -> void:
	var sprite: Sprite2D = pajaro.sprite
	var duracion: float = 1.3 if pajaro.estado == Estado.VOLANDO else 1.0
	pajaro.t = minf(float(pajaro.t) + delta / duracion, 1.0)
	sprite.position = (pajaro.desde as Vector2).lerp(pajaro.hacia, pajaro.t)
	sprite.offset.y = -4.0 + sin(_tiempo * 14.0) * 1.0
	sprite.frame = VUELA + int(_tiempo * 12.0) % 2
	if pajaro.estado == Estado.VOLANDO:
		sprite.modulate.a = 1.0 - pajaro.t
		if pajaro.t >= 1.0:
			sprite.visible = false
			pajaro.estado = Estado.LEJOS
			pajaro.espera = randf_range(6.0, 14.0)
	elif pajaro.t >= 1.0:
		sprite.offset.y = -4.0
		sprite.frame = QUIETO
		pajaro.estado = Estado.SUELO
		pajaro.espera = randf_range(0.3, 1.0)


func _distancia(jugador: Node2D) -> float:
	return jugador.global_position.distance_to(global_position)


func _punto_al_azar() -> Vector2:
	return Vector2.from_angle(randf() * TAU) * radio * sqrt(randf())


func _al_cambiar_hora(minuto: int) -> void:
	visible = Fauna.es_su_hora(minuto, Fauna.Horario.DIA)
