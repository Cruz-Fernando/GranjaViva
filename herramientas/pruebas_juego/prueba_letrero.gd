extends Node
## En la finca: Diana lee el letrero del mapa, el gallinero no la deja pasar
## y el corral avisa que la cerca está caída.

var fallos := 0
var main: Node
var j: Jugador
var mundo: Node
var hud: Node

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

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	hud = main.get_node("HUD")
	var mapa: PanelContainer = hud.get_node("MapaMundo")
	var finca := _mapa()
	_ok(finca.name == "Finca", "arranca en la finca")

	# --- El letrero junto al camino de la casa
	var letrero: Node2D = finca.get_node("Granja/LetreroMapa")
	_ok(not letrero.get_node("Aviso").visible, "desde Inicio no se ve el aviso del letrero")
	j.global_position = letrero.global_position + Vector2(0, 14)
	j.mirando = Vector2.UP
	await _esperar(3)
	_ok(letrero.get_node("Aviso").visible, "junto al letrero dice 'E: ver el mapa'")
	await _pulsar("interactuar")
	_ok(mapa.visible and get_tree().paused, "E abre el mapa y pausa el juego")
	await _esperar(2)
	var cajas: Array = mapa._lienzo.get_children()
	_ok(cajas.size() == 9, "el mapa tiene 9 zonas (%d)" % cajas.size())
	var aqui := ""
	for caja in cajas:
		var textos: Node = caja.get_child(0)
		if textos.get_child_count() == 3:
			aqui = textos.get_child(0).text
	_ok(aqui == "Finca La Esperanza", "'Usted está aquí' marca la finca: " + aqui)
	_ok(mapa._lista.get_child_count() == 9, "la lista tiene las 9 rutas")
	await _pulsar("pausa")
	_ok(not mapa.visible and not get_tree().paused, "Esc cierra el mapa")
	await _pulsar("interactuar")
	await _pulsar("interactuar")
	_ok(not mapa.visible and not get_tree().paused, "E también lo cierra")

	# --- El gallinero es sólido
	var gallinero: Node2D = finca.get_node("Granja/Gallinero")
	j.global_position = gallinero.global_position + Vector2(0, 24)
	await _esperar(2)
	Input.action_press("mover_arriba")
	await _esperar(40)
	Input.action_release("mover_arriba")
	_ok(j.global_position.y > gallinero.global_position.y, "Diana no atraviesa el gallinero (y=%d)" % j.global_position.y)

	# --- El corral avisa
	var aviso: Node2D = finca.get_node("Granja/AvisoCorral")
	j.global_position = aviso.global_position
	await _esperar(3)
	_ok(aviso.get_node("Texto").visible and aviso.texto.contains("tramos de cerca caídos"), "en la entrada del corral aparece el aviso: " + aviso.texto)
	_ok(finca.has_node("Puntos/corral") and finca.has_node("Puntos/gallinero_puerta"), "los puntos del corral y el gallinero existen")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().paused = false
	get_tree().quit(fallos)
