class_name Bandada
extends Node2D
## De vez en cuando una bandada de periquitos cruza el cielo de lado a lado de la
## pantalla, por encima de todo. Solo de día. Es adorno: no hace nada más.
##
## La textura es una tira de 2 cuadros (alas arriba y abajo) mirando a la derecha.

@export var textura: Texture2D
@export var cuantos_min := 3
@export var cuantos_max := 6
## Segundos entre una bandada y la siguiente.
@export var espera_min := 25.0
@export var espera_max := 55.0
@export var velocidad := 70.0

var _pajaros: Array[Sprite2D] = []
var _espera := 0.0
var _direccion := 1.0
var _tiempo := 0.0


func _ready() -> void:
	z_index = 20
	_espera = randf_range(4.0, 12.0)
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	_al_cambiar_hora(TimeManager.minuto_del_dia)


func _process(delta: float) -> void:
	if not visible:
		return
	_tiempo += delta
	if _pajaros.is_empty():
		_espera -= delta
		if _espera <= 0.0:
			_soltar()
		return
	var pantalla := _rect_en_pantalla()
	for pajaro in _pajaros:
		pajaro.position.x += _direccion * velocidad * delta
		pajaro.position.y += sin(_tiempo * 2.0 + pajaro.position.x * 0.05) * 6.0 * delta
		pajaro.frame = int(_tiempo * 9.0 + pajaro.get_index()) % 2
	var ultimo := _pajaros[0]
	for pajaro in _pajaros:
		if (pajaro.position.x - ultimo.position.x) * _direccion < 0.0:
			ultimo = pajaro
	var fuera := ultimo.position.x > pantalla.end.x + 20.0 if _direccion > 0.0 else ultimo.position.x < pantalla.position.x - 20.0
	if fuera:
		for pajaro in _pajaros:
			pajaro.queue_free()
		_pajaros.clear()
		_espera = randf_range(espera_min, espera_max)


func _soltar() -> void:
	var pantalla := _rect_en_pantalla()
	_direccion = 1.0 if randf() < 0.5 else -1.0
	var x0 := pantalla.position.x - 16.0 if _direccion > 0.0 else pantalla.end.x + 16.0
	var y0 := pantalla.position.y + pantalla.size.y * randf_range(0.15, 0.6)
	for i in randi_range(cuantos_min, cuantos_max):
		var pajaro := Sprite2D.new()
		pajaro.texture = textura
		pajaro.hframes = 2
		pajaro.flip_h = _direccion < 0.0
		# En V suelta: los de atrás un poco más arriba o más abajo
		pajaro.position = Vector2(x0 - _direccion * (i * 9.0 + randf() * 4.0), y0 + (i % 2 * 2 - 1) * i * 3.0)
		add_child(pajaro)
		_pajaros.append(pajaro)


## Lo que se ve de la pantalla, en coordenadas de este nodo.
func _rect_en_pantalla() -> Rect2:
	var lienzo := get_viewport().get_canvas_transform().affine_inverse()
	var tam := get_viewport_rect().size
	var esquina := lienzo * Vector2.ZERO
	return Rect2(to_local(esquina), tam / lienzo.get_scale().abs().max(Vector2(0.001, 0.001)))


func _al_cambiar_hora(minuto: int) -> void:
	visible = Fauna.es_su_hora(minuto, Fauna.Horario.DIA)
	if not visible:
		for pajaro in _pajaros:
			pajaro.queue_free()
		_pajaros.clear()
