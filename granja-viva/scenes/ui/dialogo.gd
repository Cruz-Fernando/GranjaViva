extends PanelContainer
## Caja de diálogo de abajo. Muestra lo que dicen los vecinos letra por letra,
## con su retrato y su nombre.
##
## Después de cada cosa que dice un vecino en una charla normal, Diana elige
## entre 3 respuestas (Gente.respuestas_de_diana): una amable (suma cariño una vez
## al día) y otra de otro tono, las dos con sentido según lo que dijo el vecino, y
## despedirse. El vecino le contesta (Gente.responder) y sigue con otro tema hasta
## que la charla se alarga y la cierra. Las escenas traen sus propias opciones.
## E (o clic) sigue; las opciones se eligen con 1 a 4 o con el ratón.
## Mientras está abierta el juego queda en pausa.

const LETRAS_POR_SEGUNDO := 55.0
## Cada cuántas letras suena el blip mientras se escribe.
const LETRAS_POR_BLIP := 4
const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const TINTA := Color(0.24, 0.15, 0.08)
const DIANA := preload("res://assets/sprites/temporal/diana.png")
## Ancho del texto y de las opciones. Con ajuste de línea, Godot necesita un ancho fijo.
const ANCHO_TEXTO := 360.0
## Lo que dice un vecino si Diana le quiere dar un segundo regalo el mismo día.
const YA_RECIBIO := {"texto": "Ya me dio algo hoy, {diana}. Guárdelo para mañana.", "tema": "consejo", "respuestas": [
	{"texto": "Tiene razón. Mañana se lo traigo.", "tono": "amable"},
	{"texto": "Es que me emocioné con los regalos.", "tono": "chistosa", "replica": "Jaja. Guárdese la emoción también, que mañana sirve."},
]}

var _personaje: StringName
var _pasos: Array = []
var _eligiendo := false
var _tween: Tween
var _ultima_letra := -1
## Opciones que se muestran apenas termine de escribirse la frase.
var _pendientes: Array = []
## Cuántas veces Diana ha seguido la charla en esta conversación.
var _respuestas := 0
## Diana pidió comprar y vender: al cerrar el diálogo se abre la tienda.
var _abrir_tienda := false

var _retrato: TextureRect
var _nombre: Label
var _texto: Label
var _opciones: VBoxContainer
var _seguir: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar()
	hide()
	EventBus.conversacion_pedida.connect(conversar)


func conversar(id: StringName, regalo: ItemData = null) -> void:
	if visible:
		return
	_personaje = id
	_respuestas = 0
	_abrir_tienda = false
	var primera_del_dia := Gente.relaciones.hablar(id)
	_pasos.clear()
	if regalo:
		var tipo := Gente.regalar(id, regalo)
		if tipo == "":
			_pasos.append(_paso_linea(YA_RECIBIO))
		else:
			Partida.inventario.quitar(regalo.id)
			_pasos.append(_paso_linea(Gente.decir_linea(id, tipo, regalo.nombre.to_lower())))
	else:
		var escena := Gente.escena_disponible(id)
		if escena.is_empty() and primera_del_dia:
			_pasos.append(_paso_linea(Gente.decir_linea(id, "saludo")))
		elif escena.is_empty():
			# Ya se vieron hoy: "¿Otra vez por aquí?" y otro tema.
			_pasos.append({"habla": id, "texto": Gente.decir(id, "reencuentro")})
			_pasos.append(_paso_linea(Gente.decir_linea(id, "charla")))
		else:
			Gente.relaciones.relacion(id).escena_hoy = true
			_empezar_escena(escena)
	visible = true
	get_tree().paused = true
	_ubicar()
	_siguiente()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# Un número elige; si la frase todavía se está escribiendo, la completa y elige de una vez.
	if _eligiendo or not _pendientes.is_empty():
		for i in 4:
			if event.is_action_pressed("ranura_%d" % (i + 1)):
				get_viewport().set_input_as_handled()
				if not _eligiendo:
					_tween.kill()
					_texto.visible_ratio = 1.0
					_al_terminar_de_escribir()
				_elegir(i)
				return
	if _eligiendo:
		return
	if event.is_action_pressed("interactuar") or event.is_action_pressed("usar_herramienta") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _texto.visible_ratio < 1.0:
			_tween.kill()
			_texto.visible_ratio = 1.0
			_al_terminar_de_escribir()
		else:
			_siguiente()


