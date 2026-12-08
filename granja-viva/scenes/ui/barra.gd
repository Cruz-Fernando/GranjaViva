extends HBoxContainer
## Barra de objetos de abajo: los 12 primeros espacios de la mochila, cuántos hay
## de cada cosa y cuál está elegido. Se cambia con las teclas 1 a 0, - e =, o la rueda.
## Las regaderas llevan debajo del ícono una barrita con el agua que les queda, que
## parpadea cuando quedan menos de 3 cargas.

const TAMANO_RANURA := Vector2(24, 24)
const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const ELEGIDA := Color(0.85, 0.22, 0.16)
const AGUA_FONDO := preload("res://assets/sprites/temporal/barra_agua_fondo.png")
const AGUA_LLENO := preload("res://assets/sprites/temporal/barra_agua.png")
const AGUA_POCA := preload("res://assets/sprites/temporal/barra_agua_poca.png")
## Con menos de estas cargas la barrita parpadea.
const POCA_AGUA := 3
const PARPADEO := 0.25
## Dónde va la barrita de 12x2 dentro de la ranura: centrada, justo debajo del ícono.
const POSICION_AGUA := Vector2(6, 20)
## Las ranuras dibujadas (madera; la elegida con tela de ruana). Si no están, cuadros lisos.
const RANURA := "res://assets/sprites/ui/hud_ranura.png"
const RANURA_ELEGIDA := "res://assets/sprites/ui/hud_ranura_elegida.png"

var _parpadeo_claro := false
var _estilo_normal := _estilo_dibujado(RANURA, MADERA, 1)
var _estilo_elegida := _estilo_dibujado(RANURA_ELEGIDA, ELEGIDA, 2)


func _ready() -> void:
	for i in Inventario.ESPACIOS_BARRA:
		add_child(_crear_ranura())
	Partida.ranura_cambiada.connect(_al_cambiar_algo.unbind(1))
	Partida.inventario.espacio_cambiado.connect(_al_cambiar_algo.unbind(1))
	Partida.regaderas.cambio.connect(_al_cambiar_algo.unbind(3))
	SaveManager.partida_cargada.connect(_al_cambiar_algo)
	var reloj := Timer.new()
	reloj.wait_time = PARPADEO
	reloj.autostart = true
	reloj.timeout.connect(_parpadear)
	add_child(reloj, false, Node.INTERNAL_MODE_BACK)
	_actualizar()


func _unhandled_input(event: InputEvent) -> void:
	for i in Inventario.ESPACIOS_BARRA:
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
		var item := Partida.item(Partida.inventario.id_en(i))
		var icono: TextureRect = ranura.get_node("Icono")
		var cantidad: Label = ranura.get_node("Cantidad")
		var elegida := i == Partida.ranura and Partida.sostenido == &""
		ranura.add_theme_stylebox_override("panel", _estilo_elegida if elegida else _estilo_normal)
		icono.texture = Partida.icono_de(item)
		var hay := Partida.inventario.cantidad_en(i)
		cantidad.text = str(hay) if item and item.tipo != ItemData.Tipo.HERRAMIENTA else ""
		var agua: TextureProgressBar = ranura.get_node("Capa/Agua")
		agua.visible = item != null and RegaderasSim.tiene_capacidad(item)
		if agua.visible:
			agua.max_value = RegaderasSim.capacidad(item)
			agua.value = Partida.regaderas.cargas(item)
			agua.texture_progress = AGUA_POCA if _parpadeo_claro and agua.value < POCA_AGUA else AGUA_LLENO


## Alterna el relleno de las barritas con poca agua.
func _parpadear() -> void:
	_parpadeo_claro = not _parpadeo_claro
	for ranura in get_children():
		var agua: TextureProgressBar = ranura.get_node("Capa/Agua")
		if agua.visible and agua.value < POCA_AGUA:
			agua.texture_progress = AGUA_POCA if _parpadeo_claro else AGUA_LLENO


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
	# La barrita de agua va en una capa aparte para ponerla a mano y no estirarla.
	var capa := Control.new()
	capa.name = "Capa"
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ranura.add_child(capa)
	var agua := TextureProgressBar.new()
	agua.name = "Agua"
	agua.texture_under = AGUA_FONDO
	agua.texture_progress = AGUA_LLENO
	agua.position = POSICION_AGUA - Vector2(1, 1)  # la capa empieza dentro del margen de 1
	agua.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agua.visible = false
	capa.add_child(agua)
	return ranura


func _estilo_dibujado(ruta: String, borde: Color, grosor: int) -> StyleBox:
	if not ResourceLoader.exists(ruta):
		return _estilo(borde, grosor)
	var estilo := StyleBoxTexture.new()
	estilo.texture = load(ruta)
	estilo.set_texture_margin_all(5)
	estilo.set_content_margin_all(1)
	return estilo


func _estilo(borde: Color, grosor: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = borde
	estilo.set_border_width_all(grosor)
	estilo.set_corner_radius_all(2)
	estilo.set_content_margin_all(1)
	return estilo
