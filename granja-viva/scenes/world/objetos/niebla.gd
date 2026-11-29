extends Sprite2D
## Niebla que va y viene despacio. Es adorno: no choca con nada.

## Cuántos píxeles se mueve a cada lado.
@export var recorrido := 24.0
## Segundos que tarda en ir y volver.
@export var periodo := 14.0

var _origen: Vector2
var _tiempo := 0.0


func _ready() -> void:
	_origen = position
	_tiempo = randf() * periodo


func _process(delta: float) -> void:
	_tiempo += delta
	var fase := _tiempo / periodo * TAU
	position = _origen + Vector2(sin(fase) * recorrido, cos(fase * 0.5) * recorrido * 0.15)
	modulate.a = 0.75 + 0.25 * sin(fase * 0.7)
