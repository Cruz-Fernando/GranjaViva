extends Node
## Los encargos de los vecinos jugando: Rosalba pide una docena de huevos al
## hablarle, Diana acepta, la radio y el tablero de la tienda anuncian otro
## pedido, Diana lo acepta en el tablero, entrega los huevos hablando con Rosalba
## (cobra y sube el cariño) y deja vencer el otro (Efraín se lo reclama).

var fallos := 0
var main: Node
var j: Jugador
var mundo: Node
var hud: Node
var dialogo: PanelContainer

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

## Avanza la charla hasta que salgan las opciones (o se cierre).
func _hasta_opciones() -> void:
	var vueltas := 0
	while dialogo.visible and not dialogo._eligiendo and vueltas < 20:
		await _pulsar("interactuar")
		vueltas += 1

## Sigue la conversación hasta que se cierre, eligiendo la primera opción.
func _terminar() -> void:
	var vueltas := 0
	while dialogo.visible and vueltas < 40:
		await _pulsar("ranura_1" if dialogo._eligiendo else "interactuar")
		vueltas += 1

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	hud = main.get_node("HUD")
	dialogo = hud.get_node("Dialogo")
	var tablero: VentanaTablero = hud.get_node("Tablero")
	# Diana ya conoce a Rosalba, a Efraín y a Aurelio, ya tiene gallinas y ya vio
	# la escena del primer encargo (así no sale la de la historia).
	for bandera in ["prologo_visto", "rosalba_conocida", "primera_gallina", "efrain_junta_vista", "aurelio_conocido", "rosalba_primer_encargo_visto", "tablero_junta_abierto"]:
		Gente.relaciones.banderas[bandera] = true
	Metas.encargos.cargar({})
	Metas.encargos.datos.probabilidad_pedido = 0.0  # nada al azar en esta prueba

	# --- Rosalba pide los huevos al hablarle
	Metas.encargos.publicar(&"rosalba_huevos", Metas.hoy())
	EventBus.conversacion_pedida.emit(&"rosalba", null)
	await _esperar(2)
	_ok(dialogo.visible, "se abre la charla con Rosalba")
	_ok(dialogo._texto.text.contains("docena de huevos"), "Rosalba pide la docena: " + dialogo._texto.text.left(60))
	await _hasta_opciones()
	_ok(dialogo._eligiendo and dialogo._opciones.get_child_count() == 2, "Diana puede aceptar o decir que no")
	await _terminar()
	_ok(Metas.encargos.esta_activo(&"rosalba_huevos"), "eligió aceptar: el encargo corre")
	_ok(Metas.encargos.dias_que_quedan(&"rosalba_huevos", Metas.hoy()) == 3, "tiene 3 días")

	# --- La radio anuncia el pedido de Efraín
	Metas.encargos.publicar(&"efrain_lena", Metas.hoy())
	var radio: PanelContainer = hud.get_node("Radio")
	Gente.radio._dia_emision = -1
	EventBus.radio_pedida.emit()
	await _esperar(2)
	_ok(radio.lineas.any(func(l: String) -> bool: return l.contains("Don Efraín") and l.contains("leña")), "la radio anuncia lo que pide Efraín")
	radio.cerrar()
	await _esperar(2)

	# --- El tablero de la tienda de Aurelio
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/interiores/tienda_aurelio.tscn", "Entrada")
	await _esperar(5)
	var objeto: TableroAnuncios = _mapa().get_node("Muebles/Tablero")
	_ok(objeto != null and objeto.tipo == &"encargos", "en la tienda hay un tablero de encargos")
	j.global_position = objeto.global_position + Vector2(-20, 6)
	await _esperar(4)
	_ok(objeto.get_node("Aviso").visible, "junto al tablero dice 'E: leer el tablero de encargos'")
	await _pulsar("interactuar")
	_ok(tablero.visible and get_tree().paused, "E abre el tablero y pausa el juego")
	var textos := tablero.textos()
	_ok(Array(textos).any(func(t: String) -> bool: return t.contains("Don Efraín") and t.contains("15 de leña")), "el tablero muestra el pedido de Efraín")
	_ok(Array(textos).any(func(t: String) -> bool: return t.contains("Rosalba: Huevo 0/12")), "y el encargo aceptado de Rosalba con lo que falta")
	await _pulsar("interactuar")
	_ok(Metas.encargos.esta_activo(&"efrain_lena"), "E acepta el pedido de Efraín desde el tablero")
	await _pulsar("pausa")
	_ok(not tablero.visible and not get_tree().paused, "Esc cierra el tablero")

	# --- Entregar los huevos hablando con Rosalba
	Partida.inventario.agregar(&"huevo", 13)
	var dinero := Partida.dinero
	var carino := Gente.relaciones.relacion(&"rosalba").carino
	Gente.relaciones.relacion(&"rosalba").escena_hoy = false
	EventBus.conversacion_pedida.emit(&"rosalba", null)
	await _esperar(2)
	_ok(dialogo._texto.text.contains("le traigo una docena de huevos"), "Diana le dice que le trae los huevos")
	await _terminar()
	_ok(Partida.dinero == dinero + 150, "Rosalba paga 150 Dz (%d → %d)" % [dinero, Partida.dinero])
	_ok(Partida.inventario.cantidad(&"huevo") == 1, "se lleva 12 huevos y queda 1")
	_ok(Gente.relaciones.relacion(&"rosalba").carino > carino + 4, "sube el cariño con Rosalba")
	_ok(Gente.relaciones.banderas.has("primer_encargo_cumplido"), "queda la bandera del primer encargo")
	_ok(hud.textos_en_fila().has("¡Encargo cumplido! Rosalba recibió una docena de huevos: +150 Dz"), "el HUD avisa el encargo cumplido")

	# --- El de Efraín vence: pasan 4 noches sin llevarle la leña
	var confianza := Gente.relaciones.relacion(&"efrain").confianza
	for i in 4:
		TimeManager.dormir()
		await _esperar(2)
	_ok(not Metas.encargos.esta_activo(&"efrain_lena"), "al cuarto día venció el encargo de Efraín")
	_ok(Gente.relaciones.relacion(&"efrain").confianza < confianza, "Efraín le tiene menos confianza")
	EventBus.conversacion_pedida.emit(&"efrain", null)
	await _esperar(2)
	_ok(dialogo._texto.text.contains("Quedé mal yo"), "Efraín le reclama: " + dialogo._texto.text.left(50))
	await _terminar()
	_ok(Metas.encargos.reclamo_de(&"efrain") == null, "lo reclama una sola vez")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
