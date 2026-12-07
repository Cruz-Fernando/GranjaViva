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

## Botón de una fila de la tienda cuyo texto empieza por [param nombre].
func _boton(lista: Node, nombre: String, texto: String) -> Button:
	for fila in lista.get_children():
		if fila is HBoxContainer and fila.get_child(1).text.begins_with(nombre):
			for hijo in fila.get_children():
				if hijo is Button and hijo.text == texto:
					return hijo
	return null

func _tiene_fila(lista: Node, nombre: String) -> bool:
	for fila in lista.get_children():
		if fila is HBoxContainer and fila.get_child(1).text.begins_with(nombre):
			return true
	return false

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
	_ok(tienda._trato.text.contains("distante (+10 %)") and tienda._trato.text.contains("+10 %"), tienda._trato.text)

	# --- Comprar 5 semillas de maíz a 33 (30 + 10 %)
	await _esperar(2)
	var cinco := _boton(tienda._comprar, "Semillas de maíz", "×5")
	_ok(cinco != null and not cinco.disabled, "hay botón para comprar 5 semillas de maíz")
	var semillas := Partida.inventario.cantidad(&"semilla_maiz")
	cinco.pressed.emit()
	_ok(Partida.dinero == 500 - 165, "cuestan 165 Dz: queda con %d" % Partida.dinero)
	_ok(Partida.inventario.cantidad(&"semilla_maiz") == semillas + 5, "llegan 5 semillas a la mochila")

	# --- Vender 4 mazorcas a 45 (50 − 10 %). La trucha no se la compra.
	Partida.inventario.agregar(&"maiz", 4)
	Partida.inventario.agregar(&"trucha", 1)
	await _esperar(2)
	_ok(_tiene_fila(tienda._vender, "Mazorca"), "las mazorcas aparecen para vender")
	_ok(not _tiene_fila(tienda._vender, "Trucha"), "la trucha no (Aurelio la odia)")
	_ok(not _tiene_fila(tienda._vender, "Semillas"), "las semillas no se venden de vuelta")
	_boton(tienda._vender, "Mazorca", "Todo").pressed.emit()
	_ok(Partida.dinero == 335 + 180, "4 mazorcas dan 180 Dz: queda con %d" % Partida.dinero)
	_ok(Partida.inventario.cantidad(&"maiz") == 0, "ya no quedan mazorcas")

	# --- Una gallina: se compra de a una y llega al gallinero, no a la mochila
	await _esperar(2)
	var una_gallina := _boton(tienda._comprar, "Gallina criolla", "1")
	_ok(una_gallina != null and not una_gallina.disabled, "Aurelio vende gallinas criollas")
	_ok(_boton(tienda._comprar, "Gallina criolla", "×5") == null, "los animales van de a uno")
	_ok(_tiene_fila(tienda._comprar, "Concentrado de postura"), "y concentrado de postura")
	var precio_gallina := TiendaSim.precio_compra(Partida.item(&"gallina").precio_compra, Gente.factor_tienda(&"aurelio"))
	var antes_gallina := Partida.dinero
	una_gallina.pressed.emit()
	_ok(Partida.dinero == antes_gallina - precio_gallina, "la gallina cuesta %d Dz: queda con %d" % [precio_gallina, Partida.dinero])
	_ok(Partida.inventario.cantidad(&"gallina") == 0, "la gallina no entra a la mochila")
	_ok(Partida.animales.gallinero.gallinas.size() == 1, "llega al gallinero")
	_ok(Gente.relaciones.banderas.get("primera_gallina", false), "queda puesta la bandera primera_gallina")
	await _esperar(2)
	_ok(not _tiene_fila(tienda._vender, "Gallina"), "las gallinas no se venden en la tienda")
	_ok(not _tiene_fila(tienda._comprar, "Cuajo"), "el cuajo no se vende antes de que Ruperta enseñe la cuajada")
	Gente.relaciones.banderas["receta_cuajada"] = true
	tienda._actualizar()
	await _esperar(2)
	_ok(_tiene_fila(tienda._comprar, "Cuajo"), "con receta_cuajada Aurelio vende cuajo")

	# --- Sin plata, los botones se apagan
	Partida.gastar_dinero(Partida.dinero - 25)
	await _esperar(2)
	_ok(_boton(tienda._comprar, "Semillas de maíz", "1").disabled, "con 25 Dz no alcanza para una de 33")
	_ok(not _boton(tienda._comprar, "Semillas de fríjol", "1").disabled, "pero sí para una de fríjol (22)")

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
