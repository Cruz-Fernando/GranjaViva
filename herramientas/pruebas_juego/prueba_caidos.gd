extends Node
## Con la mochila llena, lo que Diana gana cae al suelo junto a ella: talar un
## árbol, un regalo de una escena. Sigue ahí al cambiar de mapa, al dormir y al
## guardar y cargar, y se recoge al pasar por encima o con E.

const RUTA := "user://prueba_caidos.json"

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
	for i in range(mundo.get_child_count() - 1, -1, -1):
		var hijo := mundo.get_child(i)
		if not hijo.is_queued_for_deletion():
			return hijo
	return null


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
	await _esperar(3)


func _ir_a(ruta: String, llegada: String) -> void:
	EventBus.cambio_de_mapa_pedido.emit(ruta, llegada)
	await _esperar(4)


func _objetos() -> Array:
	var caidos: CaidosEnMapa = _mapa().get_node_or_null("Caidos")
	return caidos.objetos() if caidos else []


## Llena con piedras todo lo que queda libre en la mochila.
func _llenar_mochila() -> void:
	Partida.inventario.agregar(&"piedra", Inventario.ESPACIOS * Inventario.PILA_MAXIMA)


func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	hud = main.get_node("HUD")
	SaveManager.ruta = RUTA
	SaveManager.borrar()
	SaveManager.activo = true
	var finca: MapaFinca = _mapa()
	_ok(finca.get_node_or_null("Caidos") is CaidosEnMapa, "cada mapa tiene su nodo Caidos")
	_ok(Partida.mapa_actual == Partida.MAPA_FINCA, "Partida sabe en qué mapa está Diana")

	# --- Talar con la mochila llena: la leña cae al suelo
	var arbol: Arbol = null
	for a in finca.get_node("Arboles").get_children():
		if a.position == Vector2(500, 300): arbol = a
	_ok(arbol != null, "hay un árbol talable en el claro")
	Partida.elegir_ranura(Partida.inventario.buscar(&"hacha"))
	_llenar_mochila()
	_ok(not Partida.inventario.cabe(&"lena"), "la mochila está llena")
	await _pararse(Vector2i(31, 19), Vector2.UP)
	for i in 4:
		await _pulsar("usar_herramienta")
	_ok(not is_instance_valid(arbol), "el árbol cae igual")
	_ok(Partida.inventario.cantidad(&"lena") == 0, "la leña no entró a la mochila")
	_ok(Partida.caidos.cantidad(&"lena") == Arbol.LENA_POR_ARBOL, "pero quedó en el suelo: %d" % Partida.caidos.cantidad(&"lena"))
	_ok(hud.textos_en_fila().has(Partida.MENSAJE_AL_SUELO), "avisa que la dejó en el suelo: %s" % [hud.textos_en_fila()])
	var objetos := _objetos()
	_ok(objetos.size() == 1, "se ve un montoncito en el mapa")
	var lena: ObjetoCaido = objetos[0] if objetos.size() > 0 else null
	_ok(lena != null and lena.global_position.distance_to(j.global_position) < 30.0, "junto a Diana")

	# --- Un regalo de una escena con la mochila llena tampoco se pierde
	Gente.aplicar_efectos(&"ines", {"da_objeto": "colino_platano", "cantidad": 2})
	await _esperar(2)
	_ok(Partida.caidos.cantidad(&"colino_platano") == 2, "el regalo de la escena cae al suelo")
	_ok(_objetos().size() == 2, "otro montoncito al lado")

	# --- Con la mochila llena, pasar por encima no recoge nada
	await _pararse(Vector2i(25, 19), Vector2.DOWN)
	j.global_position = lena.global_position
	await _esperar(4)
	_ok(Partida.caidos.cantidad(&"lena") == Arbol.LENA_POR_ARBOL, "sin espacio se queda en el suelo")
	await _pulsar("interactuar")
	_ok(Partida.caidos.cantidad(&"lena") == Arbol.LENA_POR_ARBOL, "con E tampoco")

	# --- Sigue ahí al ir a la casa y volver, y al dormir
	await _ir_a(Partida.MAPA_DESMAYO, "Cama")
	_ok(_objetos().is_empty(), "en la casa no hay nada en el suelo")
	await _ir_a(Partida.MAPA_FINCA, "Inicio")
	_ok(_objetos().size() == 2, "al volver a la finca sigue ahí")
	TimeManager.dormir()
	await _esperar(6)
	_ok(Partida.caidos.cantidad(&"lena") == Arbol.LENA_POR_ARBOL and Partida.caidos.cantidad(&"colino_platano") == 2, "no desaparece al dormir")
	_ok(_objetos().size() == 2, "y se sigue viendo")

	# --- Se guarda y se carga
	_ok(SaveManager.guardar(), "guarda")
	Partida.caidos.cargar([])
	_ok(_objetos().is_empty(), "al vaciarlo se borra del mapa")
	_ok(SaveManager.cargar(), "carga")
	await _ir_a(Partida.MAPA_FINCA, "Inicio")
	_ok(Partida.caidos.cantidad(&"lena") == Arbol.LENA_POR_ARBOL, "la leña vuelve con la partida")
	_ok(_objetos().size() == 2, "y se ve en el mapa")

	# --- Con espacio, pasar por encima lo recoge
	Partida.inventario.quitar(&"piedra", Partida.inventario.cantidad(&"piedra"))
	var montones := _objetos()
	var de_lena: ObjetoCaido = null
	var de_colino: ObjetoCaido = null
	for o: ObjetoCaido in montones:
		if Partida.caidos.buscar(o.uid)["item"] == "lena": de_lena = o
		else: de_colino = o
	await _pararse(Vector2i(25, 19), Vector2.DOWN)
	j.global_position = de_lena.global_position
	await _esperar(4)
	_ok(Partida.inventario.cantidad(&"lena") == Arbol.LENA_POR_ARBOL, "al pasar encima recoge la leña: %d" % Partida.inventario.cantidad(&"lena"))
	_ok(Partida.caidos.cantidad(&"lena") == 0, "y ya no está en el suelo")
	# El colino: con E estando al lado (Diana ya estaba encima al soltarse)
	j.global_position = de_colino.global_position + Vector2(4, 0)
	await _esperar(3)
	if Partida.caidos.cantidad(&"colino_platano") > 0:
		await _pulsar("interactuar")
	_ok(Partida.inventario.cantidad(&"colino_platano") == 2, "recoge los colinos")
	await _esperar(2)
	_ok(_objetos().is_empty(), "el suelo quedó limpio")

	SaveManager.borrar()
	SaveManager.activo = false
	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
