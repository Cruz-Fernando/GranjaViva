extends Node
## La compostera en la finca: se fabrica, se pone en 2 casillas, recibe fibra y la
## boñiga que Diana recoge en el corral, se tapa en la noche, se voltea con el
## azadón, da compost y vacía se desarma con el hacha.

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

## Dos casillas libres de lado con otra libre debajo para pararse.
func _sitio(finca: MapaFinca) -> Vector2i:
	for y in range(14, 30):
		for x in range(12, 30):
			var c := Vector2i(x, y)
			if finca.casilla_libre(c) and finca.casilla_libre(c + Vector2i.RIGHT) \
					and finca.casilla_libre(c + Vector2i.DOWN) and finca.casilla_libre(c + Vector2i(1, 1)):
				return c
	return Vector2i(-1, -1)

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	var mundo: Node = main.get_node("Mundo")
	var hud: Node = main.get_node("HUD")
	var finca: MapaFinca = mundo.get_child(mundo.get_child_count() - 1)
	var mensaje := func() -> String: return hud.get_node("%Mensaje").text
	Gente.relaciones.banderas.erase(Partida.BANDERA_COMPOSTERA_HECHA)

	# --- Fabricarla y ponerla
	Partida.dar(&"lena", 8)
	Partida.dar(&"piedra", 2)
	var receta: RecetaData = Partida.recetas.filter(func(r: RecetaData) -> bool: return r.resultado == &"compostera")[0]
	_ok(Partida.fabricar(receta), "se fabrica con 8 leña y 2 piedras")
	var celda := _sitio(finca)
	_ok(celda != Vector2i(-1, -1), "hay sitio para ponerla: %s" % celda)
	_con(&"compostera")
	await _pararse(celda + Vector2i.DOWN, Vector2.UP)
	await _pulsar("usar_herramienta")
	await _esperar(2)
	_ok(Partida.finca.colocado_en(celda) == &"compostera", "queda construida en la finca")
	_ok(Partida.inventario.cantidad(&"compostera") == 0, "sale de la mochila")
	var nodo: Compostera = null
	for hijo in finca.get_node("Construido").get_children():
		if hijo is Compostera:
			nodo = hijo
	_ok(nodo != null and nodo.position == Vector2(celda * 16) + Vector2(16, 16), "ocupa 2 casillas")
	_ok(Gente.relaciones.banderas.has(Partida.BANDERA_COMPOSTERA_HECHA), "queda la bandera compostera_hecha")
	_ok(not finca.casilla_libre(celda + Vector2i.RIGHT), "la casilla de la derecha queda ocupada")

	# --- Boñiga del corral
	Partida.animales.corral.bonigas = 2
	Partida.animales.cambio.emit()
	await _esperar(2)
	var bonigas: Node = finca.get_node("Granja/CorralAnimales/Bonigas")
	_ok(bonigas.bonigas().size() == 2, "se ven 2 boñigas en el corral")
	_ok(bonigas.bonigas()[0].recoger(), "se recoge una")
	await _esperar(2)
	_ok(Partida.inventario.cantidad(&"boniga") == 1 and Partida.animales.corral.bonigas == 1, "va a la mochila")
	_ok(bonigas.bonigas().size() == 1, "queda una en el corral")

	# --- Echarle fibra y boñiga con E
	Partida.dar(&"fibra", 2)
	await _pararse(celda + Vector2i.DOWN, Vector2.UP)
	_con(&"fibra")
	await _pulsar("interactuar")
	_con(&"boniga")
	await _pulsar("interactuar")
	_ok(nodo.sim().cargas == 3, "fibra 1 + boñiga 2 = 3 cargas (%d)" % nodo.sim().cargas)
	_ok(nodo.get_node("Sprite2D").frame == 1, "se ve con material")

	# --- Noche: se tapa. Voltear con el azadón
	TimeManager.dormir()
	await _esperar(3)
	_ok(nodo.sim().tapada, "en la noche se tapa")
	_con(&"fibra")
	await _pulsar("interactuar")
	_ok(nodo.sim().cargas == 3, "tapada no recibe más")
	_con(&"azadon")
	var energia := Partida.energia.actual
	await _pulsar("usar_herramienta")
	_ok(nodo.sim().ultimo_volteo == TimeManager.fecha.dia_total(), "el azadón la voltea")
	_ok(Partida.energia.actual == energia - 2, "voltear gasta 2 de energía")
	_ok(not Partida.cultivos.esta_arada(celda), "no ara debajo")

	# --- Lista: E saca el compost
	nodo.sim().puntos = nodo.sim().datos.puntos_para_madurar
	Partida.composteras.avisar(celda)
	await _esperar(1)
	_ok(nodo.get_node("Sprite2D").frame == 2, "se ve lista")
	var datos: Dictionary = Partida.guardar()
	await _pulsar("interactuar")
	_ok(Partida.inventario.cantidad(&"compost") == 1, "3 cargas dan 1 compost")
	_ok(nodo.sim().esta_vacia(), "queda vacía")

	# --- Se guarda y se carga
	Partida.cargar(datos)
	await _esperar(1)
	_ok(Partida.composteras.en(celda) != null and Partida.composteras.en(celda).esta_lista(), "el lote se guarda")
	Partida.composteras.en(celda).sacar()

	# --- Vacía, el hacha la desarma
	_con(&"hacha")
	await _pulsar("usar_herramienta")
	await _esperar(2)
	_ok(Partida.inventario.cantidad(&"compostera") == 1, "el hacha la devuelve a la mochila")
	_ok(Partida.finca.colocado_en(celda) == &"" and Partida.composteras.en(celda) == null, "y se quita de la finca")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
