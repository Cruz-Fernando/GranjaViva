extends Node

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

func _mapa() -> Node:
	return mundo.get_child(mundo.get_child_count() - 1)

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

func _con(id: StringName) -> void:
	Partida.elegir_ranura(Partida.inventario.buscar(id))

func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	var hud: Node = main.get_node("HUD")
	var finca: MapaFinca = _mapa()
	_ok(finca is MapaFinca, "la finca carga con su script")
	_ok(j.global_position == Vector2(232, 200), "Diana aparece frente a la casa")
	_ok(hud.get_node("%Dinero").text == "500 Dz", "el HUD muestra 500 Dz")
	_ok(hud.get_node("Barra").get_child_count() == 12, "barra de 12 ranuras")

	# --- Arar donde sea
	_con(&"azadon")
	await _pararse(Vector2i(18, 12), Vector2.RIGHT)
	await _pulsar("usar_herramienta")
	_ok(Partida.cultivos.esta_arada(Vector2i(19, 12)), "ara en pasto fuera del lote")
	await _pararse(Vector2i(14, 12), Vector2.UP)
	await _pulsar("usar_herramienta")
	await _pararse(Vector2i(12, 10), Vector2.UP)
	await _pulsar("usar_herramienta")
	_ok(not Partida.cultivos.esta_arada(Vector2i(12, 9)), "no ara debajo de la casa")
	# agua
	var celda_agua := Vector2i(-1, -1)
	for x in range(1, 20):
		var a := finca.suelo.get_cell_atlas_coords(Vector2i(x, 12))
		if a.y == 2 or a.y == 3: celda_agua = Vector2i(x, 12)
	await _pararse(celda_agua + Vector2i(1, 0), Vector2.LEFT)
	await _pulsar("usar_herramienta")
	_ok(not Partida.cultivos.esta_arada(celda_agua), "no ara en el agua (%s)" % celda_agua)

	# --- Talar un árbol del claro
	var arbol: Arbol = null
	for a in finca.get_node("Arboles").get_children():
		if a.position == Vector2(500, 300): arbol = a
	_ok(arbol != null and arbol.talable, "hay un árbol talable en el claro")
	var nombre_arbol := arbol.name
	_con(&"hacha")
	await _pararse(Vector2i(31, 19), Vector2.UP)
	var energia_antes := Partida.energia.actual
	for i in 4:
		await _pulsar("usar_herramienta")
	_ok(not is_instance_valid(arbol), "con 4 hachazos el árbol cae")
	_ok(Partida.inventario.cantidad(&"lena") == 5, "da 5 de leña")
	_ok(Partida.energia.actual == energia_antes - 8, "cada hachazo gasta 2 de energía")

	# Un árbol del borde no se tala
	var del_borde: Arbol = null
	for a in finca.get_node("Arboles").get_children():
		if not a.talable: del_borde = a; break
	_ok(del_borde != null, "los árboles del borde existen y no son talables")

	# --- Fabricar y construir cercas
	var receta_cerca: RecetaData = null
	for r in Partida.recetas:
		if r.resultado == &"cerca": receta_cerca = r
	Partida.fabricar(receta_cerca)
	_ok(Partida.inventario.cantidad(&"cerca") == 2 and Partida.inventario.cantidad(&"lena") == 4, "1 leña hace 2 cercas")
	_con(&"cerca")
	await _pararse(Vector2i(20, 14), Vector2.DOWN)
	await _pulsar("usar_herramienta")
	await _pararse(Vector2i(21, 14), Vector2.DOWN)
	await _pulsar("usar_herramienta")
	var c1 := finca.objetos.get_cell_atlas_coords(Vector2i(20, 15))
	var c2 := finca.objetos.get_cell_atlas_coords(Vector2i(21, 15))
	_ok(c1 == Vector2i(2, 7) and c2 == Vector2i(0, 8), "las dos cercas se unen solas (%s %s)" % [c1, c2])
	_ok(Partida.finca.colocado_en(Vector2i(20, 15)) == &"cerca", "la cerca queda guardada")
	# La cerca bloquea el paso
	await _pararse(Vector2i(20, 13), Vector2.DOWN)
	Input.action_press("mover_abajo"); await _esperar(30); Input.action_release("mover_abajo")
	_ok(j.global_position.y < 15 * 16 + 1, "la cerca no deja pasar (y=%s)" % j.global_position.y)
	# Quitar con el hacha
	_con(&"hacha")
	await _pararse(Vector2i(21, 14), Vector2.DOWN)
	await _pulsar("usar_herramienta")
	_ok(finca.objetos.get_cell_source_id(Vector2i(21, 15)) == -1, "el hacha quita la cerca")
	_ok(finca.objetos.get_cell_atlas_coords(Vector2i(20, 15)) == Vector2i(0, 7), "la vecina queda suelta")
	_ok(Partida.inventario.cantidad(&"cerca") == 1, "la cerca vuelve a la mochila")

	# --- Portón
	var receta_porton: RecetaData = null
	for r in Partida.recetas:
		if r.resultado == &"porton": receta_porton = r
	_ok(Partida.fabricar(receta_porton), "4 leñas hacen un portón")
	_con(&"porton")
	await _pararse(Vector2i(26, 14), Vector2.DOWN)
	await _pulsar("usar_herramienta")
	var porton: Porton = finca.construido.get_child(0) if finca.construido.get_child_count() > 0 else null
	_ok(porton != null, "el portón se construye")
	await _pulsar("interactuar")
	_ok(porton.abierto, "con E se abre")
	await _pulsar("interactuar")
	_ok(not porton.abierto, "y se cierra")

	# --- Piedras y camino de piedra
	_con(&"pico")
	await _pararse(Vector2i(33, 7), Vector2.UP)
	_ok(finca.objetos.get_cell_atlas_coords(Vector2i(33, 6)) == MapaFinca.ROCA, "hay una piedra")
	await _pulsar("usar_herramienta")
	_ok(finca.objetos.get_cell_source_id(Vector2i(33, 6)) != -1, "la piedra aguanta el primer golpe")
	await _pulsar("usar_herramienta")
	_ok(finca.objetos.get_cell_source_id(Vector2i(33, 6)) == -1 and Partida.inventario.cantidad(&"piedra") == 2, "con dos golpes da 2 piedras")
	for r in Partida.recetas:
		if r.resultado == &"camino_piedra": Partida.fabricar(r)
	_con(&"camino_piedra")
	await _pulsar("usar_herramienta")
	_ok(finca.pisos.get_cell_atlas_coords(Vector2i(33, 6)) == MapaFinca.CAMINO_PIEDRA, "se pone camino de piedra donde estaba la piedra")

	# --- Maleza a mano y desarar con el pico
	await _pararse(Vector2i(27, 15), Vector2.UP)
	await _pulsar("interactuar")
	_ok(finca.objetos.get_cell_source_id(Vector2i(27, 14)) == -1 and Partida.inventario.cantidad(&"fibra") >= 1, "con E se arranca maleza")
	_con(&"pico")
	await _pararse(Vector2i(18, 12), Vector2.RIGHT)
	await _pulsar("usar_herramienta")
	_ok(not Partida.cultivos.esta_arada(Vector2i(19, 12)), "el pico desara la tierra vacía")

	# --- Todo sigue igual al volver de la casa
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/casa_abuela.tscn", "Entrada")
	await _esperar(3)
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "SalidaCasa")
	await _esperar(3)
	finca = _mapa()
	_ok(finca.get_node_or_null("Arboles/" + nombre_arbol) == null, "el árbol talado sigue talado")
	_ok(finca.objetos.get_cell_atlas_coords(Vector2i(20, 15)) == Vector2i(0, 7), "la cerca construida sigue ahí")
	_ok(finca.objetos.get_cell_source_id(Vector2i(21, 15)) == -1, "la cerca quitada sigue quitada")
	_ok(finca.construido.get_child_count() == 1, "el portón sigue ahí")
	_ok(finca.objetos.get_cell_source_id(Vector2i(27, 14)) == -1, "la maleza quitada sigue quitada")
	_ok(finca.pisos.get_cell_atlas_coords(Vector2i(33, 6)) == MapaFinca.CAMINO_PIEDRA, "el camino de piedra sigue ahí")

	# --- Terreno por comprar
	var cafetal: TerrenoBloqueado = finca.get_node("Terrenos/CafetalViejo")
	await _pararse(Vector2i(39, 10), Vector2.RIGHT)
	_ok(cafetal.get_node("Letrero/Aviso").visible, "junto al letrero aparece el precio: " + cafetal.get_node("Letrero/Aviso").text)
	await _pulsar("interactuar")
	_ok(is_instance_valid(cafetal) and hud.get_node("%Mensaje").text.begins_with("Faltan"), "sin plata avisa: " + hud.get_node("%Mensaje").text)
	Partida.ganar_dinero(600)
	await _pulsar("interactuar")
	await _esperar(2)
	_ok(not is_instance_valid(cafetal), "con 1.000 Dz se compra el cafetal")
	_ok(Partida.dinero == 100 and hud.get_node("%Dinero").text == "100 Dz", "se cobran 1.000 Dz")
	j.global_position = Vector2(39 * 16 + 8, 10 * 16 + 12)
	Input.action_press("mover_derecha"); await _esperar(40); Input.action_release("mover_derecha")
	_ok(j.global_position.x > 41 * 16, "ahora se puede entrar al cafetal (x=%s)" % j.global_position.x)

	# --- Salida a la vereda
	await _pararse(Vector2i(60, 20), Vector2.RIGHT)
	Input.action_press("mover_derecha"); await _esperar(30); Input.action_release("mover_derecha")
	await _esperar(2)
	_ok(_mapa().scene_file_path == "res://scenes/world/vereda.tscn", "la salida al este lleva a la vereda (%s)" % _mapa().scene_file_path)
	_ok(j.global_position.distance_to(_mapa().get_node("Llegadas/DesdeFinca").global_position) < 40, "Diana llega a la vereda por el lado de la finca")
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "DesdeVereda")
	await _esperar(6)
	_ok(_mapa().name == "Finca", "y se puede volver a la finca")

	# --- Mochila
	await _pulsar("inventario")
	_ok(hud.get_node("Mochila").visible and get_tree().paused, "I abre la mochila y pausa")
	get_tree().paused = false
	hud.get_node("Mochila").alternar()
	hud.get_node("Mochila").hide(); get_tree().paused = false

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
