class_name Porton
extends StaticBody2D
## Portón de madera que Diana construye. Con E se abre o se cierra;
## con el hacha se desarma y vuelve a la mochila.

const CERRADO := preload("res://assets/sprites/temporal/porton_cerrado.png")
const ABIERTO := preload("res://assets/sprites/temporal/porton_abierto.png")

## Casilla donde está (la pone MapaFinca al construirlo).
var celda := Vector2i.ZERO
var abierto := false
var _jugador_cerca := false

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _forma: CollisionShape2D = $CollisionShape2D
@onready var _alcance: Area2D = $Alcance
@onready var _paso: Area2D = $Paso


func _ready() -> void:
	_alcance.body_entered.connect(func(c: Node2D) -> void: if c is Jugador: _jugador_cerca = true)
	_alcance.body_exited.connect(func(c: Node2D) -> void: if c is Jugador: _jugador_cerca = false)


func _unhandled_input(event: InputEvent) -> void:
	if _jugador_cerca and event.is_action_pressed("interactuar"):
		get_viewport().set_input_as_handled()
		alternar()


func alternar() -> void:
	# No se cierra con Diana parada en medio: quedaría atrapada.
	if abierto and _paso.get_overlapping_bodies().any(func(c: Node2D) -> bool: return c is Jugador):
		return
	abierto = not abierto
	_forma.set_deferred("disabled", abierto)
	_sprite.texture = ABIERTO if abierto else CERRADO


func acepta_golpe(item: ItemData) -> bool:
	return item.herramienta == ItemData.Herramienta.HACHA


func golpear() -> void:
	Partida.finca.retirar(celda)
	Partida.inventario.agregar(&"porton")
	EventBus.mensaje.emit("+1 Portón")
	queue_free()
