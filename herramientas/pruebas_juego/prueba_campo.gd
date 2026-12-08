extends Node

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
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var j: Jugador = main.get_node("Jugador")
	var hud: Node = main.get_node("HUD")
	var campo: Node = main.get_node("Mundo").get_child(0).get_node("Campo")
	var ranura := func(id: StringName) -> String: return "ranura_%d" % (Partida.inventario.buscar(id) + 1)
	var barra: Control = hud.get_node("Barra")
	_ok(barra.get_child_count() == 5, "la barra tiene 5 ranuras")
	_ok(Partida.inventario.esta_vacio(4), "la ranura 5 empieza libre")
	_ok(Partida.inventario.buscar(&"semilla_frijol") >= 5, "las semillas empiezan en la mochila")
	# Como haría Diana en la mochila: pasa las semillas de fríjol a la ranura 5.
	Partida.inventario.mover(Partida.inventario.buscar(&"semilla_frijol"), 4)
	await _esperar(1)
	_ok(barra.get_child(4).get_node("Tecla").text == "5", "cada ranura muestra su tecla")
	_ok(barra.get_child(Partida.inventario.buscar(&"semilla_frijol")).get_node("Cantidad").text == "15", "muestra 15 semillas de fríjol")
	_ok(hud.get_node("%Energia").value == 100, "energía llena en el HUD")

	# Diana en el lote, mirando hacia abajo: casilla objetivo (22, 6)
	j.global_position = Vector2(22 * 16 + 8, 5 * 16 + 12)
	j.mirando = Vector2.DOWN
	var pf := Engine.get_process_frames()
	await _esperar(2)
	var celda := j.celda_objetivo()
	_ok(celda == Vector2i(22, 6), "la casilla de enfrente es (22, 6): %s" % celda)
	_ok(campo.get_node("Cursor").visible, "se ve el cursor sobre la casilla (item=%s celda=%s contiene=%s)" % [Partida.item_en_mano().id, j.celda_objetivo(), campo.get_parent().contiene(j.celda_objetivo())])

	await _pulsar(ranura.call(&"azadon"))
	_ok(Partida.item_en_mano().id == &"azadon", "tecla 1 elige el azadón")
	_ok(hud.ultimo_mensaje() == "Azadón", "aparece el nombre del objeto: " + hud.ultimo_mensaje())
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.esta_arada(celda), "el azadón ara la casilla")
	_ok(Partida.energia.actual == 98, "arar gasta 2 de energía (%d)" % Partida.energia.actual)
	_ok(campo.get_node("Labranza").get_cell_atlas_coords(celda) == Vector2i(5, 0), "se dibuja la tierra arada")

	await _pulsar(ranura.call(&"semilla_frijol"))
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.parcela(celda).cultivo != null, "siembra fríjol")
	_ok(Partida.inventario.cantidad(&"semilla_frijol") == 14, "gasta una semilla")
	_ok(barra.get_child(Partida.inventario.buscar(&"semilla_frijol")).get_node("Cantidad").text == "14", "la barra muestra 14")

	await _pulsar(ranura.call(&"regadera"))
	await _pulsar("barra_anterior")
	await _pulsar("barra_siguiente")
	_ok(Partida.item_en_mano().id == &"regadera", "la rueda mueve la barra y vuelve a la regadera")
	for dia in 10:
		await _pulsar("usar_herramienta")
		TimeManager.dormir()
		await _esperar(1)
	_ok(Partida.cultivos.esta_lista(celda), "después de 10 días regados el fríjol está listo")
	_ok(Partida.energia.actual == 100, "dormir llena la energía")
	var planta: Sprite2D = campo.get_node("Plantas").get_child(0)
	_ok(planta.region_rect.position.x == 64, "se dibuja la etapa final con vainas")

	await _pulsar("interactuar")
	_ok(Partida.inventario.cantidad(&"frijol") == 3, "cosecha 3 fríjoles")
	# Detrás puede venir el aviso del objetivo "primera cosecha" (Metas).
	_ok(hud.textos_en_fila().has("+3 Fríjol"), "mensaje de cosecha: " + " | ".join(hud.textos_en_fila()))
	await _esperar(2)
	_ok(campo.get_node("Plantas").get_child_count() == 0, "la mata desaparece al cosecharla")

	# Sin energía no ara y avisa
	Partida.energia.actual = 1
	await _pulsar(ranura.call(&"azadon"))
	j.mirando = Vector2.RIGHT
	await _pulsar("usar_herramienta")
	_ok(not Partida.cultivos.esta_arada(j.celda_objetivo()), "sin energía no ara")
	_ok(hud.ultimo_mensaje().begins_with("Diana está muy cansada"), "y avisa que está cansada")

	# Fuera del lote no pasa nada
	Partida.elegir_ranura(-1)
	Partida.inventario.agregar(&"frijol"); Partida.elegir_objeto(&"frijol")
	await _esperar(2)
	_ok(not campo.get_node("Cursor").visible, "con un producto en la mano no hay cursor")
	Partida.inventario.quitar(&"frijol")
	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
