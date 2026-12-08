extends PanelContainer
## La ventana de una tienda: Diana compra semillas, animales y herramientas, y vende
## lo que cosecha y recoge. Se abre al pedírselo al tendero en la charla
## (EventBus.tienda_pedida). Mientras está abierta el juego queda en pausa.
##
## Arriba, el tendero, lo que dice y el trato que le da según el cariño (cuánto le
## cobra y cuánto le paga, ver TiendaSim). Dos pestañas, Comprar y Vender: a la
## izquierda la lista (ícono, nombre, cuánto tiene Diana y precio) y a la derecha
## el detalle de lo elegido (descripción, precio, cantidad, total y la plata que
## queda) con el botón grande. Si no se puede, el botón se apaga y dice por qué.
##
## Ratón: clic en la lista, −/+ (se pueden dejar pulsados), "Todo" y el botón.
## Teclado: ↑/↓ (o W/S) eligen, ←/→ (o A/D) cambian la cantidad, T pone todo,
## Q/E cambian de pestaña, Enter compra o vende, Esc (o I) sale.

enum Pestana { COMPRAR, VENDER }

## Lo más que se compra de una vez (una pila de la mochila).
const TOPE_COMPRA := Inventario.PILA_MAXIMA
## Lo más que se miran animales de una vez (para saber cuántos caben).
const TOPE_ANIMALES := 10
const ANCHO_LISTA := 200.0
const ALTO_LISTA := 150.0
const ANCHO_DETALLE := 170.0
const ALTO_FILA := 18.0
## Mantener pulsado −/+: lo que tarda en empezar a repetir y cada cuánto repite.
const ESPERA_REPETIR := 0.35
const PASO_REPETIR := 0.06

var pestana := Pestana.COMPRAR
## Cuántos se van a comprar o vender de lo elegido.
var cantidad := 1

var _tendero: StringName
## Lo que se ve en la lista de la pestaña de ahora, en orden.
var _items: Array[ItemData] = []
var _elegido := 0
var _paso_repetir := 0

var _retrato: TextureRect
var _nombre: Label
var _dice: Label
var _trato: Label
var _dinero: Label
var _pestanas: Array[Button] = []
var _desplazar: ScrollContainer
var _lista: VBoxContainer
var _vacia: Label
var _icono: TextureRect
var _titulo: Label
var _descripcion: Label
var _precio: Label
var _cantidad: Label
var _menos: Button
var _mas: Button
var _todo: Button
var _total: Label
var _queda: Label
var _motivo: Label
var _accion: Button
var _nota: Label
var _repetir: Timer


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
	_nota.text = ""
	pestana = Pestana.COMPRAR
	_elegido = 0
	cantidad = 1
	show()
	Sonido.tocar(&"mochila_abrir")
	get_tree().paused = true
	_actualizar()
	_centrar.call_deferred()


func cerrar() -> void:
	_repetir.stop()
	hide()
	Sonido.tocar(&"mochila_cerrar")
	get_tree().paused = false


# --- Lo que se puede pedir desde afuera (teclado, ratón y pruebas) ---------

func cambiar_pestana(cual: Pestana) -> void:
	if cual == pestana:
		return
	pestana = cual
	_elegido = 0
	cantidad = 1
	_nota.text = ""
	EstiloHud.clic()
	_actualizar()


## Elige la fila [param indice] de la lista.
func elegir(indice: int) -> void:
	if _items.is_empty():
		return
	var nuevo := clampi(indice, 0, _items.size() - 1)
	if nuevo != _elegido:
		_elegido = nuevo
		cantidad = 1
	_marcar_elegida()
	_actualizar_detalle()
	if _lista.get_child_count() > _elegido:
		_desplazar.ensure_control_visible(_lista.get_child(_elegido))


## Elige un objeto por su id. Devuelve false si no está en la lista de esta pestaña.
func elegir_item(id: StringName) -> bool:
	for i in _items.size():
		if _items[i].id == id:
			elegir(i)
			return true
	return false


