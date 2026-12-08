extends Control
## Barra de objetos de abajo: los 5 primeros espacios de la mochila
## (Inventario.ESPACIOS_BARRA). Se elige con las teclas 1 a 5, la rueda del ratón
## o un clic en la ranura. Cada ranura lleva su número de tecla arriba a la
## izquierda y la cantidad abajo a la derecha; la elegida tiene la tela de ruana y
## sobresale un poco. Las regaderas llevan debajo del ícono una barrita con el
## agua que les queda, que parpadea cuando quedan menos de 3 cargas.
## A la derecha, la mochila: un clic la abre (igual que I o Tab).
##
## Los hijos de este nodo son solo las ranuras, en orden (get_child(i) es la i).

## Se pidió abrir la mochila con el botón de la barra.
signal mochila_pedida

## Lado de una ranura. La de 24 de antes se veía apretada con el número de tecla.
const LADO := 30
const SEPARACION := 4
## Cuánto sube la ranura elegida sobre las demás.
const ALZA := 3
const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const ELEGIDA := Color(0.85, 0.22, 0.16)
const AMARILLO := Color("ffe33e")
const TINTA_CLARA := Color(1, 1, 1)
const CONTORNO_LETRA := Color(0.16, 0.11, 0.08)
const AGUA_FONDO := preload("res://assets/sprites/temporal/barra_agua_fondo.png")
const AGUA_LLENO := preload("res://assets/sprites/temporal/barra_agua.png")
const AGUA_POCA := preload("res://assets/sprites/temporal/barra_agua_poca.png")
## Con menos de estas cargas la barrita parpadea.
const POCA_AGUA := 3
const PARPADEO := 0.25
## Dónde va la barrita de 12x2 dentro de la ranura: centrada, debajo del ícono.
const POSICION_AGUA := Vector2(9, 25)
## Las ranuras dibujadas (madera; la elegida con tela de ruana). Si no están, cuadros lisos.
const RANURA := "res://assets/sprites/ui/hud_ranura.png"
const RANURA_ELEGIDA := "res://assets/sprites/ui/hud_ranura_elegida.png"
## Ancho del botón de la mochila, a la derecha de la última ranura.
const ANCHO_MOCHILA := 22

var _parpadeo_claro := false
var _estilo_normal := _estilo_dibujado(RANURA, MADERA, 1)
var _estilo_elegida := _estilo_dibujado(RANURA_ELEGIDA, ELEGIDA, 2)
var _boton_mochila: PanelContainer


## Lo que ocupa la barra con el botón de la mochila (para el HUD y las pruebas).
static func tamano() -> Vector2:
	var ancho := Inventario.ESPACIOS_BARRA * (LADO + SEPARACION) + ANCHO_MOCHILA
	return Vector2(ancho, LADO + ALZA)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = tamano()
	for i in Inventario.ESPACIOS_BARRA:
		add_child(_crear_ranura(i))
	_boton_mochila = _crear_boton_mochila()
	add_child(_boton_mochila, false, Node.INTERNAL_MODE_BACK)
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
		var tecla: Label = ranura.get_node("Tecla")
		var elegida := es_elegida(i)
		ranura.add_theme_stylebox_override("panel", _estilo_elegida if elegida else _estilo_normal)
		ranura.position = Vector2(i * (LADO + SEPARACION), 0 if elegida else ALZA)
		tecla.add_theme_color_override("font_color", AMARILLO if elegida else TINTA_CLARA)
		icono.texture = Partida.icono_de(item)
		var hay := Partida.inventario.cantidad_en(i)
		cantidad.text = str(hay) if item and item.tipo != ItemData.Tipo.HERRAMIENTA else ""
		ranura.tooltip_text = item.nombre if item else ""
		var agua: TextureProgressBar = ranura.get_node("Capa/Agua")
		agua.visible = item != null and RegaderasSim.tiene_capacidad(item)
		if agua.visible:
			agua.max_value = RegaderasSim.capacidad(item)
			agua.value = Partida.regaderas.cargas(item)
			agua.texture_progress = AGUA_POCA if _parpadeo_claro and agua.value < POCA_AGUA else AGUA_LLENO


## Si la ranura [param i] es la que Diana tiene en la mano.
func es_elegida(i: int) -> bool:
	return i == Partida.ranura and Partida.sostenido == &""


## Alterna el relleno de las barritas con poca agua.
func _parpadear() -> void:
	_parpadeo_claro = not _parpadeo_claro
	for ranura in get_children():
		var agua: TextureProgressBar = ranura.get_node("Capa/Agua")
		if agua.visible and agua.value < POCA_AGUA:
			agua.texture_progress = AGUA_POCA if _parpadeo_claro else AGUA_LLENO


func _al_tocar_ranura(evento: InputEvent, indice: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		Partida.elegir_ranura(indice)


func _crear_ranura(indice: int) -> PanelContainer:
	var ranura := PanelContainer.new()
	ranura.name = "Ranura%d" % (indice + 1)
	ranura.size = Vector2(LADO, LADO)
	ranura.custom_minimum_size = Vector2(LADO, LADO)
	ranura.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ranura.gui_input.connect(_al_tocar_ranura.bind(indice))
	var icono := TextureRect.new()
	icono.name = "Icono"
	icono.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ranura.add_child(icono)
	var tecla := _letra(str(indice + 1))
	tecla.name = "Tecla"
	tecla.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var cantidad := _letra("")
	cantidad.name = "Cantidad"
	cantidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cantidad.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	ranura.add_child(cantidad)
	# La barrita de agua y el número de tecla van en una capa aparte para ponerlos a mano.
	var capa := Control.new()
	capa.name = "Capa"
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ranura.add_child(capa)
	ranura.add_child(tecla)
	var agua := TextureProgressBar.new()
	agua.name = "Agua"
	agua.texture_under = AGUA_FONDO
	agua.texture_progress = AGUA_LLENO
	agua.position = POSICION_AGUA - Vector2(1, 1)  # la capa empieza dentro del margen de 1
	agua.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agua.visible = false
	capa.add_child(agua)
	return ranura


## El botón de la mochila: la bolsa y la tecla I. Abre la mochila con un clic.
func _crear_boton_mochila() -> PanelContainer:
	var boton := PanelContainer.new()
	boton.name = "BotonMochila"
	boton.position = Vector2(Inventario.ESPACIOS_BARRA * (LADO + SEPARACION), ALZA)
	boton.size = Vector2(ANCHO_MOCHILA, LADO)
	boton.tooltip_text = "Mochila (I o Tab)"
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.add_theme_stylebox_override("panel", _estilo_normal)
	var bolsa := IconoPixel.new(&"mochila")
	bolsa.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	boton.add_child(bolsa)
	var tecla := _letra("I")
	tecla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tecla.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	boton.add_child(tecla)
	boton.gui_input.connect(_al_tocar_mochila)
	return boton


func _al_tocar_mochila(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		mochila_pedida.emit()


func _letra(texto: String) -> Label:
	var letra := Label.new()
	letra.text = texto
	letra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letra.add_theme_font_size_override("font_size", 10)
	letra.add_theme_color_override("font_color", TINTA_CLARA)
	letra.add_theme_color_override("font_outline_color", CONTORNO_LETRA)
	letra.add_theme_constant_override("outline_size", 3)
	return letra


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
