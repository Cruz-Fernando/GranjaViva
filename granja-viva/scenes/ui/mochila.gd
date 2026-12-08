extends PanelContainer
## La mochila (I o Tab, o el botón de la bolsa en la barra): los 36 espacios de
## Diana y lo que puede fabricar. Mientras está abierta el juego queda en pausa.
## Se cierra con I, Tab o Esc.
##
## Arriba, aparte, la barra: los 5 primeros espacios (Inventario.ESPACIOS_BARRA),
## con su número de tecla; la ranura que Diana tiene en la mano va con la tela de
## ruana. Debajo, el resto de la mochila. Al pasar el ratón por un espacio se ve
## abajo su nombre y para qué sirve (DescripcionItem).
##
## Para mover: arrastrar un objeto a otro espacio, o clic para agarrarlo y otro
## clic donde va (si ahí hay algo, se intercambian; si es lo mismo, se juntan).
## Clic derecho saca el objeto para llevarlo en la mano, por ejemplo para regalarlo.
##
## Junto al cajón de envío se abre en modo cajón: clic en un espacio manda esa
## pila al cajón y a la derecha, en vez de las recetas, se ve lo que hay adentro.

enum Modo { MOCHILA, CAJON }

const TAMANO_ESPACIO := Vector2(24, 24)
const SEPARACION := 2
## Columnas del resto de la mochila (los 31 espacios que no son la barra).
const COLUMNAS := 8
const ANCHO_DERECHA := 190.0
const AYUDA_MOCHILA := "Arrastrar o clic: mover · Clic derecho: llevar en la mano · I o Esc: cerrar"
const AYUDA_CAJON := "Clic: dejar en el cajón · Clic en el cajón: sacar · E o Esc: cerrar"
const SIN_DETALLE := "Pase el ratón por un objeto para ver qué es."

var _espacios: Array[PanelContainer] = []
var _recetas: VBoxContainer
var _seccion_recetas: VBoxContainer
var _seccion_cajon: VBoxContainer
var _lista_cajon: HFlowContainer
var _total_cajon: Label
var _ayuda: Label
## Respuesta corta a lo último que se hizo, como "Eso no se vende."
var _nota: Label
var _detalle_nombre: Label
var _detalle_texto: Label
var _modo := Modo.MOCHILA
## Espacio agarrado con el primer clic, o -1.
var _agarrado := -1
## Espacio bajo el ratón, o -1.
var _encima := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_armar()
	Partida.inventario.cambio.connect(_al_cambiar_inventario.unbind(2))
	Partida.inventario.espacio_cambiado.connect(_al_cambiar_inventario.unbind(1))
	Partida.cajon.cambio.connect(_al_cambiar_inventario)
	EventBus.cajon_envio_abierto.connect(abrir_cajon)


func _unhandled_input(event: InputEvent) -> void:
	var cerrar_cajon := visible and _modo == Modo.CAJON and not event is InputEventMouseButton and event.is_action_pressed("interactuar")
	if event.is_action_pressed("inventario") or (visible and event.is_action_pressed("pausa")) or cerrar_cajon:
		# Con otra ventana abierta (diálogo, radio) el juego ya está en pausa: no se
		# abre encima, porque al cerrarla soltaría la pausa con la otra abierta.
		if not visible and get_tree().paused:
			return
		get_viewport().set_input_as_handled()
		alternar()


func alternar() -> void:
	visible = not visible
	Sonido.tocar(&"mochila_abrir" if visible else &"mochila_cerrar")
	get_tree().paused = visible
	_agarrado = -1
	_encima = -1
	_avisar("")
	if visible:
		_actualizar()
		_centrar.call_deferred()
	else:
		_modo = Modo.MOCHILA


## Abre la mochila para dejar cosas en el cajón de envío.
func abrir_cajon() -> void:
	if visible:
		return
	_modo = Modo.CAJON
	alternar()


## Se centra cuando ya se armó el contenido y se sabe cuánto mide.
func _centrar() -> void:
	reset_size()
	position = ((get_viewport_rect().size - size) / 2).floor()
	EstiloHud.aparecer(self)


func _al_cambiar_inventario() -> void:
	if visible:
		_actualizar()


