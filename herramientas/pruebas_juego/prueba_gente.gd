extends Node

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

## Sigue la conversación abierta hasta que se cierre, eligiendo la primera opción.
func _terminar(dialogo: Node) -> void:
	var vueltas := 0
	while dialogo.visible and vueltas < 40:
		await _pulsar("ranura_1" if dialogo._eligiendo else "interactuar")
		vueltas += 1

## Sigue con E hasta que aparezcan las respuestas de Diana (o se cierre).
func _hasta_elegir(dialogo: Node) -> void:
	var vueltas := 0
	while dialogo.visible and not dialogo._eligiendo and vueltas < 10:
		await _pulsar("interactuar")
		vueltas += 1

func _ir(ruta: String, llegada: String) -> void:
	EventBus.cambio_de_mapa_pedido.emit(ruta, llegada)
	await _esperar(6)

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	hud = main.get_node("HUD")
	var dialogo: PanelContainer = hud.get_node("Dialogo")
	_ok(Gente.datos.size() == 13, "se cargan los 13 vecinos")
	_ok(Gente.relaciones.corazones(&"ines") == 8, "la abuela empieza con 8 corazones")

	# --- Lunes 9:00: la abuela está en su casa del pueblo
	TimeManager.avanzar_minutos(180)
	_ok(Gente.lugar_actual(&"ines") == "casa_ines", "a las 9 la abuela está en su casa")
	await _ir("res://scenes/world/interiores/casa_ines.tscn", "Entrada")
	var gente: GenteEnMapa = _mapa().get_node("Gente")
	_ok(gente.vecinos().has(&"ines"), "la abuela aparece en su casa")
	var ines: Vecino = gente.vecinos().get(&"ines")
	j.global_position = ines.global_position + Vector2(0, 20)
	j.mirando = Vector2.UP
	await _esperar(3)
	_ok(ines.get_node("Aviso").visible and ines.get_node("Aviso").text.contains("Abuela Inés"), "junto a ella dice 'E: hablar con Abuela Inés'")

	# --- Primera conversación: la escena de la llegada
	await _pulsar("interactuar")
	_ok(dialogo.visible and get_tree().paused, "E abre la caja de diálogo y pausa")
	_ok(dialogo._nombre.text == "Abuela Inés", "habla la abuela: " + dialogo._nombre.text)
	_ok(dialogo._texto.text.begins_with("¡Diana!"), "la escena de llegada cambia {diana}: " + dialogo._texto.text.left(40))
	var vueltas := 0
	while not dialogo._eligiendo and vueltas < 20:
		await _pulsar("interactuar")
		await _pulsar("interactuar")
		vueltas += 1
	_ok(dialogo._eligiendo and dialogo._opciones.get_child_count() == 2, "al final hay 2 opciones")
	await _pulsar("ranura_1")
	_ok(Gente.relaciones.banderas.has("prologo_visto"), "elegir la opción pone la bandera prologo_visto")
	_ok(Gente.relaciones.relacion(&"ines").carino == 80 + 2 + 5, "cariño: 80 + 2 por hablar + 5 de la escena = %d" % Gente.relaciones.relacion(&"ines").carino)
	_ok(not dialogo._eligiendo, "en las escenas no aparece el menú de 3 respuestas, solo sus opciones")
	await _pulsar("interactuar"); await _pulsar("interactuar")
	await _terminar(dialogo)
	_ok(not dialogo.visible and not get_tree().paused, "la caja se cierra y el juego sigue")

	# --- Segunda vez: una sola escena al día, así que "¿otra vez por aquí?", otro tema y Diana responde
	await _pulsar("interactuar")
	_ok(not Gente.relaciones.relacion(&"ines").escenas_vistas.has("ines_receta_perdida"), "la receta perdida espera a mañana")
	_ok(Gente.relaciones.relacion(&"ines").ultimas_lineas.any(func(l: String) -> bool: return l.contains("reencuentro")),
		"como ya se vieron hoy, saluda con un reencuentro: " + dialogo._texto.text.left(50))
	await _hasta_elegir(dialogo)
	_ok(dialogo._eligiendo and dialogo._opciones.get_child_count() == 3, "después de la charla hay 3 respuestas")
	var primeras: Array = dialogo._opciones.get_meta("datos")
	_ok(primeras[0]["tono"] == "amable" and primeras[1]["tono"] != "amable", "una amable y otra de otro tono: " + primeras[1]["texto"])
	_ok(primeras[2]["accion"] == "adios", "la tercera es despedirse: " + primeras[2]["texto"])
	await _pulsar("ranura_1")
	_ok(Gente.relaciones.relacion(&"ines").carino == 88, "responder amable suma 1 (%d)" % Gente.relaciones.relacion(&"ines").carino)
	await _pulsar("interactuar"); await _pulsar("interactuar")
	_ok(dialogo.visible and dialogo._nombre.text == "Abuela Inés", "la abuela le contesta: " + dialogo._texto.text.left(50))
	await _hasta_elegir(dialogo)
	_ok(dialogo._eligiendo, "y sigue con otro tema, con respuestas nuevas")
	var segundas: Array = dialogo._opciones.get_meta("datos")
	_ok(segundas[0]["texto"] != primeras[0]["texto"], "Diana no repite lo que ya dijo: " + segundas[0]["texto"])
	await _pulsar("ranura_1")
	_ok(Gente.relaciones.relacion(&"ines").carino == 88, "ser amable otra vez el mismo día ya no suma")
	await _hasta_elegir(dialogo)
	await _pulsar("ranura_3")
	for i in 4:
		if dialogo.visible: await _pulsar("interactuar")
	_ok(not dialogo.visible and not get_tree().paused, "'despedirse' termina la conversación")
	# Una charla larga se cierra sola
	await _pulsar("interactuar")
	for i in 12:
		await _pulsar("ranura_2" if dialogo._eligiendo else "interactuar")
	await _terminar(dialogo)
	_ok(not dialogo.visible, "si la charla se alarga, el vecino la cierra")
	var carino_antes := Gente.relaciones.relacion(&"ines").carino

	# --- Regalo: hierbabuena (la ama)
	Partida.inventario.agregar(&"hierbabuena", 2)
	Partida.sostener(&"hierbabuena")
	await _esperar(2)
	_ok(ines.get_node("Aviso").text == "E: regalar hierbabuena", "con hierbabuena en la mano: " + ines.get_node("Aviso").text)
	await _pulsar("interactuar")
	_ok(dialogo._texto.text.contains("Esto sí es un regalo") or dialogo._texto.text.contains("Café"), "le encanta: " + dialogo._texto.text.left(50))
	_ok(Partida.inventario.cantidad(&"hierbabuena") == 1, "se gasta una hierbabuena")
	_ok(Gente.relaciones.relacion(&"ines").carino == carino_antes + 8, "+8 de cariño (%d)" % Gente.relaciones.relacion(&"ines").carino)
	await _terminar(dialogo)
	await _pulsar("interactuar")
	_ok(dialogo._texto.text.begins_with("Ya me dio algo hoy"), "un solo regalo al día")
	await _terminar(dialogo)
	await _pulsar("ranura_1")
	_ok(Partida.sostenido == &"" and Partida.item_en_mano().id == &"azadon", "una tecla de número vuelve a la barra")

	# --- 11:30 en la plaza del pueblo: la abuela está en la banca de la ceiba
	TimeManager.avanzar_minutos(150)
	await _ir("res://scenes/world/pueblo.tscn", "SalidaCasaInes")
	gente = _mapa().get_node("Gente")
	_ok(gente.vecinos().has(&"ines"), "a las 11:30 la abuela está en la plaza")
	_ok(not gente.vecinos().has(&"camila"), "Camila está en el puesto de salud, no en la plaza")

	# --- Camila en el puesto de salud: no tiene escena todavía, saluda
	await _ir("res://scenes/world/interiores/puesto_salud.tscn", "Entrada")
	var camila: Vecino = _mapa().get_node("Gente").vecinos().get(&"camila")
	_ok(camila != null, "Camila está en el puesto de salud")
	if camila:
		j.global_position = camila.global_position + Vector2(0, 20); j.mirando = Vector2.UP
		await _esperar(3)
		await _pulsar("interactuar")
		_ok(dialogo.visible and dialogo._nombre.text.contains("Camila"), "Camila saluda: " + dialogo._texto.text.left(50))
		await _terminar(dialogo)

	# --- Un vecino sin archivo de diálogo dice frases genéricas
	TimeManager.avanzar_minutos(60)
	_ok(Gente.decir(&"julian", "saludo") != "", "Julián (sin diálogos todavía) saluda con una frase genérica")

	# --- Al pasar la hora se van
	TimeManager.avanzar_minutos(8 * 60)
	await _esperar(2)
	_ok(not _mapa().get_node("Gente").vecinos().has(&"camila"), "a las 21 Camila ya no está")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().paused = false
	get_tree().quit(fallos)
