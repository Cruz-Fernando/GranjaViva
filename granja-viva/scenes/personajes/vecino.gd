class_name Vecino
extends StaticBody2D
## Un vecino parado en el mundo. Junto a él (también por encima de un mostrador o
## una mesa), E para hablar; si Diana tiene en la
## mano algo que se puede regalar (una cosecha, una fruta, un pescado), se lo da.

## Id del personaje (el nombre de su ficha: "ines", "camila"...). Lo pone GenteEnMapa.
var id: StringName
var _jugador: Jugador = null

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _aviso: Label = $Aviso
@onready var _alcance: Area2D = $Alcance


func _ready() -> void:
	name = String(id).capitalize()
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_sprite.texture = Gente.sprite(id)
	_mirar_hacia(Vector2.DOWN)
	_aviso.hide()
	_alcance.body_entered.connect(func(c: Node2D) -> void: if c is Jugador: _jugador = c)
	_alcance.body_exited.connect(func(c: Node2D) -> void: if c is Jugador: _jugador = null)


func _process(_delta: float) -> void:
	_aviso.visible = _jugador != null
	if _jugador:
		var regalo := _regalo_en_mano()
		_aviso.text = ("E: regalar %s" % regalo.nombre.to_lower()) if regalo else ("E: hablar con %s" % Gente.nombre(id))


func _unhandled_input(event: InputEvent) -> void:
	if _jugador and event.is_action_pressed("interactuar"):
		get_viewport().set_input_as_handled()
		_mirar_hacia(_jugador.global_position - global_position)
		EventBus.conversacion_pedida.emit(id, _regalo_en_mano())


func _regalo_en_mano() -> ItemData:
	var item := Partida.item_en_mano()
	return item if item and item.tipo == ItemData.Tipo.PRODUCTO and Partida.inventario.cantidad(item.id) > 0 else null


## Se gira hacia una dirección usando la fila de la hoja (abajo, arriba o lado).
func _mirar_hacia(direccion: Vector2) -> void:
	var fila := 0
	if absf(direccion.x) > absf(direccion.y):
		fila = 2
	elif direccion.y < 0:
		fila = 1
	_sprite.region_rect = Rect2(0, fila * 24, 16, 24)
	_sprite.flip_h = fila == 2 and direccion.x < 0
