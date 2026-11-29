class_name Animado
extends Sprite2D
## Sprite que pasa por sus cuadros en bucle, como el agua de las cascadas.
## Usa hframes: la textura es una tira horizontal de cuadros del mismo tamaño.

@export var cuadros_por_segundo := 6.0

var _tiempo := 0.0


func _process(delta: float) -> void:
	_tiempo += delta
	frame = int(_tiempo * cuadros_por_segundo) % hframes