## Los ids de la lista de la pestaña de ahora, en orden.
func ids_en_lista() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item in _items:
		ids.append(item.id)
	return ids


func item_elegido() -> ItemData:
	return _items[_elegido] if _elegido < _items.size() else null


func poner_cantidad(n: int) -> void:
	cantidad = clampi(n, 1, maxi(1, maximo()))
	_actualizar_detalle()


func cambiar_cantidad(paso: int) -> void:
	poner_cantidad(cantidad + paso)


## Pone la cantidad en todo lo que se puede: lo que alcanza la plata (y cabe) o
## todo lo que Diana tiene para vender.
func todo() -> void:
	poner_cantidad(maximo())


## Cuántos se pueden comprar o vender de lo elegido (0: ninguno).
func maximo() -> int:
	var item := item_elegido()
	if item == null:
		return 0
	if pestana == Pestana.VENDER:
		return Partida.inventario.cantidad(item.id)
	var alcanzan := TiendaSim.cuantos_alcanzan(precio_unidad(item), Partida.dinero)
	if item.tipo == ItemData.Tipo.ANIMAL:
		var caben := 0
		while caben < TOPE_ANIMALES and Partida.cabe_animal(item, caben + 1):
			caben += 1
		return mini(alcanzan, caben)
	# Lo que no cabe en la mochila cae al suelo junto a Diana (Partida.comprar); sin
	# suelo donde dejarlo (fuera de un mapa) solo vale lo que cabe.
	var tope := TOPE_COMPRA
	if not Partida.cabe_o_cae(item.id, TOPE_COMPRA):
		tope = mini(TOPE_COMPRA, Partida.inventario.cuantos_caben(item.id))
	return mini(alcanzan, tope)


## Lo que vale una unidad de [param item] en la pestaña de ahora.
func precio_unidad(item: ItemData) -> int:
	var f := Gente.factor_tienda(_tendero)
	if pestana == Pestana.VENDER:
		return TiendaSim.precio_venta(item.precio_venta, f)
	return TiendaSim.precio_compra(item.precio_compra, f)


## Si el botón grande se puede oprimir ahora.
func puede_aceptar() -> bool:
	return item_elegido() != null and cantidad >= 1 and cantidad <= maximo()


## Por qué no se puede comprar o vender (vacío si se puede).
func motivo() -> String:
	var item := item_elegido()
	if item == null:
		return ""
	if pestana == Pestana.VENDER:
		return "" if maximo() > 0 else "Ya no le queda."
	var precio := precio_unidad(item)
	if item.tipo == ItemData.Tipo.ANIMAL and not Partida.cabe_animal(item, cantidad):
		return "No hay sitio en el %s." % ("gallinero" if item.raza and item.raza.especie == &"gallina" else "corral")
	if Partida.dinero < precio * cantidad:
		return "No le alcanza: le faltan %s." % Partida.formatear_dinero(precio * cantidad - Partida.dinero)
	if item.tipo != ItemData.Tipo.ANIMAL and not Partida.cabe_o_cae(item.id, cantidad):
		return "No cabe en la mochila."
	return ""


## Lo que avisa sin impedir: que parte de la compra caerá al suelo.
func advertencia() -> String:
	var item := item_elegido()
	if item == null or pestana == Pestana.VENDER or item.tipo == ItemData.Tipo.ANIMAL:
		return ""
	var caben := Partida.inventario.cuantos_caben(item.id)
	if cantidad <= caben or not Partida.cabe_o_cae(item.id, cantidad):
		return ""
	if caben == 0:
		return "La mochila está llena: quedará en el suelo junto a usted."
	return "En la mochila caben %d; los otros %d quedan en el suelo." % [caben, cantidad - caben]


