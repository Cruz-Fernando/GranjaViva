extends Node
## La misión del corral: Diana saca fique de la maleza, hace cercas con leña,
## arregla los 4 tramos caídos con E, el aviso cambia, al volver a la finca la
## cerca sigue arreglada y la abuela le regala a Lucero preñada.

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
	j._mover_zona()
	await _esperar(3)

func _finca() -> MapaFinca:
	return main.get_node("Mundo").get_child(0) as MapaFinca

func _tramos() -> Array:
	return _finca().get_node("Granja/CercaCorral").get_children().filter(
		func(n: Node) -> bool: return n is TramoCerca and not n.is_queued_for_deletion())

## Una casilla al lado del tramo donde Diana puede pararse (sin roca, arbusto ni cerca).
## Si los cuatro lados están tapados sirve una en diagonal: el tramo responde por cercanía.
func _al_lado(tramo: TramoCerca) -> Array:
	var finca := _finca()
	for paso in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var celda: Vector2i = tramo.celda() - paso
		var atlas := finca.objetos.get_cell_atlas_coords(celda)
		if atlas == Vector2i(-1, -1) or atlas == MapaFinca.MALEZA:
			return [celda, Vector2(paso)]
	return []

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	var finca := _finca()
	var aviso: Aviso = finca.get_node("Granja/AvisoCorral")
	_ok(_tramos().size() == 4, "el corral tiene 4 tramos de cerca caídos")
	_ok(aviso.texto.contains("4 tramos"), "el aviso dice cuántos faltan: " + aviso.texto)

	# --- Fique de la maleza de adentro del corral
	var maleza := Vector2i(-1, -1)
	for y in range(26, 34):
		for x in range(23, 36):
			if finca.objetos.get_cell_atlas_coords(Vector2i(x, y)) == MapaFinca.MALEZA \
					and finca.objetos.get_cell_source_id(Vector2i(x, y + 1)) == -1:
				maleza = Vector2i(x, y)
				break
		if maleza.x >= 0: break
	var fibra_antes := Partida.inventario.cantidad(&"fibra")
	await _pararse(maleza + Vector2i.DOWN, Vector2.UP)
	await _pulsar("interactuar")
	_ok(Partida.inventario.cantidad(&"fibra") == fibra_antes + 1, "con E en la maleza sale fibra de fique")
	Partida.inventario.agregar(&"fibra", 3)

	# --- Cercas de madera con leña
	Partida.inventario.agregar(&"lena", 4)
	var receta: RecetaData = null
	for r in Partida.recetas:
		if r.resultado == &"cerca": receta = r
	for i in 4:
		Partida.fabricar(receta)
	_ok(Partida.inventario.cantidad(&"cerca") == 8, "4 leñas hacen 8 cercas de madera")

	# --- Sin cercas en la mano, E solo explica
	var primero: TramoCerca = _tramos()[0]
	var lugar := _al_lado(primero)
	await _pararse(lugar[0], lugar[1])
	_ok(primero.get_node("Aviso").visible and primero.get_node("Aviso").text == "Cerca caída", "junto al tramo dice 'Cerca caída'")
	await _pulsar("interactuar")
	_ok(is_instance_valid(primero) and not CercaCorral.tramo_reparado(Gente.relaciones.banderas, primero.numero), "sin cercas en la mano no se arregla")

	# --- Con las cercas en la mano, uno por uno
	Partida.sostener(&"cerca")
	var cumplida := []
	EventBus.mision_cumplida.connect(func(id: StringName) -> void: cumplida.append(id))
	var arreglados := 0
	for tramo: TramoCerca in _tramos():
		var celda := tramo.celda()
		lugar = _al_lado(tramo)
		await _pararse(lugar[0], lugar[1])
		if arreglados == 0:
			_ok(tramo.get_node("Aviso").text == "E: arreglar la cerca", "con cercas en la mano: " + tramo.get_node("Aviso").text)
		await _pulsar("interactuar")
		arreglados += 1
		_ok(CercaCorral.reparados(Gente.relaciones.banderas) == arreglados, "tramo en %s arreglado (%d de 4)" % [celda, arreglados])
		_ok(finca.objetos.get_cell_source_id(celda) != -1 and Partida.finca.colocado_en(celda) == &"cerca", "  y ahí queda una cerca de verdad")
		if arreglados == 1:
			_ok(aviso.texto.contains("1 de 4"), "el aviso cuenta el avance: " + aviso.texto)
	_ok(Partida.inventario.cantidad(&"cerca") == 0 and Partida.inventario.cantidad(&"fibra") == fibra_antes, "se gastaron 8 cercas y 4 fibras")
	_ok(Gente.relaciones.banderas.has("corral_arreglado"), "con los 4 tramos queda la bandera corral_arreglado")
	_ok(cumplida == [&"cerca_corral"], "se cumple la misión cerca_corral una sola vez: %s" % [cumplida])
	_ok(aviso.texto.contains("abuela"), "el aviso manda a contarle a la abuela: " + aviso.texto)

	# --- Al volver a la finca sigue arreglada
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "Inicio")
	await _esperar(6)
	_ok(_finca() != finca and _tramos().is_empty(), "al volver a la finca no reaparecen los tramos caídos")
	_ok(_finca().objetos.get_cell_source_id(Vector2i(36, 29)) != -1, "y la cerca sigue puesta")

	# --- La abuela regala a Lucero (una sola vez)
	Gente.relaciones.banderas["prologo_visto"] = true
	var llegan := []
	EventBus.animal_llega.connect(func(especie: StringName, datos: Dictionary) -> void: llegan.append([especie, datos]))
	var dialogo: PanelContainer = main.get_node("HUD/Dialogo")
	EventBus.conversacion_pedida.emit(&"ines", null)
	await _esperar(2)
	_ok(Gente.relaciones.relacion(&"ines").escenas_vistas.has("ines_regala_lucero"), "la abuela abre la escena de Lucero")
	var vueltas := 0
	while dialogo.visible and vueltas < 40:
		await _pulsar("ranura_1" if dialogo._eligiendo else "interactuar")
		vueltas += 1
	_ok(not dialogo.visible, "la escena termina")
	_ok(llegan.size() == 1 and llegan[0][0] == &"vaca", "llega una vaca por EventBus.animal_llega")
	if llegan.size() == 1:
		var datos: Dictionary = llegan[0][1]
		_ok(datos.get("nombre") == "Lucero" and datos.get("raza") == "blanco_orejinegro" and datos.get("dias_prenez") is int,
			"Lucero, Blanco Orejinegro, preñada: %s" % [datos])
	_ok(Gente.relaciones.banderas.has("lucero_regalada"), "queda la bandera lucero_regalada")
	_ok(_finca().get_node("Granja/AvisoCorral").texto == "Corral de Lucero", "el aviso ya dice 'Corral de Lucero'")
	# Las dos mitades juntas: la escena de la abuela (historia) y el corral (gameplay).
	var lucero := Partida.animales.corral.vaca()
	_ok(lucero != null and lucero.nombre == "Lucero" and lucero.dias_prenez >= 0,
		"Lucero está en el corral y preñada")
	await _esperar(1)
	_ok(_finca().get_node("Granja/CorralAnimales").vaca() != null, "y se ve en el corral de la finca")
	TimeManager.dormir()
	await _esperar(2)
	EventBus.conversacion_pedida.emit(&"ines", null)
	await _esperar(2)
	var vistas: Dictionary = Gente.relaciones.relacion(&"ines").escenas_vistas
	while dialogo.visible and vueltas < 80:
		await _pulsar("ranura_1" if dialogo._eligiendo else "interactuar")
		vueltas += 1
	_ok(llegan.size() == 1, "al otro día no vuelve a regalarla")
	_ok(not vistas.has("ines_encargo_corral"), "y como la cerca ya estaba, no encarga lo que ya se hizo")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
