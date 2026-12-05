class_name Radio
extends Node2D
## Una radio para oír la emisora comunitaria Los Chorros. Con E al lado se abre
## la transmisión del día (EventBus.radio_pedida; la ventana es scenes/ui/radio.gd).
## Va sobre un mueble que ya choca (la mesa de la casa, la cabina de la casa
## comunal), así que no tiene cuerpo propio.

## En la casa comunal la cabina ya se ve: ahí la radio solo pone el alcance y el aviso.
@export var mostrar_sprite := true

var _jugador: Jugador

@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	$Sprite2D.visible = mostrar_sprite
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)


func _exit_tree() -> void:
	Cercania.salir(self)


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	EventBus.radio_pedida.emit()


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = cuerpo
		Cercania.entrar(self)
		_aviso.show()


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		Cercania.salir(self)
		_aviso.hide()