func _empezar_escena(escena: Dictionary) -> void:
	Gente.relaciones.relacion(_personaje).escenas_vistas[escena["id"]] = true
	_pasos = escena.get("pasos", []).duplicate(true)


func _siguiente() -> void:
	if _pasos.is_empty():
		_cerrar()
		return
	var paso: Dictionary = _pasos.pop_front()
	if paso.has("texto"):
		_mostrar(StringName(paso.get("habla", _personaje)), Gente.preparar(paso["texto"]))
	if paso.has("efectos"):
		Gente.aplicar_efectos(_personaje, paso["efectos"])
	if paso.has("opciones"):
		_pendientes = paso["opciones"]
	elif paso.has("linea"):
		_pendientes = Gente.respuestas_de_diana(_personaje, paso["linea"])
	if not paso.has("texto"):
		_al_terminar_de_escribir()


func _mostrar(quien: StringName, texto: String) -> void:
	_nombre.text = Gente.nombre(quien)
	var recorte := AtlasTexture.new()
	recorte.atlas = DIANA if quien == &"diana" else Gente.sprite(quien)
	recorte.region = Rect2(0, 0, 16, 24)
	_retrato.texture = recorte if recorte.atlas else null
	_texto.text = texto
	_texto.visible_ratio = 0.0
	_ultima_letra = -1
	_seguir.hide()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_texto, "visible_ratio", 1.0, texto.length() / LETRAS_POR_SEGUNDO)
	_tween.parallel().tween_method(_sonar_letra.bind(texto), 0, texto.length(), texto.length() / LETRAS_POR_SEGUNDO)
	_tween.tween_callback(_al_terminar_de_escribir)


## Un blip cada tantas letras mientras se escribe (no en los espacios).
func _sonar_letra(letra: int, texto: String) -> void:
	if letra == _ultima_letra:
		return
	_ultima_letra = letra
	if letra % LETRAS_POR_BLIP == 0 and letra < texto.length() and texto[letra] != " ":
		Sonido.tocar(&"dialogo")


## Cuando la frase ya se ve completa: muestra las opciones que esperaban o "E: seguir".
func _al_terminar_de_escribir() -> void:
	if _pendientes.is_empty():
		_seguir.show()
	else:
		_mostrar_opciones(_pendientes)
		_pendientes = []


func _mostrar_opciones(opciones: Array) -> void:
	_eligiendo = true
	_seguir.hide()
	for hijo in _opciones.get_children():
		hijo.queue_free()
	for i in opciones.size():
		var boton := Button.new()
		boton.text = "%d. %s" % [i + 1, Gente.preparar(opciones[i]["texto"])]
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.focus_mode = Control.FOCUS_NONE
		boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		boton.custom_minimum_size = Vector2(ANCHO_TEXTO, 0)
		boton.add_theme_font_size_override("font_size", 10)
		_estilo_boton(boton)
		boton.pressed.connect(_elegir.bind(i))
		_opciones.add_child(boton)
	_opciones.set_meta("datos", opciones)
	_opciones.show()
	_ubicar.call_deferred()


