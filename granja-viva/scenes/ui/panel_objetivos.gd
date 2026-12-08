class_name PanelObjetivos
extends PanelContainer
## El panel de objetivos, arriba a la derecha bajo el reloj: los encargos
## aceptados con lo que falta ("Rosalba: Huevo 4/12 · quedan 2 días"), quién está
## pidiendo algo, cuánto van los proyectos de la Junta y los objetivos de la
## historia del momento (Metas). Se pliega y
## se despliega con O (acción "objetivos"). Lo pone en el HUD MetasHud.

const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765, 0.92)
const TINTA := Color(0.24, 0.15, 0.08)
const VERDE := Color(0.22, 0.42, 0.18)
const GRIS := Color(0.45, 0.38, 0.3)
## La zona libre que deja el HUD arriba a la derecha, bajo el reloj y el estado:
## x de 502 a 636 y y de 66 a 176 (la vigila test_interfaz). Si no cabe todo,
## se cortan las últimas líneas y queda "…".
const ZONA := Rect2(502, 66, 134, 110)
const ANCHO := 134.0
const MARCA_CORTE := "…"

## Plegado solo se ve el título.
var plegado := false

var _titulo: Label
var _lista: VBoxContainer
## Sube con cada actualizar(): un ajuste viejo que sigue esperando se cancela.
var _vuelta := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_armar()
	Metas.cambio.connect(actualizar)
	Partida.inventario.cambio.connect(func(_id: StringName, _n: int) -> void: actualizar())
	TimeManager.dia_empezado.connect(func(_f: Fecha) -> void: actualizar())
	actualizar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("objetivos"):
		get_viewport().set_input_as_handled()
		plegar(not plegado)


func plegar(si: bool) -> void:
	plegado = si
	Sonido.tocar(&"pasar_pagina")
	actualizar()


## Los textos que se ven, en orden (para las pruebas).
func textos() -> PackedStringArray:
	var lista: PackedStringArray = [_titulo.text]
	if not plegado:
		for hijo in _lista.get_children():
			if hijo is Label:
				lista.append(hijo.text)
	return lista


func actualizar() -> void:
	for hijo in _lista.get_children():
		_lista.remove_child(hijo)
		hijo.queue_free()
	var encargos := Metas.lineas_encargos()
	var historia := Metas.textos_objetivos()
	var piden := Metas.quienes_piden()
	var junta := Metas.lineas_junta()
	var cuantos := encargos.size() + historia.size() + (1 if Metas.texto_feria() != "" else 0)
	_titulo.text = "Objetivos (O)" if cuantos == 0 else "Objetivos: %d (O)" % cuantos
	_lista.visible = not plegado
	if not plegado:
		if not encargos.is_empty():
			_linea("Encargos", MADERA)
			for i in encargos.size():
				_linea(encargos[i], VERDE if Metas.encargo_completo(i) else TINTA)
		if Metas.texto_feria() != "":
			_linea(Metas.texto_feria(), VERDE)
		if not piden.is_empty():
			_linea("Piden: " + ", ".join(piden), GRIS)
		if not junta.is_empty():
			_linea("Junta", MADERA)
			for texto in junta:
				_linea(texto, TINTA)
		if not historia.is_empty():
			_linea("Historia", MADERA)
			for texto in historia:
				_linea("· " + texto, TINTA)
		if encargos.is_empty() and historia.is_empty() and piden.is_empty() and junta.is_empty():
			_linea("Nada pendiente. Mire el tablero de la tienda.", GRIS)
	_ajustar()


func _linea(texto: String, color: Color) -> void:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_size_override("font_size", 10)
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = ANCHO - 10
	_lista.add_child(etiqueta)


## Lo pone en la zona libre y, si queda más alto, quita las últimas líneas. El
## tamaño mínimo de los contenedores se actualiza al cuadro siguiente: por eso
## espera un cuadro después de cada cambio.
func _ajustar() -> void:
	_vuelta += 1
	var esta := _vuelta
	position = ZONA.position
	for i in 30:
		await get_tree().process_frame
		if esta != _vuelta or not is_inside_tree():
			return
		size = Vector2(ANCHO, 0)
		reset_size()
		position = ZONA.position
		var lineas := _lista.get_child_count()
		if size.y <= ZONA.size.y or lineas <= 1:
			return
		var ultima := _lista.get_child(lineas - 1)
		_lista.remove_child(ultima)
		ultima.queue_free()
		var anterior: Label = _lista.get_child(lineas - 2)
		if not anterior.text.ends_with(MARCA_CORTE):
			anterior.text += " " + MARCA_CORTE


func _armar() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = MADERA
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(2)
	estilo.set_content_margin_all(4)
	add_theme_stylebox_override("panel", estilo)
	custom_minimum_size = Vector2(ANCHO, 0)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 1)
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(columna)
	_titulo = Label.new()
	_titulo.add_theme_color_override("font_color", MADERA)
	_titulo.add_theme_font_size_override("font_size", 10)
	columna.add_child(_titulo)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 1)
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(_lista)
