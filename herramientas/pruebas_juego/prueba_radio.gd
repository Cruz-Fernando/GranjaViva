extends Node
## En la casa: Diana prende la radio de la mesa, oye la emisión del día (saludo,
## pronóstico de mañana, precios, noticia y cierre) y la apaga. En la casa
## comunal la cabina también se oye.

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

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	hud = main.get_node("HUD")
	var ventana: PanelContainer = hud.get_node("Radio")
	Clima.poner(ClimaSim.SOL, ClimaSim.LLUVIA)

	# --- La radio de la mesa, en la casa
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/casa_abuela.tscn", "Entrada")
	await _esperar(3)
	_ok(_mapa().name == "CasaAbuela", "Diana entra a la casa")
	var radio: Radio = _mapa().get_node("Muebles/Radio")
	_ok(radio.get_node("Sprite2D").visible, "la radio se ve sobre la mesa")
	j.global_position = radio.global_position + Vector2(0, 14)
	j.mirando = Vector2.UP
	await _esperar(3)
	_ok(radio.get_node("Aviso").visible, "junto a la radio dice 'E: oír la radio'")
	await _pulsar("interactuar")
	_ok(ventana.visible and get_tree().paused, "E prende la radio y pausa el juego")
	var lineas: Array[String] = ventana.lineas
	# Partida nueva: Diana todavía no ha cosechado ni vendido nada, así que no hay
	# precios que anunciar y la radio dice una línea de relleno en su lugar.
	_ok(Partida.conocidos.is_empty() and lineas.size() == 5, "sin conocer nada, no da precios: %d líneas" % lineas.size())
	_ok(not lineas.any(func(l: String) -> bool: return l.contains("Dz Duraznos")), "no dice 'Dz Duraznos'")
	for linea in lineas:
		print("       > " + linea)
	_ok(not lineas.any(func(l: String) -> bool: return l.is_empty() or l.contains("{")), "ninguna línea vacía ni con marcas sin cambiar")
	if not FileAccess.file_exists(RadioSim.ARCHIVO):
		_ok(lineas[1] == RadioSim.RESPALDO_PRONOSTICO[ClimaSim.LLUVIA], "sin radio.json, el pronóstico de respaldo anuncia lluvia")
	_ok(ventana.mostradas() == 1, "transmite de a una línea")
	# Lo que tarda en escribirse la primera línea, más la pausa y medio segundo de margen
	var espera: float = lineas[0].length() / ventana.LETRAS_POR_SEGUNDO + ventana.PAUSA_ENTRE_LINEAS + 0.5
	await get_tree().create_timer(espera, true).timeout
	_ok(ventana.mostradas() >= 2, "sola pasa a la siguiente línea")

	# E adelanta hasta el final y apaga
	for i in 30:
		if ventana.termino():
			break
		await _pulsar("interactuar")
	_ok(ventana.termino() and ventana.mostradas() == lineas.size(), "se oyó toda la emisión")
	await _pulsar("interactuar")
	_ok(not ventana.visible and not get_tree().paused, "E apaga la radio y el juego sigue")
	await _pulsar("interactuar")
	_ok(ventana.visible and ventana.lineas == lineas, "la emisión es la misma todo el día")
	await _pulsar("pausa")
	_ok(not ventana.visible and not get_tree().paused, "Esc también la apaga")

	# --- La cabina de la casa comunal
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/interiores/casa_comunal.tscn", "Entrada")
	await _esperar(3)
	var cabina: Radio = _mapa().get_node("Muebles/Radio")
	_ok(not cabina.get_node("Sprite2D").visible, "en la casa comunal la cabina es la radio")
	j.global_position = cabina.global_position + Vector2(0, 16)
	await _esperar(3)
	await _pulsar("interactuar")
	_ok(ventana.visible, "la radio de la cabina también se oye")
	await _pulsar("pausa")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