func _elegir(indice: int) -> void:
	var opciones: Array = _opciones.get_meta("datos")
	if indice >= opciones.size():
		return
	var opcion: Dictionary = opciones[indice]
	_eligiendo = false
	_opciones.hide()
	if opcion.has("efectos"):
		Gente.aplicar_efectos(_personaje, opcion["efectos"])
	_mostrar(&"diana", Gente.preparar(opcion["texto"]))
	if opcion.has("sigue"):
		var siguiente := Gente.dialogos.escena(_personaje, opcion["sigue"])
		if not siguiente.is_empty():
			_empezar_escena(siguiente)
	if opcion.has("accion"):
		_responder(opcion)


## Lo que pasa después de que Diana responde en una charla normal.
func _responder(opcion: Dictionary) -> void:
	match opcion["accion"]:
		"responder":
			_respuestas += 1
			var replica := Gente.responder(_personaje, opcion)
			if opcion.has("sigue"):
				return  # sigue una escena: ella trae lo que dice el vecino
			_pasos.append({"habla": _personaje, "texto": replica})
			if _respuestas >= Gente.MAX_RESPUESTAS:
				_pasos.append({"habla": _personaje, "texto": Gente.decir(_personaje, "cierre")})
			else:
				_pasos.append(_paso_linea(Gente.decir_linea(_personaje, "charla")))
		"adios":
			Gente.responder(_personaje, opcion)
			_pasos.append({"habla": _personaje, "texto": Gente.decir(_personaje, "despedida")})
		"tienda":
			_abrir_tienda = true


## Un paso del vecino que espera las respuestas de Diana a esa línea.
func _paso_linea(linea: Dictionary) -> Dictionary:
	return {"habla": _personaje, "texto": linea["texto"], "linea": linea}


func _cerrar() -> void:
	hide()
	_eligiendo = false
	_pendientes = []
	get_tree().paused = false
	if _abrir_tienda:
		_abrir_tienda = false
		EventBus.tienda_pedida.emit(_personaje)


func _ubicar() -> void:
	reset_size()
	var pantalla := get_viewport_rect().size
	size.x = 440
	position = Vector2((pantalla.x - size.x) / 2, pantalla.y - size.y - 40)


func _armar() -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CREMA
	estilo.border_color = MADERA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(6)
	add_theme_stylebox_override("panel", estilo)
	custom_minimum_size = Vector2(440, 64)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	add_child(fila)

	var marco := PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.55, 0.72, 0.45)
	fondo.border_color = MADERA
	fondo.set_border_width_all(1)
	marco.add_theme_stylebox_override("panel", fondo)
	marco.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_retrato = TextureRect.new()
	_retrato.custom_minimum_size = Vector2(48, 48)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco.add_child(_retrato)
	fila.add_child(marco)

	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.custom_minimum_size = Vector2(ANCHO_TEXTO, 0)
	columna.add_theme_constant_override("separation", 2)
	fila.add_child(columna)
	_nombre = _etiqueta(MADERA)
	columna.add_child(_nombre)
	_texto = _etiqueta(TINTA)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(ANCHO_TEXTO, 26)
	columna.add_child(_texto)
	_opciones = VBoxContainer.new()
	_opciones.add_theme_constant_override("separation", 2)
	_opciones.hide()
	columna.add_child(_opciones)
	_seguir = _etiqueta(MADERA)
	_seguir.text = "E: seguir"
	_seguir.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	columna.add_child(_seguir)


func _etiqueta(color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_size_override("font_size", 10)
	return etiqueta


func _estilo_boton(boton: Button) -> void:
	for estado in ["normal", "hover", "pressed"]:
		var caja := StyleBoxFlat.new()
		caja.bg_color = {"normal": CREMA.darkened(0.1), "hover": CREMA.darkened(0.2), "pressed": CREMA.darkened(0.3)}[estado]
		caja.border_color = MADERA
		caja.set_border_width_all(1)
		caja.set_corner_radius_all(2)
		caja.set_content_margin_all(3)
		boton.add_theme_stylebox_override(estado, caja)
		boton.add_theme_color_override("font_color", TINTA)
		boton.add_theme_color_override("font_hover_color", TINTA)
