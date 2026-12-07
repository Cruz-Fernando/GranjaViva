extends Sprite2D
## Los vecinos parados respiran (el cuerpo baja 1 px de vez en cuando) y parpadean.
## Solo cambia la columna del recorte (4 respira, 5 parpadeo); la fila, que dice
## hacia dónde mira, la sigue poniendo vecino.gd.

const RESPIRA := 4
const PARPADEO := 5

var _tiempo := randf() * 4.0
var _proximo_parpadeo := randf_range(1.5, 4.5)


func _process(delta: float) -> void:
	_tiempo += delta
	var columna := 0
	if fmod(_tiempo, 2.4) > 1.6:
		columna = RESPIRA
	if _proximo_parpadeo <= _tiempo:
		columna = PARPADEO
		if _tiempo > _proximo_parpadeo + 0.14:
			_proximo_parpadeo = _tiempo + randf_range(2.5, 5.5)
	if int(region_rect.position.x) != columna * 16:
		region_rect.position.x = columna * 16
