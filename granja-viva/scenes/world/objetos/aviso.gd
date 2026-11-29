@tool
class_name Aviso
extends Area2D
## Texto que aparece cuando Diana se acerca: puertas cerradas, caminos tapados,
## letreros. No hace nada más; sirve para que el mundo explique sus límites.

@export_multiline var texto := "":
	set(valor):
		texto = valor
		if is_node_ready():
			$Texto.text = texto

@onready var _texto: Label = $Texto


func _ready() -> void:
	_texto.text = texto
	_texto.hide()
	if Engine.is_editor_hint():
		return
	body_entered.connect(func(cuerpo: Node2D) -> void:
		if cuerpo is Jugador:
			_texto.show())
	body_exited.connect(func(cuerpo: Node2D) -> void:
		if cuerpo is Jugador:
			_texto.hide())
