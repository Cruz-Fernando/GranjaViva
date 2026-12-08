extends Node
## Llega una gallina comprada, Diana llena el comedero y el bebedero, duerme,
## recoge los huevos y le pregunta a la gallina cómo está.

var fallos := 0
var main: Node
var j: Jugador
var mundo: Node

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

## Para a Diana con los pies en una casilla, mirando hacia un lado.
func _pararse(pies: Vector2i, mirando: Vector2) -> void:
	j.global_position = Vector2(pies.x * 16 + 8, pies.y * 16 + 12)
	j.mirando = mirando
	await _esperar(3)

func _con(id: StringName) -> void:
	Partida.elegir_objeto(id)

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	var hud: Node = main.get_node("HUD")
	var finca: Node = _mapa()
	var nodo_gallinas: Node2D = finca.get_node("Granja/Gallinas")
	var aviso: Aviso = finca.get_node("Granja/Gallinero/Aviso")
	var comedero: Comedero = finca.get_node("Granja/Comedero")
	var sim := Partida.animales.gallinero

	# --- Gallinero vacío
	_ok(nodo_gallinas.gallinas().is_empty(), "al empezar no hay gallinas")
	_ok(aviso.texto.contains("vacío"), "el aviso dice que está vacío: " + aviso.texto)

	# --- Compra una gallina (como en la tienda): no va a la mochila
	var precio := Partida.item(&"gallina").precio_compra
	var dinero := Partida.dinero
	_ok(Partida.comprar(&"gallina", 1, precio), "compra una gallina")
	await _esperar(2)
	_ok(Partida.dinero == dinero - precio, "cobra %d Dz" % precio)
	_ok(Partida.inventario.cantidad(&"gallina") == 0, "la gallina no entra a la mochila")
	_ok(nodo_gallinas.gallinas().size() == 1, "aparece en el gallinero")
	_ok(not aviso.texto.contains("vacío"), "el aviso ya no dice vacío: " + aviso.texto)
	var gallina: Gallina = nodo_gallinas.gallinas().values()[0]
	var ficha := gallina.ficha()
	_ok(ficha != null and ficha.nombre != "", "tiene nombre: " + (ficha.nombre if ficha else "?"))

	# --- Comedero: echa concentrado de la mochila
	Partida.inventario.agregar(&"concentrado", 3)
	_con(&"concentrado")
	await _pararse(Vector2i(34, 10), Vector2.LEFT)
	await _esperar(2)
	_ok(comedero.get_node("Aviso").visible, "junto al comedero aparece el aviso")
	_ok(comedero.get_node("Aviso").text.contains("echar"), "dice: " + comedero.get_node("Aviso").text)
	await _pulsar("interactuar")
	_ok(is_equal_approx(sim.alimento, 1.0), "una unidad en el comedero (%s)" % sim.alimento)
	_ok(Partida.inventario.cantidad(&"concentrado") == 2, "gastó una de la mochila")
	_ok(comedero.get_node("Sprite2D").frame == 1, "el comedero se ve con alimento")

	# --- Bebedero: con la regadera, como al regar
	_con(&"regadera")
	await _pararse(Vector2i(34, 11), Vector2.LEFT)
	var energia := Partida.energia.actual
	await _pulsar("usar_herramienta")
	_ok(sim.bebedero_lleno(), "la regadera llena el bebedero")
	_ok(Partida.energia.actual == energia - 1, "gasta 1 de energía")
	_ok(not Partida.cultivos.esta_arada(Vector2i(33, 11)), "no ara debajo del bebedero")

	# --- Duerme: la gallina come y bebe
	var edad := ficha.edad_dias
	TimeManager.dormir()
	await _esperar(2)
	_ok(ficha.edad_dias == edad + 1, "pasó la noche")
	_ok(ficha.comio_hoy and ficha.bebio_hoy, "comió y bebió")
	_ok(sim.alimento < 1.0 and sim.agua < sim.instalacion.capacidad_bebedero, "bajaron el comedero y el bebedero")

	# --- Huevos: aparecen y se recogen a la mochila
	sim.huevos = 2
	sim.cambio.emit()
	await _esperar(1)
	_ok(nodo_gallinas.huevos().size() == 2, "hay 2 huevos en el gallinero")
	for i in 2:
		var huevo: Huevo = nodo_gallinas.huevos()[0]
		j.global_position = huevo.global_position + Vector2(0, 12)
		j.mirando = Vector2.UP
		await _esperar(3)
		await _pulsar("interactuar")
	await _esperar(2)
	_ok(Partida.inventario.cantidad(&"huevo") == 2, "los 2 huevos están en la mochila (%d)" % Partida.inventario.cantidad(&"huevo"))
	_ok(sim.huevos == 0 and nodo_gallinas.huevos().is_empty(), "ya no quedan huevos")

	# --- Le pregunta a la gallina cómo está
	j.global_position = gallina.global_position + Vector2(0, 10)
	j.mirando = Vector2.DOWN  # de espaldas a la puerta del gallinero
	await _esperar(1)
	await _pulsar("interactuar")
	var mensaje: String = hud.ultimo_mensaje()
	_ok(mensaje.begins_with(ficha.nombre), "dice cómo está: " + mensaje)

	# --- Camina sin salirse de su corralito
	j.global_position = Vector2(232, 200)
	var antes := gallina.global_position
	var zona := gallina.zona
	var adentro := true
	var vueltas := 0
	# Se queda quieta o picoteando unos segundos: se espera hasta 20 s a que camine.
	while gallina.global_position == antes and vueltas < 1200:
		await _esperar(1)
		adentro = adentro and zona.grow(1).has_point(gallina.global_position)
		vueltas += 1
	await _esperar(120)
	adentro = adentro and zona.grow(1).has_point(gallina.global_position)
	_ok(gallina.global_position != antes, "se movió")
	_ok(adentro, "sigue dentro del corralito")

	# --- Con el gallinero lleno no se puede comprar otra
	for i in sim.espacio_libre():
		Partida.animales.recibir(&"gallina")
	await _esperar(1)
	_ok(nodo_gallinas.gallinas().size() == sim.instalacion.capacidad, "hay %d gallinas en el mapa" % sim.instalacion.capacidad)
	dinero = Partida.dinero
	_ok(not Partida.comprar(&"gallina", 1, precio) and Partida.dinero == dinero, "lleno: no compra ni cobra")

	# --- Mejoras: la tolva en el comedero, el flotador en el bebedero y el nidal
	Partida.inventario.agregar(&"comedero_tolva", 1)
	_con(&"comedero_tolva")
	await _pararse(Vector2i(34, 10), Vector2.LEFT)
	await _esperar(2)
	_ok(comedero.get_node("Aviso").text.contains("poner comedero de tolva"), "con la tolva en la mano: " + comedero.get_node("Aviso").text)
	await _pulsar("interactuar")
	_ok(sim.tiene(&"comedero_tolva") and Partida.inventario.cantidad(&"comedero_tolva") == 0, "la tolva quedó puesta y se gastó")
	_ok(is_equal_approx(sim.capacidad_comedero(), 20.0), "ahora caben 20 en el comedero")

	Partida.inventario.agregar(&"kit_flotador", 1)
	_con(&"kit_flotador")
	await _pararse(Vector2i(34, 11), Vector2.LEFT)
	await _pulsar("interactuar")
	_ok(sim.tiene(&"kit_flotador"), "el flotador quedó puesto en el bebedero")
	await _esperar(1)
	var manguera: Manguera = finca.get_node("Manguera")
	var linea := manguera.get_node_or_null("HaciaBebedero") as Line2D
	_ok(linea != null and linea.points.size() > 2, "se dibuja la manguera de la pila al bebedero")
	_ok(manguera.get_child_count() == 1, "solo a ese: el del corral no tiene flotador")

	Partida.inventario.agregar(&"nidal", 1)
	_con(&"nidal")
	await _pararse(Vector2i(34, 10), Vector2.LEFT)
	await _pulsar("interactuar")
	_ok(sim.tiene(&"nidal"), "el nidal quedó puesto en el gallinero")

	# Con el nidal, E en un huevo los recoge todos.
	var huevos_antes := Partida.inventario.cantidad(&"huevo")
	sim.huevos = 3
	sim.cambio.emit()
	await _esperar(1)
	var primero: Huevo = nodo_gallinas.huevos()[0]
	j.global_position = primero.global_position + Vector2(0, 12)
	j.mirando = Vector2.UP
	await _esperar(3)
	await _pulsar("interactuar")
	await _esperar(2)
	_ok(Partida.inventario.cantidad(&"huevo") == huevos_antes + 3, "con el nidal se recogen los 3 de una vez")
	_ok(sim.huevos == 0 and nodo_gallinas.huevos().is_empty(), "no queda ninguno en el nidal")

	# --- La puerta del gallinero: E la cierra (las gallinas se entran) y la abre
	var puerta: PuertaGallinero = finca.get_node("Granja/Gallinero/Puerta")
	_ok(not sim.puerta_cerrada and puerta.get_node("Sprite2D").frame == 0, "la puerta empieza abierta")
	_ok(aviso.texto.contains("Puerta abierta"), "el aviso lo dice: " + aviso.texto)
	# Con la mano vacía: lo de la ranura 5 pasa a un espacio libre de la mochila.
	for k in range(Inventario.ESPACIOS_BARRA, Inventario.ESPACIOS):
		if Partida.inventario.esta_vacio(k):
			Partida.inventario.mover(Inventario.ESPACIOS_BARRA - 1, k)
			break
	Partida.elegir_ranura(Inventario.ESPACIOS_BARRA - 1)
	j.global_position = puerta.global_position + Vector2(0, 14)
	j.mirando = Vector2.DOWN
	await _esperar(3)
	await _pulsar("interactuar")
	_ok(not sim.puerta_cerrada, "de espaldas no la cierra")
	j.mirando = Vector2.UP
	await _esperar(3)
	await _pulsar("interactuar")
	await _esperar(2)
	_ok(sim.puerta_cerrada, "E cierra la puerta")
	_ok(puerta.get_node("Sprite2D").frame == 1, "se ve cerrada")
	_ok(nodo_gallinas.gallinas().is_empty(), "las gallinas se entraron")
	_ok(Gente.relaciones.banderas.get("gallinero_cerrado", false), "queda la bandera gallinero_cerrado")
	await _pulsar("interactuar")
	await _esperar(2)
	_ok(not sim.puerta_cerrada and puerta.get_node("Sprite2D").frame == 0, "E la vuelve a abrir")
	_ok(nodo_gallinas.gallinas().size() == sim.gallinas.size(), "las gallinas salen otra vez")
	_ok(not Gente.relaciones.banderas.has("gallinero_cerrado"), "sin la bandera")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
