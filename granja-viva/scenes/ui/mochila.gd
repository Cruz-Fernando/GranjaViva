extends PanelContainer
## La mochila (I o Tab): lo que Diana lleva y lo que puede fabricar con eso.
## Mientras está abierta el juego queda en pausa. Se cierra con I, Tab o Esc.

const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const TINTA := Color(0.24, 0.15, 0.08)

var _rejilla: GridContainer
var _recetas: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_armar()
	Partida.inventario.cambio.connect(_al_cambiar_inventario)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario") or (visible and event.is_action_pressed("pausa")):
		get_viewport().set_input_as_handled()
		alternar()


func alternar() -> void:
	visible = not visible
	get_tree().paused = visible
	if visible:
		_actualizar()
		_centrar.call_deferred()


## Se centra cuando ya se armó el contenido y se sabe cuánto mide.
func _centrar() -> void:
	reset_size()
	position = (get_viewport_rect().size - size) / 2


func _al_cambiar_inventario(_id: StringName, _cantidad: int) -> void:
	if visible:
		_actualizar()


func _actualizar() -> void:
	for hijo in _rejilla.get_children():
		hijo.queue_free()
	for item: ItemData in Partida.items():
		var hay := Partida.inventario.cantidad(item.id)
		if item.tipo == ItemData.Tipo.HERRAMIENTA or hay == 0:
			continue
		_rejilla.add_child(_casilla(item, hay))

	for hijo in _recetas.get_children():
		hijo.queue_free()
	for receta in Partida.recetas:
		var boton := Button.new()
		var ingredientes: PackedStringArray = []
		for id in receta.ingredientes:
			ingredientes.append("%d %s" % [receta.ingredientes[id], Partida.item(id).nombre])
		boton.text = "%s ×%d  ←  %s" % [Partida.item(receta.resultado).nombre, receta.cantidad, ", ".join(ingredientes)]
		boton.icon = Partida.item(receta.resultado).icono
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.disabled = not Partida.puede_fabricar(receta)
		boton.focus_mode = Control.FOCUS_NONE
		boton.add_theme_font_size_override("font_size", 10)
		_estilo_boton(boton)
		boton.pressed.connect(_fabricar.bind(receta))
		_recetas.add_child(boton)


## Clic en un objeto: Diana lo lleva en la mano (por ejemplo, para regalarlo).
func _al_tocar_casilla(evento: InputEvent, item: ItemData) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		Partida.sostener(item.id)
		alternar()


func _fabricar(receta: RecetaData) -> void:
	if Partida.fabricar(receta):
		EventBus.mensaje.emit("+%d %s" % [receta.cantidad, Partida.item(receta.resultado).nombre])
	_actualizar()


func _casilla(item: ItemData, hay: int) -> Control:
	var caja := PanelContainer.new()
	caja.custom_minimum_size = Vector2(24, 24)
	caja.tooltip_text = "%s (clic: llevar en la mano)" % item.nombre
	caja.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	caja.gui_input.connect(_al_tocar_casilla.bind(item))
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA.darkened(0.08)
	estilo.set_corner_radius_all(2)
	caja.add_theme_stylebox_override("panel", estilo)
	var icono := TextureRect.new()
	icono.texture = item.icono
	icono.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	caja.add_child(icono)
	var cantidad := Label.new()
	cantidad.text = str(hay)
	cantidad.add_theme_font_size_override("font_size", 10)
	cantidad.add_theme_color_override("font_color", Color.WHITE)
	cantidad.add_theme_color_override("font_outline_color", TINTA)
	cantidad.add_theme_constant_override("outline_size", 3)
	cantidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cantidad.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	caja.add_child(cantidad)
	return caja


func _armar() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = MADERA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(8)
	add_theme_stylebox_override("panel", estilo)

	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 12)
	add_child(columnas)

	var izquierda := VBoxContainer.new()
	izquierda.add_child(_titulo("Lo que llevas"))
	_rejilla = GridContainer.new()
	_rejilla.columns = 6
	_rejilla.custom_minimum_size = Vector2(6 * 26, 0)
	izquierda.add_child(_rejilla)
	columnas.add_child(izquierda)

	var derecha := VBoxContainer.new()
	derecha.add_child(_titulo("Fabricar"))
	_recetas = VBoxContainer.new()
	derecha.add_child(_recetas)
	var ayuda := _titulo("Clic en un objeto: llevarlo en la mano · I o Esc: cerrar")
	ayuda.add_theme_font_size_override("font_size", 10)
	ayuda.modulate.a = 0.7
	derecha.add_child(ayuda)
	columnas.add_child(derecha)


func _estilo_boton(boton: Button) -> void:
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var caja := StyleBoxFlat.new()
		caja.bg_color = {"normal": CREMA.darkened(0.12), "hover": CREMA.darkened(0.2), "pressed": CREMA.darkened(0.3), "disabled": CREMA.darkened(0.05)}[estado]
		caja.border_color = MADERA if estado != "disabled" else MADERA.lightened(0.5)
		caja.set_border_width_all(1)
		caja.set_corner_radius_all(2)
		caja.set_content_margin_all(3)
		boton.add_theme_stylebox_override(estado, caja)
	for estado in ["font_color", "font_hover_color", "font_pressed_color"]:
		boton.add_theme_color_override(estado, TINTA)
	boton.add_theme_color_override("font_disabled_color", Color(TINTA, 0.4))


func _titulo(texto: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_color_override("font_color", TINTA)
	etiqueta.add_theme_font_size_override("font_size", 10)
	return etiqueta
