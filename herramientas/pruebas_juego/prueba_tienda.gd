extends Node
## Diana entra a la tienda de Don Aurelio, le habla, compra semillas y vende maíz.

var fallos := 0
var main: Node
var j: Jugador
var mundo: Node
var hud: Node

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _mapa() -> Node:
	return mundo.get_child(mundo.get_child_count() - 1)

func _pulsar(accion: String) -> void:
	var ev := InputEventAction.new(); ev.action = accion; ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(2)
	var suelta := InputEventAction.new(); suelta.action = accion; suelta.pressed = false
	Input.parse_input_event(suelta)
	await _esperar(1)

func _terminar(dialogo: Node) -> void:
	var vueltas := 0
	while dialogo.visible and vueltas < 40:
		await _pulsar("ranura_1" if dialogo._eligiendo else "interactuar")
		vueltas += 1

## Una tecla de verdad (Q, E, T), como las lee la tienda.
func _tecla(tecla: Key) -> void:
	var ev := InputEventKey.new(); ev.physical_keycode = tecla; ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(2)
	var suelta := InputEventKey.new(); suelta.physical_keycode = tecla; suelta.pressed = false
	Input.parse_input_event(suelta)
	await _esperar(1)

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	hud = main.get_node("HUD")
	var dialogo: PanelContainer = hud.get_node("Dialogo")
	var tienda: PanelContainer = hud.get_node("Tienda")

	# --- 6:30: Aurelio todavía no abre
	TimeManager.avanzar_minutos(30)
	_ok(not Gente.atiende_tienda(&"aurelio"), "a las 6:30 Aurelio no atiende")

	# --- 8:00: entra a la tienda
	TimeManager.avanzar_minutos(90)
	_ok(Gente.atiende_tienda(&"aurelio"), "a las 8:00 Aurelio atiende")
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/interiores/tienda_aurelio.tscn", "Entrada")
	await _esperar(6)
	var aurelio: Vecino = _mapa().get_node("Gente").vecinos().get(&"aurelio")
	_ok(aurelio != null, "Aurelio está detrás del mostrador")
	j.global_position = aurelio.global_position + Vector2(0, 40)
	j.mirando = Vector2.UP
	await _esperar(3)
	_ok(aurelio.get_node("Aviso").visible, "desde el frente del mostrador se le puede hablar")

	# --- Primera vez: la escena de bienvenida
	await _pulsar("interactuar")
	await _terminar(dialogo)
	_ok(Gente.relaciones.banderas.has("aurelio_conocido"), "la escena de la primera compra pasó")

	# --- Segunda vez: la cuarta respuesta abre la tienda
	await _pulsar("interactuar")
	var vueltas := 0
	while not dialogo._eligiendo and vueltas < 10:
		await _pulsar("interactuar")
		vueltas += 1
	_ok(dialogo._opciones.get_child_count() == 4, "en su tienda hay 4 respuestas")
	_ok(dialogo._opciones.get_child(3).text.contains("comprar y vender"), "la cuarta: " + dialogo._opciones.get_child(3).text)
	await _pulsar("ranura_4")
	vueltas = 0
	while dialogo.visible and vueltas < 5:
		await _pulsar("interactuar")
		vueltas += 1
	_ok(not dialogo.visible and tienda.visible, "se cierra el diálogo y se abre la tienda")
	_ok(get_tree().paused, "con la tienda abierta el juego está en pausa")
	_ok(tienda._nombre.text == "Tienda de Don Aurelio", "letrero: " + tienda._nombre.text)
	_ok(tienda._dice.text.length() > 4, "Aurelio dice algo: " + tienda._dice.text)
	# 1 corazón al empezar + 2 por hablar + 3 de la escena = 15 puntos: distante, +10 %
	_ok(tienda._trato.text.contains("distante") and tienda._trato.text.contains("110 %") and tienda._trato.text.contains("90 %"), "el trato se explica: " + tienda._trato.text)
	await _esperar(3)
	var vista := Rect2(Vector2.ZERO, tienda.get_viewport_rect().size)
	_ok(vista.encloses(tienda.get_global_rect()), "la ventana cabe en la pantalla: %s" % tienda.get_global_rect())
	_ok(tienda.pestana == tienda.Pestana.COMPRAR, "abre en Comprar")
	var en_venta: Array = tienda.ids_en_lista()
	_ok(&"semilla_maiz" in en_venta and &"gallina" in en_venta and &"concentrado" in en_venta, "vende semillas, gallinas y concentrado")
	_ok(not &"cuajo" in en_venta, "el cuajo no se vende antes de que Ruperta enseñe la cuajada")

	# --- Comprar 5 semillas de maíz a 33 (30 + 10 %) con el selector
	_ok(tienda.elegir_item(&"semilla_maiz"), "se elige la semilla de maíz")
	_ok(tienda._descripcion.text.contains("días"), "el detalle explica la semilla: " + tienda._descripcion.text)
	_ok(tienda._precio.text.begins_with("33 Dz"), "precio unitario: " + tienda._precio.text)
	tienda.poner_cantidad(5)
	_ok(tienda._total.text == "Total: 165 Dz" and tienda._queda.text == "Le queda: 335 Dz", "%s / %s" % [tienda._total.text, tienda._queda.text])
	_ok(tienda._accion.text == "Comprar 5 por 165 Dz" and not tienda._accion.disabled, "botón: " + tienda._accion.text)
	var semillas := Partida.inventario.cantidad(&"semilla_maiz")
	tienda._accion.pressed.emit()
	_ok(Partida.dinero == 500 - 165, "cuestan 165 Dz: queda con %d" % Partida.dinero)
	_ok(Partida.inventario.cantidad(&"semilla_maiz") == semillas + 5, "llegan 5 semillas a la mochila")
	_ok(tienda.cantidad == 1, "la cantidad vuelve a 1")

	# --- Comprar varios con el teclado: 3 de fríjol (22 c/u) con → → y Enter
	tienda.elegir_item(&"semilla_frijol")
	await _pulsar("mover_derecha")
	await _pulsar("ui_right")
	_ok(tienda.cantidad == 3, "→ sube la cantidad: %d" % tienda.cantidad)
	await _pulsar("mover_izquierda")
	await _pulsar("mover_derecha")
	var frijol := Partida.inventario.cantidad(&"semilla_frijol")
	await _pulsar("ui_accept")
	_ok(Partida.dinero == 335 - 66 and Partida.inventario.cantidad(&"semilla_frijol") == frijol + 3, "Enter compra 3 por 66 Dz: queda con %d" % Partida.dinero)

	# --- Mantener pulsado + sigue subiendo
	tienda.elegir_item(&"semilla_pasto")
	tienda._mas.button_down.emit()
	await get_tree().create_timer(0.6, true).timeout
	tienda._mas.button_up.emit()
	_ok(tienda.cantidad > 3, "dejar pulsado + sube varias: %d" % tienda.cantidad)
	tienda.poner_cantidad(1)

	# --- No alcanza: el botón se apaga y dice cuánto falta
	var plata := Partida.dinero
	Partida.gastar_dinero(plata - 25)
	await _esperar(2)
	tienda.elegir_item(&"semilla_maiz")
	_ok(not tienda.puede_aceptar() and tienda._accion.disabled, "con 25 Dz no alcanza para una de 33")
	_ok(tienda._motivo.text == "No le alcanza: le faltan 8 Dz.", "dice por qué: " + tienda._motivo.text)
	_ok(not tienda.aceptar() and Partida.dinero == 25, "aceptar no cobra nada")
	tienda.elegir_item(&"semilla_frijol")
	_ok(tienda.puede_aceptar() and tienda._motivo.text == "", "pero sí para una de fríjol (22)")
	tienda.todo()
	_ok(tienda.cantidad == 1, "Todo: lo que alcanza (1)")
	Partida.ganar_dinero(plata - 25)

	# --- La mochila llena: lo que no cabe queda en el suelo y se avisa antes
	var antes_espacios := Partida.inventario.guardar()
	for i in Inventario.ESPACIOS:
		if Partida.inventario.esta_vacio(i):
			Partida.inventario.agregar(&"piedra", Inventario.PILA_MAXIMA)
	await _esperar(2)
	tienda.elegir_item(&"concentrado")
	tienda.poner_cantidad(2)
	_ok(tienda.puede_aceptar() and tienda.advertencia().contains("suelo"), "avisa que caerá al suelo: " + tienda._motivo.text)
	var suelo_antes := Partida.caidos.cantidad(&"concentrado")
	_ok(tienda.aceptar(), "igual se puede comprar")
	_ok(Partida.caidos.cantidad(&"concentrado") == suelo_antes + 2, "los 2 bultos quedan en el suelo de la tienda")
	Partida.inventario.cargar(antes_espacios)
	await _esperar(2)

	# --- Vender: E cambia de pestaña. 4 mazorcas a 45 (50 − 10 %). La trucha no se la compra.
	Partida.inventario.agregar(&"maiz", 4)
	Partida.inventario.agregar(&"trucha", 1)
	await _tecla(KEY_E)
	_ok(tienda.pestana == tienda.Pestana.VENDER, "E pasa a Vender")
	var en_compra: Array = tienda.ids_en_lista()
	_ok(&"maiz" in en_compra, "las mazorcas aparecen para vender")
	_ok(not &"trucha" in en_compra, "la trucha no (Aurelio la odia)")
	_ok(not &"semilla_maiz" in en_compra, "las semillas no se venden de vuelta")
	tienda.elegir_item(&"maiz")
	_ok(tienda._precio.text.begins_with("Le paga 45 Dz"), tienda._precio.text)
	var antes_venta := Partida.dinero
	await _tecla(KEY_T)
	_ok(tienda.cantidad == 4 and tienda._total.text == "Recibe: 180 Dz", "T: vender todo (%d, %s)" % [tienda.cantidad, tienda._total.text])
	tienda._accion.pressed.emit()
	_ok(Partida.dinero == antes_venta + 180, "4 mazorcas dan 180 Dz")
	_ok(Partida.inventario.cantidad(&"maiz") == 0 and not &"maiz" in tienda.ids_en_lista(), "ya no quedan mazorcas ni salen en la lista")

	# --- Una gallina: Q vuelve a Comprar; llega al gallinero, no a la mochila
	await _tecla(KEY_Q)
	_ok(tienda.pestana == tienda.Pestana.COMPRAR, "Q vuelve a Comprar")
	_ok(tienda.elegir_item(&"gallina"), "Aurelio vende gallinas criollas")
	_ok(tienda._descripcion.text.contains("gallinero"), "el detalle dice que va al gallinero: " + tienda._descripcion.text)
	var precio_gallina := TiendaSim.precio_compra(Partida.item(&"gallina").precio_compra, Gente.factor_tienda(&"aurelio"))
	var antes_gallina := Partida.dinero
	_ok(tienda.aceptar(), "compra una")
	_ok(Partida.dinero == antes_gallina - precio_gallina, "la gallina cuesta %d Dz: queda con %d" % [precio_gallina, Partida.dinero])
	_ok(Partida.inventario.cantidad(&"gallina") == 0, "la gallina no entra a la mochila")
	_ok(Partida.animales.gallinero.gallinas.size() == 1, "llega al gallinero")
	_ok(Gente.relaciones.banderas.get("primera_gallina", false), "queda puesta la bandera primera_gallina")
	tienda.cambiar_pestana(tienda.Pestana.VENDER)
	_ok(not &"gallina" in tienda.ids_en_lista(), "las gallinas no se venden en la tienda")
	tienda.cambiar_pestana(tienda.Pestana.COMPRAR)
	Gente.relaciones.banderas["receta_cuajada"] = true
	tienda._actualizar()
	_ok(&"cuajo" in tienda.ids_en_lista(), "con receta_cuajada Aurelio vende cuajo")

	# --- Esc cierra
	await _pulsar("pausa")
	_ok(not tienda.visible and not get_tree().paused, "Esc cierra la tienda y el juego sigue")

	# --- 12:30: Aurelio almuerza atrás
	TimeManager.avanzar_minutos(270)
	_ok(not Gente.atiende_tienda(&"aurelio"), "a la hora del almuerzo no atiende")
	_ok(Gente.respuestas_de_diana(&"aurelio").size() == 3, "y la charla vuelve a tener 3 respuestas")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().paused = false
	get_tree().quit(fallos)
