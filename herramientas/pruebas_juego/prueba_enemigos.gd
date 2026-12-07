extends Node
## Los bichos en la finca: una rata muerde a Diana y huye de un azadonazo.

var fallos := 0

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _mapa(main: Node) -> Node:
	var mundo: Node = main.get_node("Mundo")
	return mundo.get_child(mundo.get_child_count() - 1)

func _ready() -> void:
	TimeManager.corriendo = false
	Partida.enemigos_activos = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var jugador: Jugador = main.get_node("Jugador")
	var enemigos: EnemigosEnMapa = _mapa(main).get_node("Enemigos")
	_ok(enemigos != null, "la finca tiene su nodo de bichos")

	# --- Una rata al lado de Diana la muerde
	jugador.mirando = Vector2.RIGHT
	var celda := jugador.celda_objetivo()
	var rata := enemigos.agregar(load("res://data/enemigos/rata.tres"), Vector2(celda * 16) + Vector2(8, 8))
	await _esperar(30)
	_ok(Partida.vida.actual == 4, "la rata mordió a Diana: le quedan %d corazones" % Partida.vida.actual)

	# --- Diana le pega con el azadón y sale corriendo
	Partida.elegir_ranura(Partida.inventario.buscar(&"azadon"))
	jugador.mirando = (rata.global_position - jugador.global_position).normalized()
	EventBus.accion_en_celda.emit(Vector2i((rata.global_position / 16.0).floor()), &"usar")
	_ok(rata.sim.estado == EnemigoSim.Estado.HUYE and rata.ahuyentado, "un azadonazo la ahuyenta")
	await get_tree().create_timer(rata.datos.segundos_huida + 0.3).timeout
	_ok(not is_instance_valid(rata), "huyó y desapareció")
	_ok(Partida.vida.actual == 4, "huyendo ya no muerde")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
