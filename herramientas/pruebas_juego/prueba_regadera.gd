extends Node
## La regadera con capacidad: riega hasta vaciarse, vacía avisa y no cobra energía,
## se llena en la quebrada y llena el bebedero con lo que le falta.

var fallos := 0
var main: Node
var j: Jugador
var mundo: Node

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

## Para a Diana con los pies en una casilla, mirando hacia un lado.
func _pararse(pies: Vector2i, mirando: Vector2) -> void:
	j.global_position = Vector2(pies.x * 16 + 8, pies.y * 16 + 12)
	j.mirando = mirando
	await _esperar(3)

## Una casilla de la quebrada con pasto libre al oriente, para llenar desde ahí.
func _orilla(finca: MapaFinca) -> Vector2i:
	for y in range(8, 40):
		for x in range(0, 20):
			var agua := Vector2i(x, y)
			var pasto := agua + Vector2i.RIGHT
			if finca.es_agua(agua) and finca.casilla_libre(pasto) and finca.casilla_libre(pasto + Vector2i.UP):
				return agua
	return Vector2i(-1, -1)

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	var hud: Node = main.get_node("HUD")
	var finca: MapaFinca = mundo.get_child(mundo.get_child_count() - 1)
	var lata := Partida.item(&"regadera")
	var mensaje := func() -> String: return hud.get_node("%Mensaje").text

	_ok(Partida.regaderas.cargas(lata) == 12, "la regadera de la abuela empieza llena (12)")

	# --- Riega 12 casillas aradas: se vacía
	for x in 13:
		Partida.cultivos.arar(Vector2i(14 + x, 20))
	Partida.elegir_ranura(Partida.inventario.buscar(&"regadera"))
	for x in 12:
		await _pararse(Vector2i(14 + x, 19), Vector2.DOWN)
		await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.parcela(Vector2i(25, 20)).mojada, "riega la casilla 12")
	_ok(Partida.regaderas.cargas(lata) == 0, "gastó las 12 cargas (%d)" % Partida.regaderas.cargas(lata))

	# --- Vacía: no moja, no cobra y avisa
	var energia := Partida.energia.actual
	await _pararse(Vector2i(26, 19), Vector2.DOWN)
	await _pulsar("usar_herramienta")
	_ok(not Partida.cultivos.parcela(Vector2i(26, 20)).mojada, "vacía no moja")
	_ok(Partida.energia.actual == energia, "vacía no gasta energía")
	_ok(mensaje.call() == Partida.MENSAJE_SIN_AGUA, "avisa dónde llenarla: " + mensaje.call())

	# --- Vacía tampoco llena el bebedero del gallinero
	var gallinero := Partida.animales.gallinero
	gallinero.agua = 0.0
	await _pararse(Vector2i(34, 11), Vector2.LEFT)
	await _pulsar("usar_herramienta")
	_ok(is_zero_approx(gallinero.agua), "vacía no llena el bebedero")
	_ok(Partida.energia.actual == energia, "ni gasta energía en el bebedero")

	# --- Se llena en la quebrada, gratis
	var agua := _orilla(finca)
	_ok(agua != Vector2i(-1, -1), "hay una orilla de la quebrada libre: %s" % agua)
	await _pararse(agua + Vector2i.RIGHT, Vector2.LEFT)
	_ok(j.celda_objetivo() == agua, "Diana mira el agua")
	await _pulsar("usar_herramienta")
	_ok(Partida.regaderas.cargas(lata) == 12, "la quebrada la llena hasta 12 (%d)" % Partida.regaderas.cargas(lata))
	_ok(Partida.energia.actual == energia, "llenarla no gasta energía")
	_ok(not Partida.cultivos.esta_arada(agua + Vector2i.RIGHT), "no ara nada")

	# --- El bebedero gasta solo lo que le falta
	gallinero.agua = 1.0
	await _pararse(Vector2i(34, 11), Vector2.LEFT)
	await _pulsar("usar_herramienta")
	_ok(gallinero.bebedero_lleno(), "llena el bebedero")
	_ok(Partida.regaderas.cargas(lata) == 9, "gastó las 3 cargas que faltaban (%d)" % Partida.regaderas.cargas(lata))
	_ok(Partida.energia.actual == energia - 1, "y 1 de energía")

	# --- La pila de la abuela, junto al patio: también la llena
	var pila: Node2D = finca.get_node("Granja/Pila")
	_ok(pila.has_method("da_agua"), "la pila está en la finca")
	Partida.regaderas.gastar(lata, 9)
	await _pararse(Vector2i(25, 13), Vector2.UP)
	await _pulsar("usar_herramienta")
	_ok(Partida.regaderas.cargas(lata) == 12, "la pila la llena usándola de frente (%d)" % Partida.regaderas.cargas(lata))
	_ok(not Partida.cultivos.esta_arada(Vector2i(25, 12)), "no ara debajo de la pila")
	Partida.regaderas.gastar(lata, 4)
	await _pararse(Vector2i(27, 12), Vector2.LEFT)
	_ok(pila.get_node("Aviso").visible and pila.get_node("Aviso").text == "E: llenar la regadera", "la pila dice E: llenar la regadera")
	await _pulsar("interactuar")
	_ok(Partida.regaderas.cargas(lata) == 12, "y con E (%d)" % Partida.regaderas.cargas(lata))
	_ok(Partida.energia.actual == energia - 1, "llenarla en la pila no gasta energía")
	Partida.regaderas.gastar(lata, 3)

	# --- Se guarda
	var datos: Dictionary = Partida.guardar()
	Partida.regaderas.llenar(lata)
	Partida.cargar(datos)
	_ok(Partida.regaderas.cargas(lata) == 9, "el agua se guarda y se carga")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
