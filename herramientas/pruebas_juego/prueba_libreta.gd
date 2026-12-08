extends Node
## La libreta de campo: con L se abre y pausa el juego; las cuatro pestañas
## muestran los animales (con su registro), la huerta, los vecinos conocidos y
## las notas; L o Esc la cierran. Con la mochila abierta, L no hace nada.

## Cuadros de física que se espera a que termine la animación de cerrar (0,18 s).
const CERRAR := 20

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

func _tecla(tecla: Key) -> void:
	var ev := InputEventKey.new(); ev.physical_keycode = tecla; ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(2)
	var suelta := InputEventKey.new(); suelta.physical_keycode = tecla; suelta.pressed = false
	Input.parse_input_event(suelta)
	await _esperar(1)

## Lo que se escribe en las dos páginas cabe a lo ancho (192 px de texto).
func _cabe(libreta: Control, pestana: String) -> void:
	var ancho := maxf(libreta._izquierda.get_combined_minimum_size().x, libreta._derecha.get_combined_minimum_size().x)
	_ok(ancho <= libreta.ANCHO_TEXTO, "%s: el texto cabe en la página (%d px)" % [pestana, ancho])

## Todo el texto de una página, para buscar en él.
func _texto(nodo: Node) -> String:
	var texto := ""
	for hijo in nodo.get_children():
		if hijo is Label:
			texto += hijo.text + "\n"
		texto += _texto(hijo)
	return texto

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	hud = main.get_node("HUD")
	var libreta: Control = hud.get_node("Libreta")

	# Llegan Lucero y una gallina, y pasan dos noches con comida y agua.
	EventBus.animal_llega.emit(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7})
	EventBus.animal_llega.emit(&"gallina", {})
	var animales := Partida.animales
	for noche in 2:
		animales.corral.echar_alimento(Partida.item(&"pasto_corte"), 20)
		animales.corral.llenar_bebedero()
		animales.gallinero.echar_alimento(Partida.item(&"maiz"), 5)
		animales.gallinero.llenar_bebedero()
		animales.nuevo_dia()
		animales.anotar_noche(TimeManager.fecha.dia_total() - 1 + noche)
	_ok(animales.corral.vaca().registro.size() == 2, "Lucero tiene 2 noches en el registro")

	# Un regalo a la abuela para la página de vecinos.
	Gente.relaciones.regalar(&"ines", &"hierbabuena", "ama")

	await _pulsar("libreta")
	_ok(libreta.visible and get_tree().paused, "L abre la libreta y pausa el juego")
	var izquierda: String = _texto(libreta._izquierda)
	var derecha: String = _texto(libreta._derecha)
	_ok(izquierda.contains("Lucero"), "la lista de animales tiene a Lucero")
	_ok(derecha.contains("Nutrición") and derecha.contains("Condición corporal"), "la ficha muestra los factores y la condición")
	_ok(derecha.contains("Preñada"), "la ficha dice que Lucero está preñada")
	_ok(derecha.contains("Mes:"), "la ficha resume el registro de leche")
	await _esperar(1)
	_cabe(libreta, "animales")

	await _pulsar("mover_abajo")
	_ok(libreta.elegido[0] == 1 and _texto(libreta._derecha).contains("huevo"), "↓ elige la gallina y su ficha habla de huevos")

	await _tecla(KEY_E)
	_ok(libreta.pestana == 1, "E pasa a la pestaña de cultivos")
	_ok(_texto(libreta._izquierda).contains("Cultivos"), "la página de cultivos se llena")
	_cabe(libreta, "cultivos")
	# Sin tierra arada no hay mapa de la huerta: no puede quedar un nodo suelto cada vez
	var sueltos := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for vez in 3:
		libreta.actualizar()
		await _esperar(1)
	var ahora := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(ahora == sueltos, "la página de cultivos sin tierra arada no deja nodos sueltos (%d -> %d)" % [sueltos, ahora])
	await _tecla(KEY_E)
	_ok(libreta.pestana == 2, "E pasa a la pestaña de vecinos")
	_ok(_texto(libreta._izquierda).contains("Abuela Inés"), "la abuela sale entre los vecinos conocidos")
	_ok(_texto(libreta._derecha).contains("Hierbabuena"), "su ficha recuerda que le encanta la hierbabuena")
	_cabe(libreta, "vecinos")
	await _tecla(KEY_E)
	_ok(libreta.pestana == 3, "E pasa a las notas de la abuela")
	await _tecla(KEY_E)
	_ok(libreta.pestana == 0, "después de las notas vuelve a animales")
	await _tecla(KEY_Q)
	_ok(libreta.pestana == 3, "Q va hacia atrás")

	await _pulsar("libreta")
	_ok(not get_tree().paused, "L la cierra y el juego sigue de una vez")
	_ok(libreta.visible, "mientras se cierra todavía se ve la animación")
	await _esperar(CERRAR)
	_ok(not libreta.visible, "después de la animación ya no se ve")
	await _pulsar("libreta")
	_ok(libreta.visible and get_tree().paused, "L la vuelve a abrir")
	await _pulsar("pausa")
	await _esperar(CERRAR)
	_ok(not libreta.visible and not get_tree().paused, "Esc también la cierra")

	# Mientras se cierra, L la vuelve a abrir.
	await _pulsar("libreta")
	await _pulsar("libreta")
	await _pulsar("libreta")
	_ok(libreta.visible and get_tree().paused, "L durante el cierre la abre otra vez")
	await _esperar(CERRAR)
	_ok(libreta._libro.visible and libreta._derecha.is_visible_in_tree(), "al terminar de abrir se ven el libro y las páginas")
	await _pulsar("libreta")
	await _esperar(CERRAR)

	var mochila: Control = hud.get_node("Mochila")
	await _pulsar("inventario")
	_ok(mochila.visible, "la mochila se abre")
	await _pulsar("libreta")
	_ok(not libreta.visible, "con la mochila abierta, L no abre la libreta")
	await _pulsar("inventario")
	_ok(not mochila.visible and not get_tree().paused, "la mochila se cierra y el juego sigue")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
