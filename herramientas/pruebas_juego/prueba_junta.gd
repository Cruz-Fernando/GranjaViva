extends Node
## El Tablero de la Junta jugando: en la casa comunal Diana lee el tablero
## (cerrado hasta que Efraín se lo explica), aporta leña, fibra, piedra y
## Duraznos al puente colgante, la Junta lo termina, y la puerta del bosque que
## antes no la dejaba pasar ahora sí.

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

func _tiene(textos: PackedStringArray, parte: String) -> bool:
	return Array(textos).any(func(t: String) -> bool: return t.contains(parte))

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	hud = main.get_node("HUD")
	var ventana: VentanaTablero = hud.get_node("Tablero")
	Metas.encargos.datos.probabilidad_pedido = 0.0
	Metas.cargar({})
	Gente.relaciones.banderas.erase("tablero_junta_abierto")
	Gente.relaciones.banderas.erase("proyecto_puente_colgante_hecho")

	# --- La puerta del bosque está cerrada
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "Inicio")
	await _esperar(5)
	j.global_position = _mapa().get_node("SalidaBosque").global_position + Vector2(0, 4)
	await _esperar(6)
	_ok(_mapa().scene_file_path.ends_with("finca.tscn"), "sin el puente no se puede subir al bosque")
	_ok(_tiene(hud.textos_en_fila(), "puente colgante"), "el HUD dice por qué")

	# --- El tablero de la casa comunal
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/interiores/casa_comunal.tscn", "Entrada")
	await _esperar(5)
	var tablero: TableroAnuncios = _mapa().get_node("Muebles/Tablero")
	_ok(tablero != null and tablero.tipo == &"junta", "en la casa comunal está el tablero de la Junta")
	j.global_position = Vector2(144, 60)
	await _esperar(4)
	_ok(tablero.get_node("Aviso").visible, "frente al corcho dice 'E: leer el tablero de la Junta'")
	await _pulsar("interactuar")
	_ok(ventana.visible and ventana.tipo == &"junta", "E abre el tablero de la Junta")
	_ok(_tiene(ventana.textos(), "Don Efraín se lo tiene que explicar"), "cerrado hasta que Efraín lo explica")
	await _pulsar("pausa")

	# --- Efraín ya lo explicó: Diana aporta
	Gente.relaciones.banderas["tablero_junta_abierto"] = true
	Partida.dinero = 400
	Partida.inventario.agregar(&"lena", 35)
	Partida.inventario.agregar(&"fibra", 20)
	Partida.inventario.agregar(&"piedra", 10)
	await _pulsar("interactuar")
	_ok(ventana.visible, "se vuelve a abrir")
	var textos := ventana.textos()
	_ok(_tiene(textos, "El puente colgante · 0 %"), "el proyecto del puente: " + textos[0])
	_ok(_tiene(textos, "Leña: 0/30 · lleva 35"), "pide leña y dice cuánta lleva")
	_ok(_tiene(textos, "Después: Arreglar el camino real, La Reserva del nacimiento, La antena de Fernando."), "los demás esperan")
	_ok(ventana.elegir("Leña"), "elige la leña")
	await _pulsar("interactuar")
	_ok(Partida.inventario.cantidad(&"lena") == 5, "aporta 30 de leña y se queda con 5")
	_ok(_tiene(ventana.textos(), "Leña: 30/30"), "el tablero lo anota")
	for objeto in ["Fibra", "Piedra"]:
		ventana.elegir(objeto)
		await _pulsar("interactuar")
	ventana.elegir("Duraznos")
	for i in 4:
		await _pulsar("interactuar")
	_ok(Partida.dinero == 200, "aporta 200 Dz de a 50 (%d)" % Partida.dinero)
	_ok(_tiene(ventana.textos(), "El puente colgante · 9"), "va en más del 90 %")
	var panel: PanelObjetivos = hud.get_node("Objetivos")
	_ok(_tiene(panel.textos(), "El puente colgante: 9"), "el panel muestra cuánto va el puente")
	ventana.elegir("Duraznos")
	await _pulsar("interactuar")
	_ok(Metas.junta.esta_hecho(&"puente_colgante"), "con los últimos 50 Dz la Junta termina el puente")
	_ok(hud.textos_en_fila().has("¡La Junta terminó el puente colgante! Ya se puede subir al bosque de niebla."), "aviso importante del proyecto")
	_ok(_tiene(ventana.textos(), "Arreglar el camino real") and _tiene(ventana.textos(), "Terminados: El puente colgante."), "salen los proyectos que siguen")
	await _pulsar("pausa")
	_ok(not ventana.visible and not get_tree().paused, "Esc cierra el tablero")

	# --- Ahora sí se sube al bosque
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "Inicio")
	await _esperar(5)
	j.global_position = _mapa().get_node("SalidaBosque").global_position + Vector2(0, 4)
	await _esperar(8)
	_ok(_mapa().scene_file_path.ends_with("bosque_niebla.tscn"), "con el puente hecho se llega al bosque de niebla")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