## Compra o vende lo elegido. Devuelve true si se hizo.
func aceptar() -> bool:
	var item := item_elegido()
	if item == null or not puede_aceptar():
		_actualizar_detalle()
		return false
	var precio := precio_unidad(item)
	var total := precio * cantidad
	var hecho := false
	if pestana == Pestana.COMPRAR:
		var es_animal := item.tipo == ItemData.Tipo.ANIMAL
		hecho = Partida.comprar(item.id, cantidad, precio)
		if hecho:
			if es_animal and Partida.animales.ultimo:
				_nota.text = "%s llega a la finca (−%s)." % [Partida.animales.ultimo.nombre if cantidad == 1 else "%d %s" % [cantidad, item.nombre.to_lower()], Partida.formatear_dinero(total)]
			else:
				_nota.text = "Compró %d %s por %s." % [cantidad, item.nombre, Partida.formatear_dinero(total)]
	else:
		hecho = Partida.vender(item.id, cantidad, precio)
		if hecho:
			_nota.text = "Vendió %d %s por %s." % [cantidad, item.nombre, Partida.formatear_dinero(total)]
	if hecho:
		EventBus.mensaje.emit(_nota.text)
		cantidad = 1
	_actualizar()
	return hecho


# --- Teclado ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pausa") or event.is_action_pressed("inventario"):
		cerrar()
	elif _tecla(event, KEY_Q):
		cambiar_pestana(Pestana.COMPRAR)
	elif _tecla(event, KEY_E):
		cambiar_pestana(Pestana.VENDER)
	elif _tecla(event, KEY_T):
		todo()
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("mover_arriba", true):
		elegir(_elegido - 1)
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("mover_abajo", true):
		elegir(_elegido + 1)
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("mover_izquierda", true):
		cambiar_cantidad(-1)
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("mover_derecha", true):
		cambiar_cantidad(1)
	elif event.is_action_pressed("ui_accept"):
		aceptar()
	else:
		return
	get_viewport().set_input_as_handled()


func _tecla(event: InputEvent, tecla: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == tecla


# --- Dibujo -------------------------------------------------------------------

func _actualizar() -> void:
	var f := Gente.factor_tienda(_tendero)
	_trato.text = TiendaSim.texto_trato(Gente.nombre(_tendero), Gente.relaciones.corazones(_tendero), f)
	_dinero.text = Partida.formatear_dinero(Partida.dinero)
	for i in _pestanas.size():
		_pestanas[i].add_theme_stylebox_override("normal", EstiloHud.ranura(i == pestana))
		_pestanas[i].add_theme_stylebox_override("hover", EstiloHud.ranura(i == pestana))
	_items = _lista_de(pestana)
	_elegido = clampi(_elegido, 0, maxi(0, _items.size() - 1))
	_dibujar_lista()
	_actualizar_detalle()


## Lo que sale en la lista de cada pestaña, por nombre (para que no salte al comprar).
func _lista_de(cual: Pestana) -> Array[ItemData]:
	var lista: Array[ItemData] = []
	for item: ItemData in Partida.items():
		if cual == Pestana.COMPRAR:
			# Lo que pide una bandera (el cuajo, la tolva) solo se vende cuando está puesta.
			if item.precio_compra > 0 and item.disponible(Gente.relaciones.banderas):
				lista.append(item)
		elif Partida.inventario.cantidad(item.id) > 0 and Gente.le_compra(_tendero, item):
			lista.append(item)
	lista.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.nombre < b.nombre)
	return lista


func _dibujar_lista() -> void:
	for hijo in _lista.get_children():
		_lista.remove_child(hijo)
		hijo.queue_free()
	_vacia.visible = _items.is_empty()
	if _items.is_empty():
		_vacia.text = "No lleva nada que %s le compre. Coseche o recoja algo y vuelva." % Gente.nombre(_tendero)
	for i in _items.size():
		_lista.add_child(_fila(i, _items[i]))
	_marcar_elegida()


