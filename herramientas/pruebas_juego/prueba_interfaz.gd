extends Node
## La interfaz jugando: el indicador de acción junto al cajón y en el campo, la barra
## con el ratón, la mochila (arrastrar, descripción) y que nada se salga de 640x360.
## Imprime "RECT nombre x y ancho alto" de cada parte para revisar la maqueta.

var fallos := 0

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

func _clic(control: Control) -> void:
	var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true
	control.gui_input.emit(ev)
	await _esperar(1)

func _rect(nombre: String, control: Control) -> Rect2:
	var r := control.get_global_rect()
	print("RECT %s %d %d %d %d" % [nombre, r.position.x, r.position.y, r.size.x, r.size.y])
	return r

func _ready() -> void:
	TimeManager.corriendo = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var j: Jugador = main.get_node("Jugador")
	var hud: Node = main.get_node("HUD")
	var finca: Node = main.get_node("Mundo").get_child(0)
	var pantalla := Rect2(Vector2.ZERO, Vector2(640, 360))
	var indicador: IndicadorAccion = hud.get_node("Indicador")

	# --- El HUD: cada parte en su sitio
	for nombre in ["Estado", "Reloj", "Barra", "Corazones"]:
		_ok(pantalla.encloses(_rect(nombre, hud.get_node(nombre))), "%s cabe en la pantalla" % nombre)
	_rect("Tira", hud.get_node("Ayuda/Tira"))
	_ok(hud.get_node("%TextoEnergia").text == "100", "la energía se lee en número: " + hud.get_node("%TextoEnergia").text)
	_ok(hud.get_node("%Hora").text == TimeManager.hora_texto(), "la hora en grande: " + hud.get_node("%Hora").text)

	# --- Junto al cajón: un solo aviso, el del indicador
	j.global_position = Vector2(296, 170)
	j.mirando = Vector2.UP
	await _esperar(4)
	var aviso_cajon: Label = finca.get_node("CajonEnvio/Aviso")
	_ok(aviso_cajon.visible and aviso_cajon.self_modulate.a == 0.0, "el cajón quiere avisar, pero su cartel no se ve")
	_ok(indicador.visible and indicador.texto_actual == aviso_cajon.text, "el indicador dice: " + indicador.texto_actual)
	_ok(indicador._tecla.text == "E", "con la tecla E en su cajita")
	_ok(pantalla.encloses(_rect("Indicador", indicador)), "el indicador cabe en la pantalla")
	var r_cajon := Rect2(aviso_cajon.get_global_transform_with_canvas().origin, aviso_cajon.size)
	_ok(absf(indicador.get_global_rect().get_center().x - r_cajon.get_center().x) < 2.0, "y sale donde salía el cartel del cajón")

	# --- En el campo con el azadón: dice qué hace C
	Partida.elegir_objeto(&"azadon")
	j.global_position = Vector2(22 * 16 + 8, 5 * 16 + 12)
	j.mirando = Vector2.DOWN
	await _esperar(4)
	_ok(indicador.visible and indicador.texto_actual == "C: Arar", "con el azadón frente a la tierra: " + indicador.texto_actual)
	Partida.elegir_objeto(&"semilla_maiz")
	await _esperar(2)
	_ok(indicador.texto_actual == "C: Sembrar", "con semillas: " + indicador.texto_actual)

	# --- La barra con el ratón
	var barra: Control = hud.get_node("Barra")
	await _clic(barra.get_child(2))
	_ok(Partida.ranura == 2, "un clic en la ranura 3 la elige")
	_ok(barra.get_child(2).position.y < barra.get_child(0).position.y, "la elegida sobresale")
	_ok(hud.ultimo_mensaje() == Partida.item_en_mano().nombre, "y sale el nombre encima: " + hud.ultimo_mensaje())
	await _clic(barra.get_node("BotonMochila"))
	var mochila: Control = hud.get_node("Mochila")
	_ok(mochila.visible and get_tree().paused, "el botón de la bolsa abre la mochila")
	_ok(not indicador.visible, "con una ventana abierta no sale el indicador")
	await _esperar(8)
	_ok(pantalla.encloses(_rect("Mochila", mochila)), "la mochila cabe en la pantalla")

	# --- La mochila: barra aparte, descripción al pasar y arrastrar
	_ok(mochila._espacios[0].get_parent() != mochila._espacios[Inventario.ESPACIOS_BARRA].get_parent(), "la barra va aparte del resto")
	_ok(mochila._espacios[0].get_node("Tecla").text == "1", "con su número de tecla")
	var i_papa := Partida.inventario.buscar(&"semilla_papa")
	mochila._al_entrar(i_papa)
	_ok(mochila._detalle_nombre.text.begins_with(Partida.item(&"semilla_papa").nombre) and mochila._detalle_texto.text.contains("días"), "al pasar el ratón: %s / %s" % [mochila._detalle_nombre.text, mochila._detalle_texto.text])
	mochila._al_salir(i_papa)
	var datos: Variant = mochila._arrastrar(Vector2.ZERO, i_papa)
	_ok(datos is Dictionary, "se puede arrastrar")
	_ok(mochila._puede_soltar(Vector2.ZERO, datos, 4), "y soltar en la ranura 5")
	mochila._soltar(Vector2.ZERO, datos, 4)
	_ok(Partida.inventario.id_en(4) == &"semilla_papa", "las semillas de papa quedan en la ranura 5")
	await _pulsar("inventario")
	_ok(not mochila.visible and not get_tree().paused, "I la cierra")

	# --- La ayuda de teclas
	var ayuda: AyudaTeclas = hud.get_node("Ayuda")
	await _pulsar("ayuda")
	_ok(ayuda.esta_abierta(), "H abre los controles")
	await _esperar(8)
	_ok(pantalla.encloses(_rect("AyudaPanel", hud.get_node("Ayuda/Panel"))), "el panel de controles cabe")
	await _pulsar("ayuda")
	_ok(not ayuda.esta_abierta(), "H los cierra")

	# --- La tienda (para la maqueta)
	EventBus.tienda_pedida.emit(&"aurelio")
	await _esperar(8)
	_ok(pantalla.encloses(_rect("Tienda", hud.get_node("Tienda"))), "la tienda cabe")
	await _pulsar("pausa")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().paused = false
	get_tree().quit(fallos)
