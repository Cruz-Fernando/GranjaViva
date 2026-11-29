class_name Fauna
extends Node2D
## Bichos que revolotean alrededor de este punto: mariposas en las flores,
## abejas junto a las colmenas. Son adorno: no chocan ni se cogen.
##
## La textura es una tira de 2 cuadros (alas abiertas y cerradas).

enum Horario { DIA, NOCHE, SIEMPRE }

const DIA_EMPIEZA := 6 * 60 + 30
const DIA_TERMINA := 18 * 60

@export var textura: Texture2D
@export_range(1, 20) var cantidad := 3
## Qué tan lejos del punto se alejan, en píxeles.
@export var radio := 40.0
@export var velocidad := 16.0
## Aleteos por segundo.
@export var aleteo := 8.0
@export var horario := Horario.DIA

var _bichos: Array[Dictionary] = []
var _tiempo := 0.0


func _ready() -> void:
	for i in cantidad:
		var sprite := Sprite2D.new()
		sprite.texture = textura
		sprite.hframes = 2
		sprite.position = _punto_al_azar()
		add_child(sprite)
		_bichos.append({"sprite": sprite, "destino": _punto_al_azar(), "fase": randf() * TAU})
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	_al_cambiar_hora(TimeManager.minuto_del_dia)


static func es_su_hora(minuto: int, cual: Horario) -> bool:
	var de_dia := minuto >= DIA_EMPIEZA and minuto < DIA_TERMINA
	match cual:
		Horario.DIA:
			return de_dia
		Horario.NOCHE:
			return not de_dia
	return true


func _process(delta: float) -> void:
	if not visible:
		return
	_tiempo += delta
	for bicho in _bichos:
		var sprite: Sprite2D = bicho.sprite
		var hacia: Vector2 = bicho.destino - sprite.position
		if hacia.length() < 2.0:
			bicho.destino = _punto_al_azar()
		else:
			sprite.position += hacia.normalized() * velocidad * delta
			sprite.flip_h = hacia.x < 0
		# Un vaivén vertical hace que parezca que vuela y no que se desliza.
		sprite.offset.y = sin(_tiempo * 5.0 + bicho.fase) * 2.0
		sprite.frame = int(_tiempo * aleteo + bicho.fase) % 2


func _punto_al_azar() -> Vector2:
	return Vector2.from_angle(randf() * TAU) * radio * sqrt(randf())


func _al_cambiar_hora(minuto: int) -> void:
	visible = es_su_hora(minuto, horario)
