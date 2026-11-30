extends PanelContainer
## El mapa completo del juego: las zonas en una rejilla de 3x3, como el mapa de
## docs/historia.md, unidas por sus rutas, y al lado la lista de cómo se llega.
## Se abre al leer un letrero (EventBus.mapa_pedido) y marca "Usted está aquí".
## Los datos están en data/mapa_mundo.json.
## Mientras está abierto el juego queda en pausa. Se cierra con Esc, E o I.

const DATOS := "res://data/mapa_mundo.json"
const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const TINTA := Color(0.24, 0.15, 0.08)
const VERDE := Color(0.22, 0.42, 0.18)
const ROJO := Color(0.72, 0.2, 0.16)
const CAMINO := Color(0.62, 0.45, 0.28)
## Tamaño de cada celda de la rejilla y de la caja de cada zona.
const CELDA := Vector2(124, 82)
const CAJA := Vector2(104, 56)

var zonas: Array = []
var rutas: Array = []

var _lienzo: Lienzo
var _lista: VBoxContainer


## Dibuja los caminos debajo de las cajas de las zonas, con su número en la mitad.
class Lienzo:
	extends Control

	## [centro_a, centro_b, número, cerrada]
	var lineas: Array = []

	func _draw() -> void:
		var fuente := get_theme_default_font()
		for linea in lineas:
			var a: Vector2 = linea[0]
			var b: Vector2 = linea[1]
			if linea[3]:
				draw_dashed_line(a, b, Color(CAMINO, 0.6), 2.0, 4.0)
			else:
				draw_line(a, b, CAMINO.darkened(0.3), 5.0)
				draw_line(a, b, CAMINO, 3.0)
		for linea in lineas:
			var medio: Vector2 = (linea[0] + linea[1]) / 2
			draw_circle(medio, 7.0, CREMA)
			draw_circle(medio, 7.0, MADERA, false, 1.0)
			var texto := str(linea[2])
			var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string(fuente, medio + Vector2(-ancho / 2, 4), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TINTA)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATOS))
	zonas = datos["zonas"]
	rutas = datos["rutas"]
	_armar()
	EventBus.mapa_pedido.connect(abrir)


func abrir(desde: String) -> void:
	_dibujar(desde)
	show()
	get_tree().paused = true
	_centrar.call_deferred()


func cerrar() -> void:
	hide()
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for accion in ["pausa", "interactuar", "inventario"]:
		if event.is_action_pressed(accion):
			get_viewport().set_input_as_handled()
			cerrar()
			return


func zona(id: String) -> Dictionary:
	for z in zonas:
		if z["id"] == id:
			return z
	return {}


## Id de la zona cuyo mapa es [param ruta], o "" si no es ninguna.
func zona_de_mapa(ruta: String) -> String:
	for z in zonas:
		if z["mapa"] == ruta and ruta != "":
			return z["id"]
	return ""


func _centro(z: Dictionary) -> Vector2:
	return Vector2(z["celda"][0] + 0.5, z["celda"][1] + 0.5) * CELDA


func _dibujar(desde: String) -> void:
	for hijo in _lienzo.get_children() + _lista.get_children():
		hijo.queue_free()
	var aqui := zona_de_mapa(desde)

	_lienzo.lineas.clear()
	for i in rutas.size():
		var r: Dictionary = rutas[i]
		_lienzo.lineas.append([_centro(zona(r["de"])), _centro(zona(r["a"])), i + 1, r.get("cerrada", false)])
		var fila := _texto("%d. %s - %s: %s" % [i + 1, zona(r["de"])["corto"], zona(r["a"])["corto"], r["como"]], TINTA)
		fila.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fila.custom_minimum_size.x = 170
		if r.get("cerrada", false):
			fila.modulate.a = 0.55
		_lista.add_child(fila)
	_lienzo.queue_redraw()

	for z in zonas:
		_lienzo.add_child(_caja(z, z["id"] == aqui))


func _caja(z: Dictionary, es_aqui: bool) -> Control:
	var caja := PanelContainer.new()
	caja.position = _centro(z) - CAJA / 2
	caja.custom_minimum_size = CAJA
	caja.size = CAJA
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.85, 0.9, 0.72) if es_aqui else CREMA.darkened(0.04)
	estilo.border_color = VERDE if es_aqui else MADERA
	estilo.set_border_width_all(2 if es_aqui else 1)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(3)
	caja.add_theme_stylebox_override("panel", estilo)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 0)
	var nombre := _texto(z["nombre"], MADERA)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.custom_minimum_size.x = CAJA.x - 8
	textos.add_child(nombre)
	var lugares := _texto(z["lugares"], TINTA)
	lugares.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lugares.custom_minimum_size.x = CAJA.x - 8
	lugares.add_theme_font_size_override("font_size", 8)
	textos.add_child(lugares)
	if es_aqui:
		textos.add_child(_texto("Usted está aquí", ROJO))
	caja.add_child(textos)
	if z.get("cerrada", false):
		# La caja queda opaca para tapar la línea punteada; solo se apaga el texto.
		textos.modulate.a = 0.5
		estilo.border_color = Color(MADERA, 0.4)
	return caja


func _centrar() -> void:
	reset_size()
	position = ((get_viewport_rect().size - size) / 2).floor()


func _armar() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = MADERA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(8)
	add_theme_stylebox_override("panel", estilo)

	var todo := VBoxContainer.new()
	todo.add_theme_constant_override("separation", 6)
	add_child(todo)
	todo.add_child(_texto("Mapa de la vereda Los Chorros y sus alrededores", MADERA))

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 10)
	_lienzo = Lienzo.new()
	_lienzo.custom_minimum_size = CELDA * 3
	cuerpo.add_child(_lienzo)
	var derecha := VBoxContainer.new()
	derecha.add_theme_constant_override("separation", 3)
	derecha.add_child(_texto("Cómo se llega", MADERA))
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 3)
	derecha.add_child(_lista)
	cuerpo.add_child(derecha)
	todo.add_child(cuerpo)

	var ayuda := _texto("Línea punteada: todavía no se puede ir  ·  Esc o E: cerrar", TINTA)
	ayuda.modulate.a = 0.7
	todo.add_child(ayuda)


func _texto(texto: String, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_size_override("font_size", 10)
	return etiqueta
