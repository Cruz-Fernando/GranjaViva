extends PanelContainer
## La mochila (I o Tab): los 36 espacios de Diana y lo que puede fabricar.
## La primera fila es la barra de abajo. Mientras está abierta el juego queda
## en pausa. Se cierra con I, Tab o Esc.
##
## Clic izquierdo agarra lo de un espacio y otro clic lo suelta en otro (si ahí
## hay algo, se intercambian). Clic derecho saca el objeto para llevarlo en la
## mano, por ejemplo para regalarlo.

const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const TINTA := Color(0.24, 0.15, 0.08)
const AGARRADO := Color(0.85, 0.22, 0.16)
const TAMANO_ESPACIO := Vector2(24, 24)

var _rejilla: GridContainer
var _espacios: Array[PanelContainer] = []
var _recetas: VBoxContainer
## Espacio agarrado con el primer clic, o -1.
var _agarrado := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_armar()
	Partida.inventario.cambio.connect(_al_cambiar_inventario.unbind(2))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario") or (visible and event.is_action_pressed("pausa")):
		get_viewport().set_input_as_handled()
		alternar()


func alternar() -> void:
	visible = not visible
	get_tree().paused = visible
	_agarrado = -1
	if visible:
		_actualizar()
		_centrar.call_deferred()


## Se centra cuando ya se armó el contenido y se sabe cuánto mide.
func _centrar() -> void:
	reset_size()
	position = (get_viewport_rect().size - size) / 2


func _al_cambiar_inventario() -> void:
	if visible:
		_actualizar()


func _actualizar() -> void:
	_actualizar_espacios()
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


func _actualizar_espacios() -> void:
	for i in Inventario.ESPACIOS:
		var caja := _espacios[i]
		var item := Partida.item(Partida.inventario.id_en(i))
		var icono: TextureRect = caja.get_node("Icono")
		var cantidad: Label = caja.get_node("Cantidad")
		icono.texture = item.icono if item else null
		cantidad.text = str(Partida.inventario.cantidad_en(i)) if item and item.tipo != ItemData.Tipo.HERRAMIENTA else ""
		caja.tooltip_text = item.nombre if item else ""
		caja.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if item or _agarrado >= 0 else Control.CURSOR_ARROW
		caja.add_theme_stylebox_override("panel", _estilo_espacio(i < Inventario.ESPACIOS_BARRA, i == _agarrado))


func _al_tocar_espacio(evento: InputEvent, indice: int) -> void:
	if not (evento is InputEventMouseButton and evento.pressed):
		return
	match evento.button_index:
		MOUSE_BUTTON_LEFT:
			if _agarrado >= 0:
				Partida.inventario.mover(_agarrado, indice)
				_agarrado = -1
			elif not Partida.inventario.esta_vacio(indice):
				_agarrado = indice
			_actualizar_espacios()
		MOUSE_BUTTON_RIGHT:
			if not Partida.inventario.esta_vacio(indice):
				Partida.sostener(Partida.inventario.id_en(indice))
				alternar()


func _fabricar(receta: RecetaData) -> void:
	if not Partida.inventario.cabe(receta.resultado, receta.cantidad):
		EventBus.mensaje.emit("La mochila está llena.")
		return
	if Partida.fabricar(receta):
		EventBus.mensaje.emit("+%d %s" % [receta.cantidad, Partida.item(receta.resultado).nombre])
	_actualizar()


func _crear_espacio(indice: int) -> PanelContainer:
	var caja := PanelContainer.new()
	caja.custom_minimum_size = TAMANO_ESPACIO
	caja.gui_input.connect(_al_tocar_espacio.bind(indice))
	var icono := TextureRect.new()
	icono.name = "Icono"
	icono.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(icono)
	var cantidad := Label.new()
	cantidad.name = "Cantidad"
	cantidad.add_theme_font_size_override("font_size", 10)
	cantidad.add_theme_color_override("font_color", Color.WHITE)
	cantidad.add_theme_color_override("font_outline_color", TINTA)
	cantidad.add_theme_constant_override("outline_size", 3)
	cantidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cantidad.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	cantidad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(cantidad)
	return caja


func _estilo_espacio(es_barra: bool, agarrado: bool) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA.darkened(0.16 if es_barra else 0.08)
	estilo.set_corner_radius_all(2)
	if agarrado:
		estilo.border_color = AGARRADO
		estilo.set_border_width_all(2)
	return estilo


func _armar() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = MADERA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(8)
	add_theme_stylebox_override("panel", estilo)

	var filas := VBoxContainer.new()
	filas.add_theme_constant_override("separation", 6)
	add_child(filas)

	var arriba := VBoxContainer.new()
	arriba.add_child(_titulo("Lo que llevas (la primera fila es la barra)"))
	_rejilla = GridContainer.new()
	_rejilla.columns = Inventario.ESPACIOS_BARRA
	_rejilla.add_theme_constant_override("h_separation", 2)
	_rejilla.add_theme_constant_override("v_separation", 2)
	for i in Inventario.ESPACIOS:
		var caja := _crear_espacio(i)
		_espacios.append(caja)
		_rejilla.add_child(caja)
	arriba.add_child(_rejilla)
	filas.add_child(arriba)

	var abajo := VBoxContainer.new()
	abajo.add_child(_titulo("Fabricar"))
	_recetas = VBoxContainer.new()
	abajo.add_child(_recetas)
	filas.add_child(abajo)

	var ayuda := _titulo("Clic: mover · Clic derecho: llevar en la mano · I o Esc: cerrar")
	ayuda.modulate.a = 0.7
	filas.add_child(ayuda)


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