func _actualizar() -> void:
	_actualizar_espacios()
	_actualizar_detalle()
	var en_cajon := _modo == Modo.CAJON
	_seccion_recetas.visible = not en_cajon
	_seccion_cajon.visible = en_cajon
	_ayuda.text = AYUDA_CAJON if en_cajon else AYUDA_MOCHILA
	if en_cajon:
		_actualizar_cajon()
		return
	for hijo in _recetas.get_children():
		_recetas.remove_child(hijo)
		hijo.queue_free()
	for receta in Partida.recetas:
		# Las recetas que se aprenden (la cuajada, el nidal) salen con su bandera.
		if not receta.disponible(Gente.relaciones.banderas):
			continue
		var boton := Button.new()
		var ingredientes: PackedStringArray = []
		for id in receta.ingredientes:
			ingredientes.append("%d %s" % [receta.ingredientes[id], Partida.item(id).nombre])
		boton.text = "%s ×%d  ←  %s" % [Partida.item(receta.resultado).nombre, receta.cantidad, ", ".join(ingredientes)]
		boton.tooltip_text = boton.text
		boton.icon = Partida.item(receta.resultado).icono
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.clip_text = true
		boton.custom_minimum_size.x = ANCHO_DERECHA
		boton.disabled = not Partida.puede_fabricar(receta)
		EstiloHud.boton(boton)
		boton.pressed.connect(_fabricar.bind(receta))
		_recetas.add_child(boton)
	if _recetas.get_child_count() == 0:
		_recetas.add_child(EstiloHud.etiqueta("Todavía no sabe fabricar nada."))


func _actualizar_cajon() -> void:
	for hijo in _lista_cajon.get_children():
		_lista_cajon.remove_child(hijo)
		hijo.queue_free()
	var contenido := Partida.cajon.contenido()
	for id in contenido:
		var item := Partida.item(id)
		var boton := Button.new()
		boton.text = "×%d" % contenido[id]
		boton.icon = item.icono if item else null
		boton.tooltip_text = "%s: %s c/u (clic: sacar)" % [item.nombre if item else String(id), Partida.formatear_dinero(Partida.precio_cajon(id))]
		EstiloHud.boton(boton)
		boton.pressed.connect(_sacar_del_cajon.bind(id))
		_lista_cajon.add_child(boton)
	if contenido.is_empty():
		_total_cajon.text = "Vacío. Lo que deje aquí se vende esta noche.\n%s." % Partida.texto_pago_cajon()
	else:
		_total_cajon.text = "Esta noche se venderá por %s.\n%s." % [Partida.formatear_dinero(Partida.cajon.total(Partida.precio_cajon)), Partida.texto_pago_cajon()]


func _sacar_del_cajon(id: StringName) -> void:
	if not Partida.sacar_del_cajon(id):
		_avisar("No cabe en la mochila.")


func _avisar(texto: String) -> void:
	_nota.text = texto
	_nota.visible = texto != ""


func _actualizar_espacios() -> void:
	for i in Inventario.ESPACIOS:
		var caja := _espacios[i]
		var item := Partida.item(Partida.inventario.id_en(i))
		var icono: TextureRect = caja.get_node("Icono")
		var cantidad: Label = caja.get_node("Cantidad")
		icono.texture = Partida.icono_de(item)
		cantidad.text = str(Partida.inventario.cantidad_en(i)) if item and item.tipo != ItemData.Tipo.HERRAMIENTA else ""
		caja.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if item or _agarrado >= 0 else Control.CURSOR_ARROW
		var en_la_mano := i < Inventario.ESPACIOS_BARRA and i == Partida.ranura and Partida.sostenido == &""
		caja.add_theme_stylebox_override("panel", EstiloHud.ranura(en_la_mano or i == _agarrado))
		caja.modulate = Color(1, 1, 1, 0.55) if i == _agarrado else Color.WHITE


