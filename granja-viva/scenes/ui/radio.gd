extends PanelContainer
## La ventana de la radio comunitaria. Se abre con EventBus.radio_pedida y
## "transmite" la emisión del día línea por línea, letra por letra: saludo,
## pronóstico de mañana, precios, una noticia y el cierre (RadioSim arma el texto).
## La emisión es la misma todo el día y no repite siempre lo mismo: la arma
## Gente.radio (RadioSim), que recuerda qué líneas ya sonaron.
## E adelanta; al final E (o Esc) apaga la radio. Mientras suena, el juego queda en pausa.

const LETRAS_POR_SEGUNDO := 45.0
## Silencio entre una línea y la siguiente.
const PAUSA_ENTRE_LINEAS := 0.9
const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const TINTA := Color(0.24, 0.15, 0.08)
const ROJO := Color(0.72, 0.2, 0.16)
const ANCHO := 440.0
const ANCHO_TEXTO := 412.0

## Lo que dice la emisión de hoy, en orden.
var lineas: Array[String] = []

var _mostradas := 0
var _tween: Tween
var _escribiendo: Label
var _lista: VBoxContainer
var _pie: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar()
	hide()
	EventBus.radio_pedida.connect(abrir)


## Prende la radio con la emisión de hoy.
func abrir() -> void:
	if visible:
		return
	lineas = emision_de_hoy(Gente.radio)
	for hijo in _lista.get_children():
		hijo.queue_free()
	_mostradas = 0
	_escribiendo = null
	show()
	get_tree().paused = true
	_ubicar()
	_siguiente()


## Arma la emisión con lo del momento: clima, fecha y precios de data/items
## (solo de lo que Diana conoce: Partida.conocidos).
static func emision_de_hoy(radio: RadioSim) -> Array[String]:
	var fecha := TimeManager.fecha
	var azar := RandomNumberGenerator.new()
	azar.seed = fecha.dia_total()
	var precios := []
	# Solo lo que Diana conoce y no es baratísimo. Las líneas dicen "{precio} Duraznos".
	for p: Dictionary in RadioSim.elegir_precios(Partida.items(), azar, Partida.conocidos, Partida.economia.precio_minimo_radio):
		precios.append({"producto": p["producto"], "precio": Partida.formatear_dinero(p["precio"]).trim_suffix(" Dz")})
	var marcas := {"dia": fecha.dia, "temporada": Calendario.nombre_temporada(fecha.temporada)}
	return radio.emision_del_dia(fecha.dia_total(), Gente.contexto_general(), precios, marcas, azar, Metas.avisos_radio())


func cerrar() -> void:
	if _tween:
		_tween.kill()
	hide()
	get_tree().paused = false


## Cuántas líneas ya se ven (la que se está escribiendo cuenta).
func mostradas() -> int:
	return _mostradas


func termino() -> bool:
	return _mostradas >= lineas.size() and _escribiendo == null


## Lo que hace E: completa la línea que se escribe, salta la pausa o apaga al final.
func adelantar() -> void:
	if termino():
		cerrar()
	elif _escribiendo:
		_tween.kill()
		_escribiendo.visible_ratio = 1.0
		_terminar_linea()
	else:
		_tween.kill()
		_siguiente()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		cerrar()
	elif event.is_action_pressed("interactuar") or event.is_action_pressed("usar_herramienta") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		adelantar()


func _siguiente() -> void:
	if _mostradas >= lineas.size():
		_pie.text = "E: apagar la radio"
		return
	var texto := lineas[_mostradas]
	_mostradas += 1
	_escribiendo = _etiqueta(TINTA)
	_escribiendo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_escribiendo.custom_minimum_size = Vector2(ANCHO_TEXTO, 0)
	_escribiendo.text = texto
	_escribiendo.visible_ratio = 0.0
	_lista.add_child(_escribiendo)
	_pie.text = "E: seguir"
	_ubicar.call_deferred()
	_tween = create_tween()
	_tween.tween_property(_escribiendo, "visible_ratio", 1.0, texto.length() / LETRAS_POR_SEGUNDO)
	_tween.tween_callback(_terminar_linea)


## La línea ya se ve completa: un silencio y sigue la otra.
func _terminar_linea() -> void:
	_escribiendo = null
	if _mostradas >= lineas.size():
		_pie.text = "E: apagar la radio"
		return
	_tween = create_tween()
	_tween.tween_interval(PAUSA_ENTRE_LINEAS)
	_tween.tween_callback(_siguiente)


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

	var titulo := HBoxContainer.new()
	columna.add_child(titulo)
	var nombre := _etiqueta(MADERA)
	nombre.text = "Radio comunitaria Los Chorros"
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.add_child(nombre)
	var en_vivo := _etiqueta(ROJO)
	en_vivo.text = "Al aire"
	titulo.add_child(en_vivo)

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
