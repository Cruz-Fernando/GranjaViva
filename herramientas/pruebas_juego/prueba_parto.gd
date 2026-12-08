extends Node
## Lucero pare a Aurora en la noche; al amanecer Diana le da el calostro.

var fallos := 0

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _texto(nodo: Node) -> String:
	var texto := ""
	for hijo in nodo.get_children():
		if hijo is Label:
			texto += hijo.text + "\n"
		texto += _texto(hijo)
	return texto

func _pulsar(accion: String) -> void:
	var ev := InputEventAction.new(); ev.action = accion; ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(2)
	var suelta := InputEventAction.new(); suelta.action = accion; suelta.pressed = false
	Input.parse_input_event(suelta)
	await _esperar(1)

func _ready() -> void:
	TimeManager.corriendo = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var finca: Node = main.get_node("Mundo").get_child(0)
	var dibujo: Node = finca.get_node("Granja/CorralAnimales")
	var j: Jugador = main.get_node("Jugador")
	var corral := Partida.animales.corral

	EventBus.animal_llega.emit(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 27})
	await _esperar(2)
	var lucero := corral.vaca()
	_ok(lucero != null and lucero.dias_prenez == 27, "llega Lucero a un día del parto")
	corral.echar_alimento(Partida.item(&"pasto_corte"), 9)
	corral.llenar_bebedero()

	TimeManager.dormir()
	await _esperar(3)
	_ok(corral.crias().size() == 1 and corral.crias()[0].nombre == "Aurora", "en la noche nació Aurora")
	_ok(" | ".join(main.get_node("HUD").textos_en_fila()).contains("Aurora"), "el HUD lo cuenta: " + " | ".join(main.get_node("HUD").textos_en_fila()))
	_ok(Gente.relaciones.banderas.get("primer_parto", false), "queda la bandera primer_parto")
	_ok(dibujo.cria() != null and dibujo.vaca() != null, "se ven Lucero y Aurora en el corral")

	# --- E en Lucero: el calostro va para Aurora, no a la mochila
	var vaca: Vaca = dibujo.vaca()
	vaca.set_physics_process(false)
	j.global_position = vaca.global_position + Vector2(0, 14)
	j.mirando = Vector2.UP
	await _esperar(4)
	_ok(vaca.get_node("Aviso").text.contains("calostro"), "el aviso dice: " + vaca.get_node("Aviso").text)
	var leche_antes := Partida.inventario.cantidad(corral.objeto_leche())
	await _pulsar("interactuar")
	_ok(corral.crias()[0].tomo_calostro, "Aurora tomó el calostro")
	_ok(Partida.inventario.cantidad(corral.objeto_leche()) == leche_antes, "no llegó leche a la mochila")

	# --- La ficha de Aurora en la libreta: es cría, a ella no se la ordeña
	var libreta: Control = main.get_node("HUD/Libreta")
	libreta.abrir()
	await _esperar(2)
	var animales := Partida.animales.todos()
	libreta.elegir(animales.find(corral.crias()[0]))
	await _esperar(2)
	var ficha := _texto(libreta._derecha)
	_ok(ficha.contains("Aurora"), "la libreta muestra la ficha de Aurora")
	_ok(not ficha.contains("ordeñ"), "la ficha de Aurora no habla de ordeñarla")
	_ok(ficha.contains("Hija de Lucero · Nació anoche"), "dice de quién es hija y que nació anoche: " + ficha.left(80))
	_ok(ficha.contains("Tomó el calostro"), "dice que tomó el calostro")
	_ok(ficha.contains("Toma leche de Lucero: le quedan"), "y cuántos días de lactancia le quedan")
	_ok(ficha.contains("Salud:") and ficha.contains("Bienestar:"), "salud y bienestar en palabras")
	_ok(not ficha.contains("Ración") and not ficha.contains("Leche, últimas"), "sin ración del pesebre ni gráfica de leche")
	_ok(not ficha.contains("Potencial"), "sin potencial de la raza")
	libreta.elegir(animales.find(lucero))
	await _esperar(2)
	_ok(_texto(libreta._derecha).contains("ordeñada hoy"), "la de Lucero sí dice que ya se ordeñó")
	libreta.cerrar()
	await _esperar(10)

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