## Abajo: el nombre y la descripción de lo que está bajo el ratón (o lo agarrado).
func _actualizar_detalle() -> void:
	var indice := _encima if _encima >= 0 else _agarrado
	var item := Partida.item(Partida.inventario.id_en(indice)) if indice >= 0 else null
	if item == null:
		_detalle_nombre.text = ""
		_detalle_texto.text = SIN_DETALLE
		return
	var donde := "barra, tecla %d" % (indice + 1) if indice < Inventario.ESPACIOS_BARRA else "mochila"
	_detalle_nombre.text = "%s  (%s)" % [item.nombre, donde]
	var texto := DescripcionItem.de(item, func(id: StringName) -> String: return Partida.item(id).nombre if Partida.item(id) else String(id))
	if Partida.se_vende(item.id):
		texto += " Vale %s." % Partida.formatear_dinero(Partida.precio_de(item.id))
	_detalle_texto.text = texto


func _al_tocar_espacio(evento: InputEvent, indice: int) -> void:
	if not (evento is InputEventMouseButton and evento.pressed):
		return
	if _modo == Modo.CAJON:
		if evento.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not Partida.inventario.esta_vacio(indice):
			var id := Partida.inventario.id_en(indice)
			_avisar("" if Partida.enviar_espacio(indice) else "%s no se vende." % Partida.item(id).nombre)
		return
	match evento.button_index:
		MOUSE_BUTTON_LEFT:
			if _agarrado >= 0:
				Partida.inventario.mover(_agarrado, indice)
				_agarrado = -1
			elif not Partida.inventario.esta_vacio(indice):
				_agarrado = indice
			_actualizar_espacios()
			_actualizar_detalle()
		MOUSE_BUTTON_RIGHT:
			if not Partida.inventario.esta_vacio(indice):
				Partida.sostener(Partida.inventario.id_en(indice))
				alternar()


func _al_entrar(indice: int) -> void:
	_encima = indice
	_actualizar_detalle()


func _al_salir(indice: int) -> void:
	if _encima == indice:
		_encima = -1
		_actualizar_detalle()


# --- Arrastrar y soltar -------------------------------------------------------

func _arrastrar(_en: Vector2, indice: int) -> Variant:
	if _modo == Modo.CAJON or Partida.inventario.esta_vacio(indice):
		return null
	_agarrado = indice
	var muestra := TextureRect.new()
	muestra.texture = Partida.icono_de(Partida.item(Partida.inventario.id_en(indice)))
	muestra.position = -TAMANO_ESPACIO / 4
	var capa := Control.new()
	capa.add_child(muestra)
	if get_viewport().gui_is_dragging():
		_espacios[indice].set_drag_preview(capa)
	else:
		capa.free()
	_actualizar_espacios()
	return {"espacio_mochila": indice}


func _puede_soltar(_en: Vector2, datos: Variant, _indice: int) -> bool:
	return datos is Dictionary and datos.has("espacio_mochila")


func _soltar(_en: Vector2, datos: Variant, indice: int) -> void:
	Partida.inventario.mover(int(datos["espacio_mochila"]), indice)
	_agarrado = -1
	_actualizar_espacios()
	_actualizar_detalle()


func _notification(que: int) -> void:
	# Un arrastre que se suelta fuera de la mochila no mueve nada.
	if que == NOTIFICATION_DRAG_END and _agarrado >= 0 and not get_viewport().gui_is_drag_successful():
		_agarrado = -1
		if visible:
			_actualizar_espacios()


func _fabricar(receta: RecetaData) -> void:
	if not Partida.inventario.cabe(receta.resultado, receta.cantidad):
		EventBus.mensaje.emit("La mochila está llena.")
		_avisar("La mochila está llena.")
		return
	if Partida.fabricar(receta):
		if receta.sonido != &"":
			Sonido.tocar(receta.sonido)
		EventBus.mensaje.emit("+%d %s" % [receta.cantidad, Partida.item(receta.resultado).nombre])
	_actualizar()


# --- Armado -------------------------------------------------------------------

