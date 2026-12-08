extends Node
## Diana deja fríjoles en el cajón de envío, duerme y al despertar le pagaron el 80 %.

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

func _clic(control: Control) -> void:
	var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true
	control.gui_input.emit(ev)
	await _esperar(1)

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var j: Jugador = main.get_node("Jugador")
	var mochila: Node = main.get_node("HUD/Mochila")
	var finca: Node = main.get_node("Mundo").get_child(0)
	_ok(finca.has_node("CajonEnvio"), "la finca tiene el cajón de envío")

	Partida.inventario.agregar(&"frijol", 4)
	var espacio := Partida.inventario.buscar(&"frijol")
	var dinero_antes := Partida.dinero

	# Diana se para junto al cajón, mirando hacia él
	j.global_position = Vector2(296, 170)
	j.mirando = Vector2.UP
	await _esperar(3)
	_ok(finca.get_node("CajonEnvio/Aviso").visible, "al acercarse aparece 'E: cajón de envío'")
	await _pulsar("interactuar")
	_ok(mochila.visible and mochila._modo == mochila.Modo.CAJON, "con E se abre la mochila en modo cajón")
	_ok(get_tree().paused, "el juego queda en pausa")

	await _clic(mochila._espacios[espacio])
	_ok(Partida.cajon.cantidad(&"frijol") == 4 and Partida.inventario.cantidad(&"frijol") == 0, "un clic deja los 4 fríjoles en el cajón")
	_ok(mochila._total_cajon.text.contains("112 Dz"), "dice cuánto se ganará (el 80 %): " + mochila._total_cajon.text)
	_ok(mochila._total_cajon.text.contains("La chiva de Yeison paga el 80 %"), "dice que la chiva paga el 80 %")

	await _clic(mochila._espacios[0])
	_ok(Partida.inventario.cantidad(&"azadon") == 1 and mochila._nota.text.contains("no se vende"), "el azadón no se vende: " + mochila._nota.text)

	mochila._lista_cajon.get_child(0).pressed.emit()
	await _esperar(1)
	_ok(Partida.inventario.cantidad(&"frijol") == 4 and Partida.cajon.esta_vacio(), "clic abajo los devuelve a la mochila")
	await _clic(mochila._espacios[Partida.inventario.buscar(&"frijol")])

	await _pulsar("interactuar")
	_ok(not mochila.visible and not get_tree().paused, "E la vuelve a cerrar")

	TimeManager.dormir()
	await _esperar(2)
	_ok(Partida.dinero == dinero_antes + 112, "al despertar le pagaron 112 Dz, el 80 %% (tiene %d)" % Partida.dinero)
	_ok(Partida.cajon.esta_vacio(), "el cajón quedó vacío")
	_ok(" | ".join(main.get_node("HUD").textos_en_fila()).contains("chiva de Yeison"), "el HUD avisa la venta")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