## Pinta el borde de ruana en la fila elegida (sin rehacer la lista: la fila que
## se tocó sigue viva mientras atiende su clic).
func _marcar_elegida() -> void:
	for i in _lista.get_child_count():
		var fila: Button = _lista.get_child(i)
		var elegida := i == _elegido
		var fondo := EstiloHud.caja(EstiloHud.CREMA.darkened(0.1) if elegida else Color(0, 0, 0, 0), EstiloHud.RUANA if elegida else Color(0, 0, 0, 0), 1, 1)
		fila.add_theme_stylebox_override("normal", fondo)
		fila.add_theme_stylebox_override("pressed", fondo)
		fila.add_theme_stylebox_override("hover", EstiloHud.caja(EstiloHud.CREMA.darkened(0.08), EstiloHud.RUANA if elegida else EstiloHud.MADERA.lightened(0.4), 1, 1))


func _fila(indice: int, item: ItemData) -> Button:
	var fila := Button.new()
	fila.name = String(item.id)
	fila.custom_minimum_size = Vector2(ANCHO_LISTA - 8, ALTO_FILA)
	fila.focus_mode = Control.FOCUS_NONE
	fila.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	fila.pressed.connect(elegir.bind(indice))
	var cosas := HBoxContainer.new()
	cosas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cosas.offset_left = 2
	cosas.offset_right = -3
	cosas.add_theme_constant_override("separation", 4)
	cosas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icono := TextureRect.new()
	icono.texture = Partida.icono_de(item)
	icono.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icono.custom_minimum_size = Vector2(16, 16)
	cosas.add_child(icono)
	var nombre := EstiloHud.etiqueta(item.nombre)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.clip_text = true
	cosas.add_child(nombre)
	var hay := Partida.inventario.cantidad(item.id)
	if hay > 0:
		var tiene := EstiloHud.etiqueta("tiene %d" % hay, EstiloHud.TINTA)
		tiene.modulate.a = 0.6
		cosas.add_child(tiene)
	var precio := precio_unidad(item)
	var alcanza := pestana == Pestana.VENDER or Partida.dinero >= precio
	var valor := EstiloHud.etiqueta("%d Dz" % precio, EstiloHud.VERDE if alcanza else EstiloHud.ROJO)
	valor.custom_minimum_size.x = 38
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cosas.add_child(valor)
	for hijo in cosas.get_children():
		hijo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(cosas)
	return fila


func _actualizar_detalle() -> void:
	var item := item_elegido()
	var hay_item := item != null
	for nodo: Control in [_icono, _titulo, _descripcion, _precio, _total, _queda, _menos, _mas, _todo, _cantidad, _accion]:
		nodo.visible = hay_item
	var vendiendo := pestana == Pestana.VENDER
	_accion.text = "Vender" if vendiendo else "Comprar"
	_todo.text = "Todo"
	if not hay_item:
		_motivo.text = ""
		return
	var maxi_ := maximo()
	cantidad = clampi(cantidad, 1, maxi(1, maxi_))
	var precio := precio_unidad(item)
	var total := precio * cantidad
	_icono.texture = Partida.icono_de(item)
	_titulo.text = item.nombre
	_descripcion.text = DescripcionItem.de(item, func(id: StringName) -> String: return Partida.item(id).nombre if Partida.item(id) else String(id))
	var hay := Partida.inventario.cantidad(item.id)
	if vendiendo:
		_precio.text = "Le paga %d Dz cada uno · tiene %d" % [precio, hay]
		_total.text = "Recibe: %s" % Partida.formatear_dinero(total)
		_queda.text = "Tendrá: %s" % Partida.formatear_dinero(Partida.dinero + total)
	else:
		_precio.text = "%d Dz cada uno" % precio + (" · tiene %d" % hay if hay > 0 else "")
		_total.text = "Total: %s" % Partida.formatear_dinero(total)
		_queda.text = "Le queda: %s" % Partida.formatear_dinero(Partida.dinero - total)
		_queda.add_theme_color_override("font_color", EstiloHud.TINTA if Partida.dinero >= total else EstiloHud.ROJO)
	_cantidad.text = str(cantidad)
	_menos.disabled = cantidad <= 1
	_mas.disabled = cantidad >= maxi_
	_todo.disabled = maxi_ <= 1 or cantidad == maxi_
	var por_que := motivo()
	_accion.disabled = not por_que.is_empty() or not puede_aceptar()
	_accion.text = "%s %d por %s" % ["Vender" if vendiendo else "Comprar", cantidad, Partida.formatear_dinero(total)]
	if por_que.is_empty():
		var aviso := advertencia()
		_motivo.text = aviso
		_motivo.add_theme_color_override("font_color", EstiloHud.MADERA)
	else:
		_motivo.text = por_que
		_motivo.add_theme_color_override("font_color", EstiloHud.ROJO)


