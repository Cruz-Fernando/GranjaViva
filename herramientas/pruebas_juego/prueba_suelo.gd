extends Node
## El suelo vivo en la finca: E dice cómo está la tierra, el compost la sube sin
## gastar energía, la cosecha la cansa (y la abuela se entera por la bandera) y la
## fertilidad se guarda.

var fallos := 0
var main: Node
var j: Jugador

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _pulsar(accion: String) -> void:
	var ev := InputEventAction.new(); ev.action = accion; ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(2)
	var suelta := InputEventAction.new(); suelta.action = accion; suelta.pressed = false
	Input.parse_input_event(suelta)
	await _esperar(1)

func _pararse(pies: Vector2i, mirando: Vector2) -> void:
	j.global_position = Vector2(pies.x * 16 + 8, pies.y * 16 + 12)
	j.mirando = mirando
	await _esperar(3)

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	var hud: Node = main.get_node("HUD")
	var mensaje := func() -> String: return hud.get_node("%Mensaje").text
	var celda := Vector2i(22, 6)
	var tierra := Partida.cultivos

	tierra.arar(celda)
	_ok(tierra.fertilidad(celda) == 65, "la tierra recién arada está en 65")
	Partida.elegir_ranura(Partida.inventario.buscar(&"azadon"))
	await _pararse(Vector2i(22, 5), Vector2.DOWN)
	await _pulsar("interactuar")
	_ok(mensaje.call() == "Tierra buena.", "E dice cómo está: " + mensaje.call())

	# --- Compost: +25, gasta uno, sin energía
	Partida.dar(&"compost", 2)
	Partida.elegir_ranura(Partida.inventario.buscar(&"compost"))
	await _esperar(2)
	_ok(main.get_node("Mundo").get_child(0).get_node("Campo/Cursor").visible, "con compost en la mano se ve el cursor")
	var energia := Partida.energia.actual
	await _pulsar("usar_herramienta")
	_ok(tierra.fertilidad(celda) == 90, "el compost la sube a 90 (%d)" % tierra.fertilidad(celda))
	_ok(Partida.inventario.cantidad(&"compost") == 1, "gasta un compost")
	_ok(Partida.energia.actual == energia, "no gasta energía")
	await _pulsar("interactuar")
	_ok(mensaje.call() == "Tierra rica.", "ahora es rica: " + mensaje.call())
	await _pulsar("usar_herramienta")
	await _pulsar("usar_herramienta")
	_ok(tierra.fertilidad(celda) == 100 and Partida.inventario.cantidad(&"compost") == 0, "no pasa de 100")

	# --- Cosechar maíz en tierra normal la cansa: bandera para la abuela
	Gente.relaciones.banderas.erase(Partida.BANDERA_TIERRA_CANSADA)
	tierra.parcela(celda).fertilidad = 50
	tierra.sembrar(celda, Partida.cultivo(&"maiz"))
	tierra.parcela(celda).dias = 14
	await _pulsar("interactuar")
	_ok(Partida.inventario.cantidad(&"maiz") == 2, "en tierra buena da las 2 mazorcas")
	_ok(tierra.fertilidad(celda) == 35, "el maíz se lleva 15 (%d)" % tierra.fertilidad(celda))
	_ok(Gente.relaciones.banderas.has(Partida.BANDERA_TIERRA_CANSADA), "queda la bandera tierra_cansada")
	await _pulsar("interactuar")
	_ok(mensaje.call().begins_with("Tierra cansada"), "E lo dice: " + mensaje.call())

	# --- Se guarda
	var datos: Dictionary = Partida.guardar()
	tierra.parcela(celda).fertilidad = 80
	Partida.cargar(datos)
	_ok(tierra.fertilidad(celda) == 35, "la fertilidad se guarda y se carga")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
