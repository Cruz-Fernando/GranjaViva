class_name IconoPixel
extends Control
## Iconitos del HUD dibujados píxel a píxel con los colores de la paleta (ver
## docs/arte/GUIA_ESTILO.md): el durazno de la plata, el rayo de la energía y la
## mochila. Son tan pequeños que no vale la pena una hoja aparte; si el artista
## dibuja unos, se cambia este dibujo por su textura.

const CONTORNO := Color("21140e")
const COLORES := {
	"k": CONTORNO,
	"y": Color("ffe33e"),  # AMARILLO
	"Y": Color("fff6b0"),  # brillo del amarillo
	"n": Color("ff941b"),  # NARANJA
	"d": Color("ffb15c"),  # DURAZNO
	"r": Color("ec5f40"),  # DURAZNO_ROJO
	"g": Color("5eaa33"),  # HOJA
	"m": Color("90542b"),  # MADERA
	"M": Color("b67839"),  # MADERA_CLA
	"o": Color("653420"),  # MADERA_OSC
}
const FORMAS := {
	# La moneda del pueblo es el Durazno.
	&"durazno": [
		".....g..",
		"...kgg..",
		".kkkkkk.",
		"kyddddrk",
		"kdddddrk",
		"kddddrrk",
		".krrrrk.",
		"..kkkk..",
	],
	&"rayo": [
		"...kkkk",
		"..kYyk.",
		".kYyk..",
		"kYyyyk.",
		"kkkyyk.",
		"..kyk..",
		".kyk...",
		".kk....",
	],
	&"mochila": [
		"...kkkk...",
		"..k....k..",
		".kkkkkkkk.",
		"kMMmmmmmok",
		"kMmmkkmmok",
		"kmmmkykmok",
		"kmmmmmmmok",
		"kmmmmmmook",
		".kkkkkkkk.",
	],
}

@export var forma: StringName = &"durazno":
	set(valor):
		forma = valor
		update_minimum_size()
		queue_redraw()


func _init(cual: StringName = &"durazno") -> void:
	forma = cual
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _get_minimum_size() -> Vector2:
	var filas: Array = FORMAS.get(forma, [])
	if filas.is_empty():
		return Vector2.ZERO
	return Vector2(String(filas[0]).length(), filas.size())


func _draw() -> void:
	var filas: Array = FORMAS.get(forma, [])
	# Centrado en el espacio que le den, en píxeles enteros.
	var inicio := ((size - _get_minimum_size()) / 2).floor()
	for y in filas.size():
		var fila := String(filas[y])
		for x in fila.length():
			var letra := fila[x]
			if COLORES.has(letra):
				draw_rect(Rect2(inicio + Vector2(x, y), Vector2.ONE), COLORES[letra])
