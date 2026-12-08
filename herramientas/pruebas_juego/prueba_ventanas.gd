extends Node
## Con una ventana abierta (diálogo, radio, tienda, libreta) el juego está en pausa
## y la mochila no se abre encima: si se abriera, al cerrarla soltaría la pausa con
## la otra ventana todavía abierta y los bichos y el reloj seguirían andando.

var fallos := 0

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

func _ready() -> void:
	TimeManager.corriendo = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var hud: Node = main.get_node("HUD")
	var mochila: Control = hud.get_node("Mochila")

	for ventana in ["Dialogo", "Radio", "Tienda", "Libreta"]:
		var nodo: Control = hud.get_node(ventana)
		match ventana:
			"Dialogo": EventBus.conversacion_pedida.emit(&"ines", null)
			"Radio": EventBus.radio_pedida.emit()
			"Tienda": EventBus.tienda_pedida.emit(&"aurelio")
			"Libreta": nodo.abrir()
		await _esperar(3)
		_ok(nodo.visible and get_tree().paused, "%s: se abre y pausa el juego" % ventana)
		await _pulsar("inventario")
		_ok(not mochila.visible, "%s: la mochila no se abre encima" % ventana)
		if mochila.visible:
			await _pulsar("inventario")
		_ok(not nodo.visible or get_tree().paused, "%s: mientras siga abierta el juego sigue en pausa" % ventana)
		# Se cierra lo que quede abierto
		for k in 30:
			if not nodo.visible:
				break
			await _pulsar("pausa")
			if nodo.visible:
				await _pulsar("interactuar")
			if nodo.visible:
				await _pulsar("ranura_1")  # en el diálogo: la primera respuesta
		await _esperar(12)
		_ok(not nodo.visible and not get_tree().paused, "%s: se cierra y el juego sigue" % ventana)

	# Sin otra ventana la mochila sí abre y cierra
	await _pulsar("inventario")
	_ok(mochila.visible and get_tree().paused, "sola, la mochila abre y pausa")
	await _pulsar("inventario")
	_ok(not mochila.visible and not get_tree().paused, "y cierra")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
