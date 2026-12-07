class_name CorazonesHud
extends Control
## Los corazones de Diana arriba a la izquierda del HUD. Se entera por
## EventBus.vida_cambio y lee Partida.vida para saber si el siguiente se está curando.
##
## Si existe la hoja del artista (assets/sprites/ui/corazones.png: cuadros de 16x16
## en fila: lleno, vacío, curándose, golpe) la usa; si no, dibuja unos temporales.

const HOJA := "res://assets/sprites/ui/corazones.png"
const LADO := 16
const SEPARACION := 1
enum Cuadro { LLENO, VACIO, CURANDOSE, GOLPE }
## Lo que dura el dibujo "golpe" en el corazón que se perdió.
const SEGUNDOS_GOLPE := 0.35

## Corazón temporal de 9x8 (X: relleno), centrado en su cuadro de 16x16.
const FORMA := [
	".XX...XX.",
	"XXXX.XXXX",
	"XXXXXXXXX",
	"XXXXXXXXX",
	".XXXXXXX.",
	"..XXXXX..",
	"...XXX...",
	"....X....",
]
const BORDE := Color(0.24, 0.1, 0.08)
const COLORES := {
	Cuadro.LLENO: Color(0.86, 0.2, 0.24),
	Cuadro.VACIO: Color(0.36, 0.24, 0.2),
	Cuadro.CURANDOSE: Color(0.95, 0.55, 0.6),
	Cuadro.GOLPE: Color(1.0, 0.95, 0.9),
}
const BRILLO := Color(1.0, 0.75, 0.75)

var _hoja: Texture2D
var _actual := 5
var _maximo := 5
## Índice del corazón que acaba de perderse y segundos que le quedan al dibujo "golpe".
var _golpeado := -1
var _segundos_golpe := 0.0
## Saltito del corazón que acaba de curarse.
var _salto := {}  # índice -> píxeles hacia arriba


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(6, 6)
	if ResourceLoader.exists(HOJA):
		_hoja = load(HOJA)
	EventBus.vida_cambio.connect(_al_cambiar_vida)
	_al_cambiar_vida(Partida.vida.actual, Partida.vida.maximo)


func _process(delta: float) -> void:
	if _segundos_golpe > 0.0:
		_segundos_golpe -= delta
		if _segundos_golpe <= 0.0:
			_golpeado = -1
	queue_redraw()


func _al_cambiar_vida(actual: int, maximo: int) -> void:
	if actual < _actual:
		_golpeado = actual
		_segundos_golpe = SEGUNDOS_GOLPE
	elif actual > _actual and actual <= maximo:
		if _golpeado < actual:
			_golpeado = -1
		_saltar(actual - 1)
	_actual = actual
	_maximo = maximo
	custom_minimum_size = Vector2(maximo * (LADO + SEPARACION), LADO)
	size = custom_minimum_size
	queue_redraw()


## El cuadro que toca a cada corazón.
func cuadro(indice: int) -> Cuadro:
	if indice == _golpeado:
		return Cuadro.GOLPE
	if indice < _actual:
		return Cuadro.LLENO
	if indice == _actual and Partida.vida.curandose():
		return Cuadro.CURANDOSE
	return Cuadro.VACIO


func _draw() -> void:
	for i in _maximo:
		var origen := Vector2(i * (LADO + SEPARACION), -float(_salto.get(i, 0)))
		var tipo := cuadro(i)
		if _hoja:
			draw_texture_rect_region(_hoja, Rect2(origen, Vector2(LADO, LADO)), Rect2(int(tipo) * LADO, 0, LADO, LADO))
		else:
			_dibujar_temporal(origen, tipo)


func _dibujar_temporal(origen: Vector2, tipo: Cuadro) -> void:
	var inicio := origen + Vector2(4, 4)
	# Primero el borde (la forma corrida 1 px a cada lado) y encima el relleno.
	for paso: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_pintar_forma(inicio + paso, BORDE)
	_pintar_forma(inicio, COLORES[tipo])
	if tipo == Cuadro.LLENO:
		draw_rect(Rect2(inicio + Vector2(1, 1), Vector2(2, 1)), BRILLO)


func _pintar_forma(inicio: Vector2, color: Color) -> void:
	for y in FORMA.size():
		var fila: String = FORMA[y]
		for x in fila.length():
			if fila[x] == "X":
				draw_rect(Rect2(inicio + Vector2(x, y), Vector2.ONE), color)


func _saltar(indice: int) -> void:
	var tween := create_tween()
	tween.tween_method(func(px: float) -> void: _salto[indice] = roundi(px), 0.0, 2.0, 0.08)
	tween.tween_method(func(px: float) -> void: _salto[indice] = roundi(px), 2.0, 0.0, 0.12)
	tween.tween_callback(func() -> void: _salto.erase(indice))
