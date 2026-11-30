extends GutTest
## La zona de interacción de Diana: encuentra lo que tiene enfrente y avisa con
## la señal interaccion al presionar E.

var jugador: Jugador


func before_each() -> void:
	jugador = load("res://scenes/player/jugador.tscn").instantiate()
	add_child_autofree(jugador)


## Un cuerpo quieto con colisión, como los pies de un vecino.
func _cosa(posicion: Vector2, interactuable := true) -> StaticBody2D:
	var cuerpo := StaticBody2D.new()
	var forma := CollisionShape2D.new()
	forma.shape = RectangleShape2D.new()
	forma.shape.size = Vector2(12, 8)
	cuerpo.add_child(forma)
	cuerpo.position = posicion
	if interactuable:
		cuerpo.add_to_group(Jugador.GRUPO_INTERACTUABLE)
	add_child_autofree(cuerpo)
	return cuerpo


func _mirar(direccion: Vector2) -> void:
	jugador._animar(direccion)
	jugador._animar(Vector2.ZERO)


func _esperar_fisica() -> void:
	await wait_physics_frames(3)


func _presionar(accion: String) -> void:
	var evento := InputEventAction.new()
	evento.action = accion
	evento.pressed = true
	jugador._unhandled_input(evento)


func test_encuentra_lo_que_tiene_enfrente() -> void:
	var cosa := _cosa(Vector2(0, 10))
	await _esperar_fisica()
	assert_eq(jugador.objetivo_de_frente(), cosa)


func test_no_ve_lo_que_tiene_a_la_espalda() -> void:
	_cosa(Vector2(0, 10))
	_mirar(Vector2.UP)
	await _esperar_fisica()
	assert_null(jugador.objetivo_de_frente())


func test_la_zona_gira_con_diana() -> void:
	var cosa := _cosa(Vector2(14, -4))
	_mirar(Vector2.RIGHT)
	await _esperar_fisica()
	assert_eq(jugador.objetivo_de_frente(), cosa)


func test_ignora_lo_que_no_es_interactuable() -> void:
	_cosa(Vector2(0, 10), false)
	await _esperar_fisica()
	assert_null(jugador.objetivo_de_frente())


func test_elige_lo_mas_cercano() -> void:
	_cosa(Vector2(6, 14))
	var cerca := _cosa(Vector2(0, 8))
	await _esperar_fisica()
	assert_eq(jugador.objetivo_de_frente(), cerca)


func test_e_avisa_con_quien_quiere_hablar() -> void:
	var cosa := _cosa(Vector2(0, 10))
	await _esperar_fisica()
	watch_signals(jugador)
	_presionar("interactuar")
	assert_signal_emitted_with_parameters(jugador, "interaccion", [cosa])


func test_e_sin_nada_enfrente_no_avisa() -> void:
	await _esperar_fisica()
	watch_signals(jugador)
	_presionar("interactuar")
	assert_signal_not_emitted(jugador, "interaccion")


func test_la_herramienta_avisa_la_casilla() -> void:
	jugador.global_position = Vector2(40, 40)
	_mirar(Vector2.LEFT)
	watch_signals(jugador)
	_presionar("usar_herramienta")
	assert_signal_emitted_with_parameters(jugador, "herramienta_usada", [Vector2i(1, 2)])
