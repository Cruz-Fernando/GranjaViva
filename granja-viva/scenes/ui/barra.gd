extends HBoxContainer
## Barra de objetos de abajo. Muestra Partida.barra, cuántos quedan de lo que se
## gasta y cuál ranura está elegida. Se cambia con las teclas 1 a 9 y 0, o la rueda.

const TAMANO_RANURA := Vector2(24, 24)
const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const ELEGIDA := Color(0.85, 0.22, 0.16)

var _estilo_normal := _estilo(MADERA, 1)
var _estilo_elegida := _estilo(ELEGIDA, 2)


func _ready() -> void:
	for i in Partida.barra.size():
		add_child(_crear_ranura())
	Partida.ranura_cambiada.connect(_al_cambiar_algo.unbind(1))
	Partida.inventario.cambio.connect(_al_cambiar_algo.unbind(2))
	_actualizar()


func _unhandled_input(event: InputEvent) -> void:
	for i in Partida.barra.size():
		if event.is_action_pressed("ranura_%d" % (i + 1)):
			Partida.elegir_ranura(i)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("barra_siguiente"):
		Partida.mover_ranura(1)
	elif event.is_action_pressed("barra_anterior"):
		Partida.mover_ranura(-1)


func _al_cambiar_algo() -> void:
	_actualizar()


func _actualizar() -> void:
	for i in get_child_count():
		var ranura: PanelContainer = get_child(i)
		var item := Partida.item(Partida.barra[i])
		var icono: TextureRect = ranura.get_node("Icono")
		var cantidad: Label = ranura.get_node("Cantidad")
		icono.texture = item.icono
		var elegida := i == Partida.ranura and Partida.sostenido == &""
		ranura.add_theme_stylebox_override("panel", _estilo_elegida if elegida else _estilo_normal)
		if item.tipo == ItemData.Tipo.HERRAMIENTA:
			cantidad.text = ""
			icono.modulate = Color.WHITE
		else:
			var hay := Partida.inventario.cantidad(item.id)
			cantidad.text = str(hay)
			icono.modulate = Color.WHITE if hay > 0 else Color(1, 1, 1, 0.35)


func _crear_ranura() -> PanelContainer:
	var ranura := PanelContainer.new()
	ranura.custom_minimum_size = TAMANO_RANURA
	var icono := TextureRect.new()
	icono.name = "Icono"
	icono.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ranura.add_child(icono)
	var cantidad := Label.new()
	cantidad.name = "Cantidad"
	cantidad.add_theme_font_size_override("font_size", 10)
	cantidad.add_theme_color_override("font_color", Color.WHITE)
	cantidad.add_theme_color_override("font_outline_color", Color(0.16, 0.11, 0.08))
	cantidad.add_theme_constant_override("outline_size", 3)
	cantidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cantidad.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	ranura.add_child(cantidad)
	return ranura


func _estilo(borde: Color, grosor: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = borde
	estilo.set_border_width_all(grosor)
	estilo.set_corner_radius_all(2)
	estilo.set_content_margin_all(1)
	return estilo
