extends Node
## Los bichos en la finca: una rata muerde a Diana y huye de un azadonazo; el
## enjambre de un panal la persigue, se va si ella se aleja o llega al agua; el
## humo lo calma y talar el árbol así da miel.

var fallos := 0

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _mapa(main: Node) -> Node:
	var mundo: Node = main.get_node("Mundo")
	return mundo.get_child(mundo.get_child_count() - 1)

func _ready() -> void:
	TimeManager.corriendo = false
	Partida.activar_enemigos()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var jugador: Jugador = main.get_node("Jugador")
	var enemigos: EnemigosEnMapa = _mapa(main).get_node("Enemigos")
	_ok(enemigos != null, "la finca tiene su nodo de bichos")

	# --- Una rata al lado de Diana la muerde
	jugador.mirando = Vector2.RIGHT
	var celda := jugador.celda_objetivo()
	var rata := enemigos.agregar(load("res://data/enemigos/rata.tres"), Vector2(celda * 16) + Vector2(8, 8))
	await _esperar(30)
	_ok(Partida.vida.actual == 4, "la rata mordió a Diana: le quedan %d corazones" % Partida.vida.actual)

	# --- Diana le pega con el azadón y sale corriendo
	Partida.elegir_ranura(Partida.inventario.buscar(&"azadon"))
	jugador.mirando = (rata.global_position - jugador.global_position).normalized()
	EventBus.accion_en_celda.emit(Vector2i((rata.global_position / 16.0).floor()), &"usar")
	_ok(rata.sim.estado == EnemigoSim.Estado.HUYE and rata.ahuyentado, "un azadonazo la ahuyenta")
	await get_tree().create_timer(rata.datos.segundos_huida + 0.3).timeout
	_ok(not is_instance_valid(rata), "huyó y desapareció")
	_ok(Partida.vida.actual == 4, "huyendo ya no muerde")

	await _abejas(main, jugador, enemigos)

	# --- En el pueblo hay avisperos bajo el alero de las casas de balcón
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/pueblo.tscn", "SalidaIglesia")
	await _esperar(10)
	var pueblo := _mapa(main)
	var bichos_pueblo: EnemigosEnMapa = pueblo.get_node("Enemigos")
	var casa: Node2D = pueblo.get_node("Edificios/CasaBalcon1")
	var alero := _panal_en(bichos_pueblo, "CasaBalcon1")
	_ok(alero != null and alero.tipo == EnemigosSim.AVISPERO, "un avispero cuelga de la casa de balcón")
	_ok(alero != null and alero.punto().is_equal_approx(casa.global_position + Vector2(0, 1) + Partida.datos_enemigos.avisperos_aleros["res://scenes/world/pueblo.tscn"]["Edificios/CasaBalcon1"]),
		"bajo el alero, no en el pie de la casa")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)


func _panal_en(enemigos: EnemigosEnMapa, arbol: String) -> Panal:
	for panal in enemigos.panales():
		if panal.arbol and panal.arbol.name == arbol:
			return panal
	return null

## Una casilla de agua de la finca (la quebrada).
func _agua(mapa: Node) -> Vector2:
	var suelo: TileMapLayer = mapa.get_node("Suelo")
	for celda in suelo.get_used_cells():
		var datos := suelo.get_cell_tile_data(celda)
		if datos and datos.get_custom_data("agua"):
			return Vector2(celda * 16) + Vector2(8, 12)
	return Vector2.INF

func _esperar_que_se_vaya(enjambre: Enemigo) -> void:
	for i in 300:
		if not is_instance_valid(enjambre):
			return
		await _esperar(1)

