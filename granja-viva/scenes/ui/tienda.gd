extends PanelContainer
## La ventana de una tienda: Diana compra semillas y vende lo que cosecha y recoge.
## Se abre al pedírselo al tendero en la charla (EventBus.tienda_pedida).
##
## Los precios cambian con el cariño del tendero (ver TiendaSim). Arriba se ve
## lo que dice él según cómo la quiera y el trato que le da.
## Mientras está abierta el juego queda en pausa. Se cierra con Esc o con "Salir".

const MADERA := Color(0.42, 0.27, 0.15)
const CREMA := Color(0.937, 0.886, 0.765)
const TINTA := Color(0.24, 0.15, 0.08)
const VERDE := Color(0.22, 0.42, 0.18)
const ANCHO_COLUMNA := 230.0
## Cuántas unidades compra el botón grande.
const DE_A_VARIAS := 5

var _tendero: StringName

var _retrato: TextureRect
var _nombre: Label
var _dice: Label
var _trato: Label
var _comprar: VBoxContainer
var _vender: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_armar()
	EventBus.tienda_pedida.connect(abrir)
	Partida.inventario.cambio.connect(func(_id: StringName, _n: int) -> void: if visible: _actualizar())
	Partida.dinero_cambiado.connect(func(_d: int) -> void: if visible: _actualizar())


func abrir(tendero: StringName) -> void:
	_tendero = tendero
	_nombre.text = Gente.TIENDAS.get(tendero, {}).get("nombre", "Tienda")
	var recorte := AtlasTexture.new()
	recorte.atlas = Gente.sprite(tendero)
	recorte.region = Rect2(0, 0, 16, 24)
	_retrato.texture = recorte if recorte.atlas else null
	_dice.text = Gente.decir(tendero, "tienda")
	show()
	Sonido.tocar(&"mochila_abrir")
	get_tree().paused = true
	_actualizar()


func cerrar() -> void:
	hide()
	Sonido.tocar(&"mochila_cerrar")
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pausa") or event.is_action_pressed("inventario")):
		get_viewport().set_input_as_handled()
		cerrar()


func _actualizar() -> void:
	var f := Gente.factor_tienda(_tendero)
	_trato.text = "Trato: %s (%s)  ·  Usted tiene %s" % [
		TiendaSim.nivel(Gente.relaciones.corazones(_tendero)).to_lower(),
		TiendaSim.texto_factor(f), Partida.formatear_dinero(Partida.dinero)]

	for hijo in _comprar.get_children() + _vender.get_children():
		hijo.queue_free()

	for item: ItemData in _ordenados(Partida.items()):
		# Lo que pide una bandera (el cuajo, la tolva) solo se vende cuando está puesta.
		if item.precio_compra <= 0 or not item.disponible(Gente.relaciones.banderas):
			continue
		var precio := TiendaSim.precio_compra(item.precio_compra, f)
		if item.tipo == ItemData.Tipo.ANIMAL:
			# Los animales van de a uno y solo si hay sitio en su instalación.
			var hay_sitio := Partida.cabe_animal(item)
			var fila_animal := _fila(item, item.nombre if hay_sitio else "%s (no hay sitio)" % item.nombre, precio)
			fila_animal.add_child(_boton("1", hay_sitio and Partida.dinero >= precio, _comprar_item.bind(item, 1, precio)))
			_comprar.add_child(fila_animal)
			continue
		var fila := _fila(item, item.nombre, precio)
		fila.add_child(_boton("1", Partida.dinero >= precio, _comprar_item.bind(item, 1, precio)))
		fila.add_child(_boton("×%d" % DE_A_VARIAS, Partida.dinero >= precio * DE_A_VARIAS, _comprar_item.bind(item, DE_A_VARIAS, precio)))
		_comprar.add_child(fila)

	for item: ItemData in _ordenados(Partida.items()):
		var hay := Partida.inventario.cantidad(item.id)
		if hay == 0 or not Gente.le_compra(_tendero, item):
			continue
		var precio := TiendaSim.precio_venta(item.precio_venta, f)
		var fila := _fila(item, "%s ×%d" % [item.nombre, hay], precio)
		fila.add_child(_boton("1", true, _vender_item.bind(item, 1, precio)))
		fila.add_child(_boton("Todo", true, _vender_item.bind(item, hay, precio)))
		_vender.add_child(fila)
	if _vender.get_child_count() == 0:
		var nada := _etiqueta("No lleva nada que %s le compre. Coseche o recoja algo y vuelva." % Gente.nombre(_tendero), TINTA)
		nada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nada.custom_minimum_size.x = ANCHO_COLUMNA
		nada.modulate.a = 0.7
		_vender.add_child(nada)
	_centrar.call_deferred()