func _centrar() -> void:
	reset_size()
	position = ((get_viewport_rect().size - size) / 2).floor()
	EstiloHud.aparecer(self)


# --- Armado -------------------------------------------------------------------

func _armar() -> void:
	_repetir = Timer.new()
	_repetir.one_shot = true
	_repetir.timeout.connect(_al_repetir)
	add_child(_repetir, false, Node.INTERNAL_MODE_BACK)
	add_theme_stylebox_override("panel", EstiloHud.marco(10))
	var todo_ := VBoxContainer.new()
	todo_.add_theme_constant_override("separation", 4)
	add_child(todo_)

	# Arriba: el tendero, lo que dice, la plata de Diana y el trato.
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 6)
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", EstiloHud.caja(Color(0.55, 0.72, 0.45), EstiloHud.MADERA, 1, 1))
	marco.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_retrato = TextureRect.new()
	_retrato.custom_minimum_size = Vector2(24, 32)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	marco.add_child(_retrato)
	cabeza.add_child(marco)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 0)
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre = EstiloHud.etiqueta("", EstiloHud.MADERA)
	textos.add_child(_nombre)
	_dice = EstiloHud.etiqueta("")
	_dice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dice.custom_minimum_size.x = ANCHO_LISTA + ANCHO_DETALLE - 110
	textos.add_child(_dice)
	cabeza.add_child(textos)
	var plata := PanelContainer.new()
	plata.add_theme_stylebox_override("panel", EstiloHud.ranura())
	plata.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var fila_plata := HBoxContainer.new()
	fila_plata.add_theme_constant_override("separation", 3)
	fila_plata.add_child(IconoPixel.new(&"durazno"))
	_dinero = EstiloHud.etiqueta("")
	fila_plata.add_child(_dinero)
	plata.add_child(fila_plata)
	cabeza.add_child(plata)
	todo_.add_child(cabeza)
	_trato = EstiloHud.etiqueta("", EstiloHud.VERDE)
	_trato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trato.custom_minimum_size.x = ANCHO_LISTA + ANCHO_DETALLE
	todo_.add_child(_trato)

	# Las pestañas.
	var fila_pestanas := HBoxContainer.new()
	fila_pestanas.add_theme_constant_override("separation", 4)
	for datos in [["Q  Comprar", Pestana.COMPRAR], ["E  Vender", Pestana.VENDER]]:
		var b := Button.new()
		b.text = datos[0]
		b.custom_minimum_size = Vector2(80, 18)
		EstiloHud.boton(b)
		b.pressed.connect(cambiar_pestana.bind(datos[1]))
		_pestanas.append(b)
		fila_pestanas.add_child(b)
	todo_.add_child(fila_pestanas)

	# La lista y el detalle.
	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 8)
	todo_.add_child(cuerpo)
	var caja_lista := PanelContainer.new()
	caja_lista.add_theme_stylebox_override("panel", EstiloHud.caja(EstiloHud.CREMA.darkened(0.04), EstiloHud.MADERA.lightened(0.3), 1, 2))
	cuerpo.add_child(caja_lista)
	_desplazar = ScrollContainer.new()
	_desplazar.custom_minimum_size = Vector2(ANCHO_LISTA, ALTO_LISTA)
	_desplazar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caja_lista.add_child(_desplazar)
	var dentro := VBoxContainer.new()
	dentro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desplazar.add_child(dentro)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 1)
	dentro.add_child(_lista)
	_vacia = EstiloHud.etiqueta("")
	_vacia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vacia.custom_minimum_size.x = ANCHO_LISTA - 8
	_vacia.modulate.a = 0.7
	dentro.add_child(_vacia)

	var detalle := VBoxContainer.new()
	detalle.custom_minimum_size.x = ANCHO_DETALLE
	detalle.add_theme_constant_override("separation", 2)
	cuerpo.add_child(detalle)
	var arriba := HBoxContainer.new()
	arriba.add_theme_constant_override("separation", 4)
	var fondo_icono := PanelContainer.new()
	fondo_icono.add_theme_stylebox_override("panel", EstiloHud.ranura())
	_icono = TextureRect.new()
	_icono.custom_minimum_size = Vector2(32, 32)
	_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fondo_icono.add_child(_icono)
	arriba.add_child(fondo_icono)
	_titulo = EstiloHud.etiqueta("", EstiloHud.MADERA)
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arriba.add_child(_titulo)
	detalle.add_child(arriba)
	_descripcion = EstiloHud.etiqueta("")
	_descripcion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_descripcion.custom_minimum_size = Vector2(ANCHO_DETALLE, 40)
	_descripcion.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_descripcion.modulate.a = 0.85
	detalle.add_child(_descripcion)
	_precio = EstiloHud.etiqueta("", EstiloHud.VERDE)
	detalle.add_child(_precio)

	var selector := HBoxContainer.new()
	selector.add_theme_constant_override("separation", 3)
	_menos = _boton_repetir("−", -1)
	selector.add_child(_menos)
	_cantidad = EstiloHud.etiqueta("1")
	_cantidad.custom_minimum_size.x = 22
	_cantidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selector.add_child(_cantidad)
	_mas = _boton_repetir("+", 1)
	selector.add_child(_mas)
	_todo = Button.new()
	_todo.text = "Todo"
	_todo.tooltip_text = "T"
	EstiloHud.boton(_todo)
	_todo.pressed.connect(todo)
	selector.add_child(_todo)
	detalle.add_child(selector)
	_total = EstiloHud.etiqueta("")
	detalle.add_child(_total)
	_queda = EstiloHud.etiqueta("")
	detalle.add_child(_queda)
	_motivo = EstiloHud.etiqueta("", EstiloHud.ROJO)
	_motivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_motivo.custom_minimum_size.x = ANCHO_DETALLE
	detalle.add_child(_motivo)
	_accion = Button.new()
	_accion.custom_minimum_size = Vector2(ANCHO_DETALLE, 22)
	EstiloHud.boton(_accion, true)
	_accion.pressed.connect(aceptar)
	detalle.add_child(_accion)

	# Abajo: lo último que pasó, la ayuda de teclas y Salir.
	_nota = EstiloHud.etiqueta("", EstiloHud.VERDE)
	todo_.add_child(_nota)
	var pie := HBoxContainer.new()
	var ayuda := EstiloHud.etiqueta("Flechas: elegir y cantidad · T: todo · Enter: aceptar · Esc: salir")
	ayuda.modulate.a = 0.7
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(ayuda)
	var salir := Button.new()
	salir.text = "Salir"
	EstiloHud.boton(salir)
	salir.pressed.connect(cerrar)
	pie.add_child(salir)
	todo_.add_child(pie)



## Un botón de −/+ que, dejándolo pulsado, sigue cambiando la cantidad.
func _boton_repetir(texto: String, paso: int) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(18, 16)
	EstiloHud.boton(b)
	b.button_down.connect(_empezar_a_repetir.bind(paso))
	b.button_up.connect(_repetir.stop)
	return b


func _empezar_a_repetir(paso: int) -> void:
	_paso_repetir = paso
	cambiar_cantidad(paso)
	_repetir.start(ESPERA_REPETIR)


func _al_repetir() -> void:
	cambiar_cantidad(_paso_repetir)
	_repetir.start(PASO_REPETIR)
