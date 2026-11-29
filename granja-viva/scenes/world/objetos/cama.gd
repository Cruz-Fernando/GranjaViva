class_name Cama
extends StaticBody2D
## Cama donde Diana duerme. Junto a ella, "interactuar" (E o clic derecho) termina el día.

var _jugador_cerca := false

@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	_aviso.hide()


func _unhandled_input(event: InputEvent) -> void:
	if _jugador_cerca and event.is_action_pressed("interactuar"):
		get_viewport().set_input_as_handled()
		TimeManager.dormir()


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador_cerca = true
		_aviso.show()


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador_cerca = false
		_aviso.hide()
