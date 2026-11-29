@tool
class_name Arbol
extends StaticBody2D
## Árbol con colisión solo en el tronco: Diana puede pasar por detrás de la copa.
## @tool hace que el tipo elegido en el Inspector se vea también en el editor.

enum Tipo { GUAYACAN, VERDE, NARANJO }

const TEXTURAS := {
	Tipo.GUAYACAN: preload("res://assets/sprites/temporal/arbol_guayacan.png"),
	Tipo.VERDE: preload("res://assets/sprites/temporal/arbol_verde.png"),
	Tipo.NARANJO: preload("res://assets/sprites/temporal/arbol_naranjo.png"),
}

@export var tipo := Tipo.VERDE:
	set(valor):
		tipo = valor
		if is_node_ready():
			_actualizar()


func _ready() -> void:
	_actualizar()


func _actualizar() -> void:
	$Sprite2D.texture = TEXTURAS[tipo]
