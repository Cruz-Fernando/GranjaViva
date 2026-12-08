extends Node
## El plátano en la finca: se siembra un colino, se dibuja de 32x48, no deja
## sembrar otro al lado, da su racimo y se tumba con el hacha (devuelve el colino).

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

func _con(id: StringName) -> void:
	Partida.elegir_ranura(Partida.inventario.buscar(id))

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	var mundo: Node = main.get_node("Mundo")
	var hud: Node = main.get_node("HUD")
	var finca: MapaFinca = mundo.get_child(mundo.get_child_count() - 1)
	var campo: Campo = finca.get_node("Campo")
	var mensaje := func() -> String: return hud.get_node("%Mensaje").text
	var celda := Vector2i(22, 6)
	var vecina := Vector2i(23, 6)

	Partida.cultivos.arar(celda)
	Partida.cultivos.arar(vecina)
	Partida.dar(&"colino_platano", 2)
	_con(&"colino_platano")
	await _pararse(Vector2i(22, 5), Vector2.DOWN)
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.parcela(celda).cultivo == Partida.cultivo(&"platano"), "siembra el colino")
	_ok(Partida.inventario.cantidad(&"colino_platano") == 1, "gasta un colino")
	var mata: Sprite2D = campo._plantas.get(celda)
	_ok(mata != null and mata.region_rect.size == Vector2(32, 48), "la mata se dibuja de 32x48")
	_ok(mata != null and mata.offset == Vector2(-16, -46), "centrada en su casilla y apoyada abajo (%s)" % (mata.offset if mata else null))

	await _pararse(Vector2i(23, 5), Vector2.DOWN)
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.parcela(vecina).cultivo == null, "no deja sembrar otro plátano al lado")
	_ok(Partida.inventario.cantidad(&"colino_platano") == 1, "y no gasta el colino")
	_ok(mensaje.call() == "El plátano necesita su espacio.", "avisa: " + mensaje.call())

	# 14 días regados: racimo de 4
	Partida.cultivos.parcela(celda).dias = 14
	Partida.cultivos.cambio.emit(celda)
	await _esperar(1)
	_ok(mata.region_rect.position.x == 128, "se ve el racimo (etapa 4)")
	await _pararse(Vector2i(22, 5), Vector2.DOWN)
	await _pulsar("interactuar")
	_ok(Partida.inventario.cantidad(&"platano") >= 2, "cosecha plátanos (%d)" % Partida.inventario.cantidad(&"platano"))
	_ok(Partida.cultivos.parcela(celda).cultivo != null, "la mata se queda")

	# Con el hacha: 2 golpes, 2 de energía cada uno, y vuelve el colino
	_con(&"hacha")
	var energia := Partida.energia.actual
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.parcela(celda).cultivo != null, "un hachazo no la tumba")
	await _esperar(20)
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.parcela(celda).cultivo == null, "dos hachazos la tumban")
	_ok(Partida.energia.actual == energia - 4, "2 de energía por golpe (%d)" % (energia - Partida.energia.actual))
	_ok(Partida.inventario.cantidad(&"colino_platano") == 2, "devuelve el colino")
	_ok(Partida.cultivos.esta_arada(celda), "la casilla queda arada")
	await _esperar(2)
	_ok(not campo._plantas.has(celda), "la mata desaparece")

	# Con el machete: un solo golpe y 1 de energía
	_con(&"colino_platano")
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.parcela(celda).cultivo != null, "vuelve a sembrar el colino")
	Partida.dar(&"machete")
	Partida.sostener(&"machete")
	energia = Partida.energia.actual
	await _esperar(20)
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.parcela(celda).cultivo == null, "un machetazo la tumba")
	_ok(Partida.energia.actual == energia - 1, "1 de energía (%d)" % (energia - Partida.energia.actual))

	# El machete corta la maleza de a tres casillas, de través
	var objetos: TileMapLayer = finca.objetos
	var fila := Vector2i(24, 8)
	for x in 3:
		objetos.set_cell(fila + Vector2i(x, 0), 0, MapaFinca.MALEZA)
	var fibra := Partida.inventario.cantidad(&"fibra")
	await _pararse(Vector2i(25, 7), Vector2.DOWN)
	await _esperar(20)
	await _pulsar("usar_herramienta")
	var quedan := 0
	for x in 3:
		if objetos.get_cell_atlas_coords(fila + Vector2i(x, 0)) == MapaFinca.MALEZA:
			quedan += 1
	_ok(quedan == 0, "un machetazo limpia las 3 (quedan %d)" % quedan)
	_ok(Partida.inventario.cantidad(&"fibra") == fibra + 3, "da una fibra por cada una")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
