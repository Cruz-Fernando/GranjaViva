class_name VentanaTablero
extends PanelContainer
## La ventana de un tablero de corcho (EventBus.tablero_pedido). Hay dos:
## - &"encargos", en la tienda de Don Aurelio: lo que piden los vecinos (se
##   acepta aquí mismo) y los encargos aceptados con lo que falta.
## - &"junta", en la casa comunal: los proyectos de la vereda (ver Metas y JuntaSim).
## ↑/↓ eligen, E hace lo de la fila elegida, Esc (o I) cierra. También con el ratón.
## Mientras está abierta el juego queda en pausa. Se arma en código, como la radio.

const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const TINTA := Color(0.24, 0.15, 0.08)
const VERDE := Color(0.22, 0.42, 0.18)
const GRIS := Color(0.45, 0.38, 0.3)
const ANCHO := 420.0

var tipo: StringName = &"encargos"
## Las filas que se pueden elegir: [{"boton": Button, "accion": Callable}].
var _elegibles: Array[Dictionary] = []
var _elegida := 0

var _titulo: Label
var _lista: VBoxContainer
var _pie: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar()
	hide()
	EventBus.tablero_pedido.connect(abrir)


func abrir(tipo_tablero: StringName) -> void:
	if visible:
		return
	tipo = tipo_tablero
	_elegida = 0
	show()
	Sonido.tocar(&"pasar_pagina")
	get_tree().paused = true
	actualizar()


func cerrar() -> void:
	hide()
	get_tree().paused = false


## Vuelve a armar las filas con lo de ahora (después de aceptar o aportar).
func actualizar() -> void:
	for hijo in _lista.get_children():
		_lista.remove_child(hijo)
		hijo.queue_free()
	_elegibles.clear()
	if tipo == &"encargos":
		_armar_encargos()
	_elegida = clampi(_elegida, 0, maxi(0, _elegibles.size() - 1))
	_marcar()
	_ubicar.call_deferred()


## Los textos de las filas, en orden (para las pruebas).
func textos() -> PackedStringArray:
	var lista: PackedStringArray = []
	for hijo in _lista.get_children():
		if hijo is Label or hijo is Button:
			lista.append(hijo.text)
	return lista


## Hace lo de la fila elegida (E). Devuelve false si no hay nada que hacer.
func activar() -> bool:
	if _elegibles.is_empty():
		return false
	var accion: Callable = _elegibles[_elegida]["accion"]
	accion.call()
	actualizar()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pausa") or event.is_action_pressed("inventario"):
		get_viewport().set_input_as_handled()
		cerrar()
	elif event.is_action_pressed("mover_arriba") or event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		_mover(-1)
	elif event.is_action_pressed("mover_abajo") or event.is_action_pressed("ui_down"):
		get_viewport().set_input_as_handled()
		_mover(1)
	elif event.is_action_pressed("interactuar") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		activar()


func _mover(paso: int) -> void:
	if _elegibles.is_empty():
		return
	_elegida = posmod(_elegida + paso, _elegibles.size())
	_marcar()


# ---------------------------------------------------------------- encargos

func _armar_encargos() -> void:
	var encargos := Metas.encargos
	_titulo.text = "Tablero de encargos"
	_seccion("Piden los vecinos")
	if encargos.ofrecidos.is_empty():
		_nota("Hoy no hay pedidos nuevos. Vuelva otro día o escuche la radio.")
	for o in encargos.ofrecidos:
		var e := encargos.encargo(StringName(o["id"]))
		if e == null:
			continue
		var paga := Partida.formatear_dinero(e.pago) if e.pago > 0 else "un regalo"
		_fila("%s: %s · %s · %s" % [Gente.nombre(e.vecino), e.que, Metas.texto_plazo(e.plazo), paga], _aceptar.bind(e.id))
	_seccion("Aceptados (%d de %d)" % [encargos.activos.size(), encargos.datos.maximo_activos])
	if encargos.activos.is_empty():
		_nota("Ninguno todavía.")
	for linea in Metas.lineas_encargos():
		_nota(linea, TINTA)
	if encargos.cabe_otro():
		_pie.text = "↑↓: elegir · E: aceptar el pedido · Esc: salir"
	else:
		_pie.text = "Ya tiene %d encargos: entregue uno antes de aceptar otro · Esc: salir" % encargos.datos.maximo_activos


func _aceptar(id: StringName) -> void:
	Metas.aceptar_encargo(id)


# ---------------------------------------------------------------- armado

func _seccion(texto: String) -> void:
	var etiqueta := _etiqueta(MADERA)
	etiqueta.text = texto
	_lista.add_child(etiqueta)


func _nota(texto: String, color := GRIS) -> void:
	var etiqueta := _etiqueta(color)
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = ANCHO - 24
	_lista.add_child(etiqueta)


func _fila(texto: String, accion: Callable, activa := true) -> void:
	var boton := Button.new()
	boton.text = texto
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.focus_mode = Control.FOCUS_NONE
	boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boton.custom_minimum_size = Vector2(ANCHO - 24, 0)
	boton.add_theme_font_size_override("font_size", 10)
	boton.disabled = not activa
	_estilo_boton(boton)
	var indice := _elegibles.size()
	boton.pressed.connect(func() -> void:
		_elegida = indice
		activar())
	_lista.add_child(boton)
	_elegibles.append({"boton": boton, "accion": accion})


## Resalta la fila elegida.
func _marcar() -> void:
	for i in _elegibles.size():
		var boton: Button = _elegibles[i]["boton"]
		var color := VERDE if i == _elegida else TINTA
		boton.add_theme_color_override("font_color", color)
		boton.add_theme_color_override("font_hover_color", color)
		boton.add_theme_color_override("font_disabled_color", GRIS)
		boton.modulate = Color.WHITE if i == _elegida else Color(1, 1, 1, 0.85)


func _ubicar() -> void:
	reset_size()
	var pantalla := get_viewport_rect().size
	size.x = ANCHO
	position = Vector2((pantalla.x - size.x) / 2, maxf(8.0, (pantalla.y - size.y) / 2 - 20))


func _armar() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = MADERA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(8)
	add_theme_stylebox_override("panel", estilo)
	custom_minimum_size = Vector2(ANCHO, 0)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 4)
	add_child(columna)
	_titulo = _etiqueta(MADERA)
	_titulo.add_theme_font_size_override("font_size", 12)
	columna.add_child(_titulo)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 3)
	columna.add_child(_lista)
	_pie = _etiqueta(MADERA)
	_pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pie.add_theme_font_size_override("font_size", 8)
	columna.add_child(_pie)


func _etiqueta(color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_size_override("font_size", 10)
	return etiqueta


func _estilo_boton(boton: Button) -> void:
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var caja := StyleBoxFlat.new()
		caja.bg_color = {"normal": CREMA.darkened(0.08), "hover": CREMA.darkened(0.18), "pressed": CREMA.darkened(0.28), "disabled": CREMA.darkened(0.04)}[estado]
		caja.border_color = MADERA
		caja.set_border_width_all(1)
		caja.set_corner_radius_all(2)
		caja.set_content_margin_all(3)
		boton.add_theme_stylebox_override(estado, caja)
