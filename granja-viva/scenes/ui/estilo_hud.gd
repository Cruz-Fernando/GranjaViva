class_name EstiloHud
extends RefCounted
## Los colores, marcos y botones de las ventanas (tienda, mochila, ayuda), para
## que todas se vean como el reloj del HUD: madera con clavos, tira de ruana arriba
## y centro crema. Las reglas están en docs/arte/GUIA_ESTILO.md ("Interfaz").

const MARCO := preload("res://assets/sprites/ui/hud_marco.png")
const RANURA := "res://assets/sprites/ui/hud_ranura.png"
const RANURA_ELEGIDA := "res://assets/sprites/ui/hud_ranura_elegida.png"

const CREMA := Color(0.937, 0.886, 0.765)
const MADERA := Color(0.42, 0.27, 0.15)
const TINTA := Color(0.24, 0.15, 0.08)
## Precios y lo que sale bien (verde hoja oscuro, legible sobre crema).
const VERDE := Color(0.2, 0.4, 0.16)
## Lo que no se puede (TEJA_OSC de la paleta).
const ROJO := Color("8d251b")
const RUANA := Color(0.85, 0.22, 0.16)
const AMARILLO := Color("ffe33e")
const CONTORNO_LETRA := Color(0.16, 0.11, 0.08)
const LETRA := 10
## Lo que dura abrir o cerrar una ventana.
const SEGUNDOS_VENTANA := 0.12


## El marco de madera y ruana del reloj, para una ventana entera.
static func marco(margen := 10) -> StyleBoxTexture:
	var estilo := StyleBoxTexture.new()
	estilo.texture = MARCO
	estilo.texture_margin_left = 6
	estilo.texture_margin_top = 8
	estilo.texture_margin_right = 6
	estilo.texture_margin_bottom = 6
	estilo.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	estilo.content_margin_left = margen
	estilo.content_margin_right = margen
	estilo.content_margin_top = margen + 2
	estilo.content_margin_bottom = margen - 2
	return estilo


## Una ranura de madera (la elegida con la tela de ruana), como las de la barra.
static func ranura(elegida := false) -> StyleBox:
	var ruta := RANURA_ELEGIDA if elegida else RANURA
	if ResourceLoader.exists(ruta):
		var estilo := StyleBoxTexture.new()
		estilo.texture = load(ruta)
		estilo.set_texture_margin_all(5)
		estilo.set_content_margin_all(2)
		return estilo
	return caja(CREMA.darkened(0.12), RUANA if elegida else MADERA, 2 if elegida else 1)


static func caja(fondo: Color, borde: Color, grosor := 1, margen := 2) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(grosor)
	estilo.set_corner_radius_all(2)
	estilo.set_content_margin_all(margen)
	return estilo


## Viste un botón con cajas crema y borde de madera. [param grande]: el de la acción
## principal (comprar, vender), en ruana.
static func boton(b: Button, grande := false) -> void:
	var base := RUANA if grande else CREMA.darkened(0.12)
	var colores := {
		"normal": base,
		"hover": base.lightened(0.12) if grande else CREMA.darkened(0.2),
		"pressed": base.darkened(0.2),
		"focus": base,
		"disabled": CREMA.darkened(0.06),
	}
	for estado: String in colores:
		var estilo := caja(colores[estado], MADERA if estado != "disabled" else MADERA.lightened(0.5), 1, 4 if grande else 2)
		if estado == "focus":
			estilo.draw_center = false
			estilo.border_color = AMARILLO
		b.add_theme_stylebox_override(estado, estilo)
	var letra := Color.WHITE if grande else TINTA
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, letra)
	b.add_theme_color_override("font_disabled_color", Color(TINTA, 0.4))
	if grande:
		b.add_theme_color_override("font_outline_color", CONTORNO_LETRA)
		b.add_theme_constant_override("outline_size", 3)
	b.add_theme_font_size_override("font_size", LETRA)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(clic)


static func etiqueta(texto: String, color := TINTA) -> Label:
	var e := Label.new()
	e.text = texto
	e.add_theme_color_override("font_color", color)
	e.add_theme_font_size_override("font_size", LETRA)
	return e


## Letra blanca con contorno oscuro, para lo que va sobre el mundo o sobre madera.
static func etiqueta_clara(texto: String, color := Color.WHITE) -> Label:
	var e := etiqueta(texto, color)
	e.add_theme_color_override("font_outline_color", CONTORNO_LETRA)
	e.add_theme_constant_override("outline_size", 3)
	return e


## El clic de los botones: el pasar página de la libreta, bajito.
static func clic() -> void:
	Sonido.tocar(&"pasar_pagina")


## Aparece la ventana: se aclara y crece un poquito desde el centro (0,12 s).
static func aparecer(ventana: Control) -> void:
	ventana.pivot_offset = ventana.size / 2
	ventana.modulate.a = 0.0
	ventana.scale = Vector2(0.96, 0.96)
	var tween := ventana.create_tween().set_parallel()
	tween.tween_property(ventana, "modulate:a", 1.0, SEGUNDOS_VENTANA)
	tween.tween_property(ventana, "scale", Vector2.ONE, SEGUNDOS_VENTANA).set_ease(Tween.EASE_OUT)
