extends Node
## El panel de objetivos jugando: está en la zona libre de arriba a la derecha
## (x 502-636, y 66-176) aunque haya muchas cosas, muestra los objetivos de la
## historia y los encargos con lo que falta, avisa al cumplir uno y se pliega con O.

var fallos := 0
var main: Node
var hud: Node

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

func _tiene(textos: PackedStringArray, parte: String) -> bool:
	return Array(textos).any(func(t: String) -> bool: return t.contains(parte))

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	hud = main.get_node("HUD")
	var panel: PanelObjetivos = hud.get_node("Objetivos")
	Metas.encargos.cargar({})
	Metas.encargos.datos.probabilidad_pedido = 0.0
	# Una partida que empieza: todavía no ha visto a la abuela.
	Gente.relaciones.banderas.erase("prologo_visto")
	Metas.revisar_objetivos(false)
	await _esperar(3)

	_ok(panel.visible and not panel.plegado, "el panel de objetivos se ve")
	var caja := panel.get_global_rect()
	_ok(PanelObjetivos.ZONA.encloses(caja), "cabe en la zona libre de arriba a la derecha (%s)" % caja)
	_ok(_tiene(panel.textos(), "Visite a la abuela Inés"), "lo primero: visitar a la abuela")

	# Cumple el objetivo: aviso importante.
	Gente.relaciones.banderas["prologo_visto"] = true
	Metas.pedir_revision()
	await _esperar(3)
	_ok(hud.textos_en_fila().has("¡Objetivo cumplido! Ya saludó a la abuela Inés."), "avisa el objetivo cumplido")
	_ok(not _tiene(panel.textos(), "Visite a la abuela"), "y ya no está en el panel")

	# Un encargo aceptado se ve con lo que falta y los días.
	Metas.encargos.publicar(&"camila_pasto", Metas.hoy())
	await _esperar(2)
	_ok(_tiene(panel.textos(), "Piden: Dra. Camila"), "dice quién está pidiendo algo")
	Metas.aceptar_encargo(&"camila_pasto")
	Partida.inventario.agregar(&"pasto_corte", 4)
	await _esperar(2)
	_ok(_tiene(panel.textos(), "Pasto de corte 4/12 · quedan 3 días"), "el encargo con lo que falta: " + " | ".join(panel.textos()))

	# Con 3 encargos, pedidos y la historia no se sale de la zona: corta con "…".
	for id in [&"rosalba_huevos", &"efrain_lena"]:
		Metas.encargos.publicar(id, Metas.hoy())
		Metas.aceptar_encargo(id)
	Metas.encargos.publicar(&"aurelio_papa", Metas.hoy())
	await _esperar(12)
	var llena := panel.get_global_rect()
	_ok(PanelObjetivos.ZONA.encloses(llena), "lleno sigue en la zona (%s)" % llena)
	_ok(_tiene(panel.textos(), "Rosalba: Huevo 0/12"), "y se ven los encargos primero")
	caja = llena

	# O lo pliega y lo despliega.
	await _pulsar("objetivos")
	_ok(panel.plegado and panel.textos().size() == 1, "O lo pliega (solo el título)")
	_ok(panel.get_global_rect().size.y < caja.size.y, "plegado ocupa menos")
	await _pulsar("objetivos")
	_ok(not panel.plegado and panel.textos().size() > 2, "O lo vuelve a abrir")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
