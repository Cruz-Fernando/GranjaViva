extends Node

var fallos := 0

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _mapa(mundo: Node) -> String:
	return mundo.get_child(mundo.get_child_count() - 1).name

func _caminar_hasta_cambio(accion: String, mundo: Node) -> void:
	var antes := _mapa(mundo)
	Input.action_press(accion)
	for i in 120:
		await get_tree().physics_frame
		if _mapa(mundo) != antes: break
	Input.action_release(accion)
	await _esperar(2)

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var j: CharacterBody2D = main.get_node("Jugador")
	var mundo: Node = main.get_node("Mundo")
	var sprite: AnimatedSprite2D = j.get_node("Sprite")
	_ok(_mapa(mundo) == "Finca", "arranca en la finca")
	_ok(j.global_position == Vector2(232, 200), "aparece en Inicio")
	_ok(sprite.animation == "quieta_abajo", "Diana quieta mirando abajo: " + sprite.animation)

	Input.action_press("mover_derecha"); await _esperar(10)
	_ok(sprite.animation == "caminar_lado" and not sprite.flip_h, "camina a la derecha: " + sprite.animation)
	Input.action_release("mover_derecha"); Input.action_press("mover_izquierda"); await _esperar(10)
	_ok(sprite.flip_h, "a la izquierda se voltea")
	Input.action_release("mover_izquierda"); await _esperar(2)
	_ok(sprite.animation == "quieta_lado", "al parar queda quieta de lado")

	# La pared de la casa la frena (debajo de la ventana izquierda)
	j.global_position = Vector2(200, 200)
	Input.action_press("mover_arriba"); await _esperar(60); Input.action_release("mover_arriba")
	_ok(j.global_position.y >= 168 and j.global_position.y < 172, "la pared de la casa la frena (y=%s)" % j.global_position.y)

	# Pasa por detrás de un árbol: queda dibujada antes (y menor que la base)
	_ok(main.y_sort_enabled and mundo.y_sort_enabled, "y-sort activo en Main y Mundo")

	# Entra por la puerta
	j.global_position = Vector2(232, 184)
	await _esperar(2)
	await _caminar_hasta_cambio("mover_arriba", mundo)
	_ok(_mapa(mundo) == "CasaAbuela", "entra a la casa")
	_ok(j.global_position.distance_to(Vector2(120, 128)) < 3, "aparece en la entrada (%s)" % j.global_position)
	var cam: Camera2D = j.get_node("Camera2D")
	_ok(cam.limit_right - cam.limit_left == 640 and cam.limit_bottom - cam.limit_top == 360, "cámara centrada y quieta en la casa")

	# La cama: ir a su lado y dormir
	var cama: Node = mundo.get_child(mundo.get_child_count() - 1).get_node("Muebles/Cama")
	j.global_position = Vector2(60, 70)
	await _esperar(3)
	_ok(cama.get_node("Aviso").visible, "junto a la cama aparece el aviso")
	var ev := InputEventAction.new(); ev.action = "interactuar"; ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(3)
	_ok(TimeManager.fecha.dia == 2, "duerme y pasa al día 2")

	# Sale
	j.global_position = Vector2(120, 128)
	await _esperar(2)
	await _caminar_hasta_cambio("mover_abajo", mundo)
	_ok(_mapa(mundo) == "Finca", "sale a la finca")
	_ok(j.global_position.distance_to(Vector2(232, 184)) < 3, "aparece frente a la puerta (%s)" % j.global_position)
	_ok(cam.limit_right == 1024 and cam.limit_bottom == 672, "cámara con los límites de la finca")

	# El agua frena
	# No se sale del mapa
	j.global_position = Vector2(232, 640)
	Input.action_press("mover_abajo"); await _esperar(60); Input.action_release("mover_abajo")
	_ok(j.global_position.y <= 672, "no se sale por abajo (y=%s)" % j.global_position.y)

	var luz: CanvasModulate = main.get_node("LuzDelDia")
	_ok(luz.color.r > 0.9, "hay luz de día")
	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