func _comprar_item(item: ItemData, cantidad: int, precio: int) -> void:
	var es_animal := item.tipo == ItemData.Tipo.ANIMAL
	if Partida.comprar(item.id, cantidad, precio):
		if es_animal and Partida.animales.ultimo:
			# No va a la mochila: llega a su instalación (EventBus.animal_llega).
			EventBus.mensaje.emit("%s llega a la finca  (−%s)" % [Partida.animales.ultimo.nombre, Partida.formatear_dinero(cantidad * precio)])
		else:
			EventBus.mensaje.emit("+%d %s  (−%s)" % [cantidad, item.nombre, Partida.formatear_dinero(cantidad * precio)])
		if es_animal:
			_actualizar()
	elif es_animal and not Partida.cabe_animal(item, cantidad):
		EventBus.mensaje.emit("No hay sitio para más animales de esos.")
	elif not es_animal and not Partida.inventario.cabe(item.id, cantidad):
		EventBus.mensaje.emit("La mochila está llena.")


func _vender_item(item: ItemData, cantidad: int, precio: int) -> void:
	if Partida.vender(item.id, cantidad, precio):
		EventBus.mensaje.emit("+%s por %d %s" % [Partida.formatear_dinero(cantidad * precio), cantidad, item.nombre])


## Por nombre, para que la lista no salte de orden al comprar y vender.
func _ordenados(items: Array) -> Array:
	var copia := items.duplicate()
	copia.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.nombre < b.nombre)
	return copia


func _centrar() -> void:
	reset_size()
	position = ((get_viewport_rect().size - size) / 2).floor()


func _fila(item: ItemData, texto: String, precio: int) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	var icono := TextureRect.new()
	icono.texture = item.icono
	icono.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icono.custom_minimum_size = Vector2(16, 16)
	fila.add_child(icono)
	var nombre := _etiqueta(texto, TINTA)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.clip_text = true
	fila.add_child(nombre)
	var valor := _etiqueta("%d Dz" % precio, VERDE)
	valor.custom_minimum_size.x = 34
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(valor)
	return fila


func _boton(texto: String, activo: bool, al_tocar: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.disabled = not activo
	boton.focus_mode = Control.FOCUS_NONE
	boton.custom_minimum_size.x = 30
	boton.add_theme_font_size_override("font_size", 10)
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var caja := StyleBoxFlat.new()
		caja.bg_color = {"normal": CREMA.darkened(0.12), "hover": CREMA.darkened(0.2), "pressed": CREMA.darkened(0.3), "disabled": CREMA.darkened(0.05)}[estado]
		caja.border_color = MADERA if estado != "disabled" else MADERA.lightened(0.5)
		caja.set_border_width_all(1)
		caja.set_corner_radius_all(2)
		caja.set_content_margin_all(2)
		boton.add_theme_stylebox_override(estado, caja)
	for estado in ["font_color", "font_hover_color", "font_pressed_color"]:
		boton.add_theme_color_override(estado, TINTA)
	boton.add_theme_color_override("font_disabled_color", Color(TINTA, 0.35))
	boton.pressed.connect(al_tocar)
	return boton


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

	# Arriba: el tendero, lo que dice y el trato que le da a Diana.
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 8)
	var marco := PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.55, 0.72, 0.45)
	fondo.border_color = MADERA
	fondo.set_border_width_all(1)
	marco.add_theme_stylebox_override("panel", fondo)
	marco.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_retrato = TextureRect.new()
	_retrato.custom_minimum_size = Vector2(40, 40)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco.add_child(_retrato)
	cabeza.add_child(marco)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 1)
	_nombre = _etiqueta("", MADERA)
	textos.add_child(_nombre)
	_dice = _etiqueta("", TINTA)
	_dice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dice.custom_minimum_size.x = ANCHO_COLUMNA * 2 - 40
	textos.add_child(_dice)
	_trato = _etiqueta("", VERDE)
	textos.add_child(_trato)
	cabeza.add_child(textos)
	todo.add_child(cabeza)

	# Dos columnas: lo que se compra y lo que se vende.
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 12)
	todo.add_child(columnas)
	_comprar = _columna(columnas, "Comprar")
	_vender = _columna(columnas, "Vender")

	var pie := HBoxContainer.new()
	var ayuda := _etiqueta("Precios por unidad  ·  Esc: salir", TINTA)
	ayuda.modulate.a = 0.7
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(ayuda)
	pie.add_child(_boton("Salir", true, cerrar))
	todo.add_child(pie)


## Columna con título y una lista que se desplaza si es muy larga.
func _columna(padre: Control, titulo: String) -> VBoxContainer:
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = ANCHO_COLUMNA
	columna.add_child(_etiqueta(titulo, MADERA))
	var desplazar := ScrollContainer.new()
	desplazar.custom_minimum_size = Vector2(ANCHO_COLUMNA, 112)
	desplazar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 2)
	desplazar.add_child(lista)
	columna.add_child(desplazar)
	padre.add_child(columna)
	return lista


func _etiqueta(texto: String, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_size_override("font_size", 10)
	return etiqueta