func _abejas(main: Node, jugador: Jugador, enemigos: EnemigosEnMapa) -> void:
	var datos := Partida.datos_enemigos
	_ok(enemigos.panales().size() == 3, "la finca tiene 2 panales y 1 avispero (%d)" % enemigos.panales().size())
	var panal := _panal_en(enemigos, "Arbol97")
	_ok(panal != null and panal.tipo == EnemigosSim.PANAL, "hay un panal en el árbol 97")
	var avispero := _panal_en(enemigos, "Arbol22")
	_ok(avispero != null and avispero.tipo == EnemigosSim.AVISPERO, "hay un avispero en el árbol 22")

	# --- Quedarse cerca un rato alborota el panal
	Partida.vida.llenar()
	datos.segundos_cerca_panal = 0.5
	jugador.global_position = panal.punto() + Vector2(0, 24)
	await _esperar(50)
	var enjambre := panal.enjambre
	_ok(enjambre != null and enjambre.sim.estado == EnemigoSim.Estado.PERSIGUE, "quedarse cerca del panal hace salir el enjambre")
	await _esperar(40)
	_ok(Partida.vida.actual < 5, "el enjambre la picó: %d corazones" % Partida.vida.actual)

	# --- Si se aleja lo suficiente, el enjambre se va
	jugador.global_position = panal.punto() + Vector2(-260, -120)
	await _esperar(3)
	_ok(enjambre.sim.estado == EnemigoSim.Estado.HUYE, "lejos del panal el enjambre deja de perseguirla")
	await _esperar_que_se_vaya(enjambre)
	_ok(not is_instance_valid(enjambre) and panal.enjambre == null, "el enjambre volvió al panal y desapareció")

	# --- Si se mete al agua también se va
	var agua := _agua(_mapa(main))
	_ok(agua != Vector2.INF, "la finca tiene agua")
	panal._reposo = 0.0
	panal.alborotar()
	enjambre = panal.enjambre
	jugador.global_position = agua
	enjambre.global_position = agua + Vector2(30, 0)
	await _esperar(3)
	_ok(enjambre.sim.estado == EnemigoSim.Estado.HUYE, "con Diana en el agua el enjambre se va")
	await _esperar_que_se_vaya(enjambre)

	# --- El humo calma el panal y talar el árbol da miel
	Partida.vida.llenar()
	Gente.relaciones.banderas["receta_ahumador"] = true
	Partida.dar(&"ahumador")
	Partida.sostener(&"ahumador")
	jugador.global_position = panal.punto() + Vector2(0, 30)
	jugador.mirando = Vector2.UP
	panal._reposo = 0.0
	EventBus.accion_en_celda.emit(jugador.celda_objetivo(), &"usar")
	_ok(panal.esta_calmado(), "el ahumador calmó el panal")
	await _esperar(60)
	_ok(panal.enjambre == null, "calmado, no sale aunque Diana esté cerca")
	# Con E y el ahumador en la mano se saca miel sin talar, una vez cada tantos días
	var miel_antes := Partida.inventario.cantidad(&"miel")
	EventBus.accion_en_celda.emit(jugador.celda_objetivo(), &"interactuar")
	_ok(Partida.inventario.cantidad(&"miel") == miel_antes + datos.miel_sin_talar, "E con el ahumador sacó miel sin talar")
	EventBus.accion_en_celda.emit(jugador.celda_objetivo(), &"interactuar")
	_ok(Partida.inventario.cantidad(&"miel") == miel_antes + datos.miel_sin_talar, "el mismo día no da más")
	_ok(Partida.enemigos.tiene(panal.clave), "el panal sigue en su árbol")
	miel_antes = Partida.inventario.cantidad(&"miel")
	var arbol: Arbol = panal.arbol
	for i in Arbol.GOLPES_PARA_TALAR:
		arbol.golpear()
	await _esperar(3)
	_ok(Partida.inventario.cantidad(&"miel") == miel_antes + datos.miel_por_panal, "talar el árbol calmado dio %d de miel" % datos.miel_por_panal)
	_ok(not Partida.enemigos.tiene(panal.clave if is_instance_valid(panal) else EnemigosSim.clave(enemigos.ruta_mapa, "Arboles/Arbol97")), "el panal ya no está")
	_ok(Partida.vida.actual == 5, "y no la picaron")

	# --- Hachazo a un árbol con panal sin humo: sale el enjambre
	var otro := _panal_en(enemigos, "Arbol84")
	jugador.global_position = otro.punto() + Vector2(0, 60)
	await _esperar(2)
	(otro.arbol as Arbol).golpear()
	await _esperar(2)
	_ok(otro.enjambre != null and is_instance_valid(otro.enjambre), "un hachazo al árbol del panal hace salir las abejas")

	# --- El avispero es más bravo y no da miel
	_ok(datos.segundos_cerca_avispero < datos.segundos_cerca_panal or datos.segundos_cerca_avispero <= 3.0, "el avispero se alborota más rápido")
	var guardado: Dictionary = Partida.guardar()
	_ok(guardado.has("enemigos") and (guardado["enemigos"]["panales"] as Dictionary).size() >= 4, "los panales se guardan con la partida")
