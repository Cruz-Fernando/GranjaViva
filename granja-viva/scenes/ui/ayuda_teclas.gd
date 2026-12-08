class_name AyudaTeclas
extends Control
## La ayuda de los controles: abajo a la izquierda siempre está la tira "H  Controles";
## con H o F1 (acción `ayuda`) se abre o se cierra el panel con todas las teclas.
## No pausa el juego ni recibe el ratón: se puede jugar con él abierto.
##
## La primera vez que se juega se abre solo unos segundos. Eso se recuerda en
## user://ajustes.cfg (no es parte de la partida). Sin ventana (las pruebas) no se
## abre solo ni se escribe el archivo.

const AJUSTES := "user://ajustes.cfg"
## Lo que dura abierto la primera vez.
const SEGUNDOS_PRIMERA_VEZ := 9.0
## [tecla, para qué]. La tecla corta para que quepa en el chip.
const FILAS := [
	["WASD", "Caminar (o las flechas)"],
	["C", "Usar lo de la mano (o clic)"],
	["E", "Hablar, recoger, abrir (o clic der.)"],
	["1-5", "Elegir de la barra (o rueda)"],
	["I", "Mochila (o Tab)"],
	["L", "Libreta de campo"],
	["E", "En un letrero: el mapa"],
	["Esc", "Cerrar ventanas"],
	["H", "Esta ayuda (o F1)"],
]

var _panel: PanelContainer
var _tira: PanelContainer
## Segundos que le quedan abierto solo (la primera vez); 0: lo abrió el jugador.
var _segundos := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_armar()
	_panel.hide()
	if DisplayServer.get_name() != "headless" and not _ya_la_vio():
		mostrar_por(SEGUNDOS_PRIMERA_VEZ)
		_anotar_vista()


func esta_abierta() -> bool:
	return _panel.visible


func alternar() -> void:
	_segundos = 0.0
	_panel.visible = not _panel.visible
	_tira.visible = not _panel.visible
	if _panel.visible:
		EstiloHud.aparecer(_panel)


## Abre el panel y lo cierra solo después de [param segundos].
func mostrar_por(segundos: float) -> void:
	if not _panel.visible:
		alternar()
	_segundos = segundos


func _process(delta: float) -> void:
	if _segundos > 0.0:
		_segundos -= delta
		if _segundos <= 0.0 and _panel.visible:
			alternar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ayuda"):
		get_viewport().set_input_as_handled()
		alternar()


func _ya_la_vio() -> bool:
	var ajustes := ConfigFile.new()
	return ajustes.load(AJUSTES) == OK and bool(ajustes.get_value("ayuda", "vista", false))


func _anotar_vista() -> void:
	var ajustes := ConfigFile.new()
	ajustes.load(AJUSTES)
	ajustes.set_value("ayuda", "vista", true)
	ajustes.save(AJUSTES)


func _armar() -> void:
	var alto := get_viewport_rect().size.y
	# La tira de siempre, abajo a la izquierda.
	_tira = PanelContainer.new()
	_tira.name = "Tira"
	_tira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tira.add_theme_stylebox_override("panel", EstiloHud.caja(Color(EstiloHud.TINTA, 0.55), Color(0, 0, 0, 0), 0, 1))
	_tira.add_child(_fila("H", "Controles", true))
	_tira.position = Vector2(4, alto - 4 - 14)
	add_child(_tira)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", EstiloHud.marco(7))
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 1)
	lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lista.add_child(EstiloHud.etiqueta("Controles", EstiloHud.MADERA))
	for fila: Array in FILAS:
		lista.add_child(_fila(fila[0], fila[1], false))
	_panel.add_child(lista)
	add_child(_panel)
	_panel.reset_size()
	_panel.position = Vector2(4, alto - 4 - _panel.get_combined_minimum_size().y)


## Una fila: el chip con la tecla y lo que hace.
func _fila(tecla: String, que: String, clara: bool) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", EstiloHud.caja(EstiloHud.CREMA.darkened(0.12), EstiloHud.MADERA, 1, 0))
	chip.custom_minimum_size = Vector2(24 if not clara else 10, 11)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var letra := EstiloHud.etiqueta(tecla)
	letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(letra)
	fila.add_child(chip)
	fila.add_child(EstiloHud.etiqueta_clara(que) if clara else EstiloHud.etiqueta(que))
	return fila