func _crear_espacio(indice: int) -> PanelContainer:
	var caja := PanelContainer.new()
	caja.name = "Espacio%d" % indice
	caja.custom_minimum_size = TAMANO_ESPACIO
	caja.gui_input.connect(_al_tocar_espacio.bind(indice))
	caja.mouse_entered.connect(_al_entrar.bind(indice))
	caja.mouse_exited.connect(_al_salir.bind(indice))
	caja.set_drag_forwarding(_arrastrar.bind(indice), _puede_soltar.bind(indice), _soltar.bind(indice))
	var icono := TextureRect.new()
	icono.name = "Icono"
	icono.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(icono)
	var cantidad := EstiloHud.etiqueta_clara("")
	cantidad.name = "Cantidad"
	cantidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cantidad.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	cantidad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(cantidad)
	if indice < Inventario.ESPACIOS_BARRA:
		var tecla := EstiloHud.etiqueta_clara(str(indice + 1), EstiloHud.AMARILLO)
		tecla.name = "Tecla"
		tecla.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caja.add_child(tecla)
	return caja


func _armar() -> void:
	add_theme_stylebox_override("panel", EstiloHud.marco(10))
	var filas := VBoxContainer.new()
	filas.add_theme_constant_override("separation", 4)
	add_child(filas)
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 10)
	filas.add_child(columnas)

	# Izquierda: la barra aparte y el resto de la mochila.
	var izquierda := VBoxContainer.new()
	izquierda.add_theme_constant_override("separation", 2)
	columnas.add_child(izquierda)
	izquierda.add_child(EstiloHud.etiqueta("Barra de abajo (teclas 1 a 5)", EstiloHud.MADERA))
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", SEPARACION)
	izquierda.add_child(barra)
	var rejilla := GridContainer.new()
	rejilla.columns = COLUMNAS
	rejilla.add_theme_constant_override("h_separation", SEPARACION)
	rejilla.add_theme_constant_override("v_separation", SEPARACION)
	for i in Inventario.ESPACIOS:
		var caja := _crear_espacio(i)
		_espacios.append(caja)
		if i < Inventario.ESPACIOS_BARRA:
			barra.add_child(caja)
		else:
			rejilla.add_child(caja)
	izquierda.add_child(EstiloHud.etiqueta("Mochila", EstiloHud.MADERA))
	izquierda.add_child(rejilla)

	# Lo que está bajo el ratón.
	var detalle := PanelContainer.new()
	detalle.add_theme_stylebox_override("panel", EstiloHud.caja(EstiloHud.CREMA.darkened(0.06), EstiloHud.MADERA.lightened(0.3), 1, 3))
	detalle.custom_minimum_size = Vector2(COLUMNAS * (TAMANO_ESPACIO.x + SEPARACION), 44)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 0)
	_detalle_nombre = EstiloHud.etiqueta("", EstiloHud.MADERA)
	textos.add_child(_detalle_nombre)
	_detalle_texto = EstiloHud.etiqueta(SIN_DETALLE)
	_detalle_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detalle_texto.custom_minimum_size.x = COLUMNAS * (TAMANO_ESPACIO.x + SEPARACION) - 8
	textos.add_child(_detalle_texto)
	detalle.add_child(textos)
	izquierda.add_child(detalle)

	# Derecha: fabricar o el cajón de envío.
	var derecha := VBoxContainer.new()
	derecha.custom_minimum_size.x = ANCHO_DERECHA
	columnas.add_child(derecha)
	_seccion_recetas = VBoxContainer.new()
	_seccion_recetas.add_child(EstiloHud.etiqueta("Fabricar", EstiloHud.MADERA))
	_recetas = VBoxContainer.new()
	_recetas.add_theme_constant_override("separation", 2)
	_seccion_recetas.add_child(_recetas)
	derecha.add_child(_seccion_recetas)

	_seccion_cajon = VBoxContainer.new()
	_seccion_cajon.add_child(EstiloHud.etiqueta("Cajón de envío", EstiloHud.MADERA))
	_lista_cajon = HFlowContainer.new()
	_lista_cajon.custom_minimum_size = Vector2(ANCHO_DERECHA, 22)
	_seccion_cajon.add_child(_lista_cajon)
	_total_cajon = EstiloHud.etiqueta("")
	_total_cajon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_total_cajon.custom_minimum_size.x = ANCHO_DERECHA
	_seccion_cajon.add_child(_total_cajon)
	derecha.add_child(_seccion_cajon)

	_nota = EstiloHud.etiqueta("", EstiloHud.ROJO)
	filas.add_child(_nota)
	_ayuda = EstiloHud.etiqueta("")
	_ayuda.modulate.a = 0.7
	filas.add_child(_ayuda)
