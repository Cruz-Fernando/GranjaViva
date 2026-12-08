extends Node
## La culebra del monte pica si Diana la pisa y un hachazo la espanta por hoy. De
## noche llegan ratas y el zorro al gallinero: las ratas se van a azadonazos; el
## zorro que nadie espanta asusta a las gallinas y al amanecer un aviso lo cuenta.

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

func _bichos(main: Node, id: StringName) -> Array[Enemigo]:
	var lista: Array[Enemigo] = []
	for bicho in (_mapa(main).get_node("Enemigos") as EnemigosEnMapa).enemigos():
		if bicho.datos.id == id:
			lista.append(bicho)
	return lista

func _celda(nodo: Node2D) -> Vector2i:
	return Vector2i((nodo.global_position / 16.0).floor())

func _esperar_que_se_vayan(bichos: Array) -> void:
	for i in 400:
		var quedan := 0
		for b in bichos:
			if is_instance_valid(b):
				quedan += 1
		if quedan == 0:
			return
		await _esperar(1)

func _ready() -> void:
	TimeManager.corriendo = false
	var datos := Partida.datos_enemigos
	datos.probabilidad_culebra = 1.0
	datos.probabilidad_ratas_con_comida = 1.0
	datos.probabilidad_zorro_sin_cerrar = 1.0
	datos.probabilidad_enjambre_nuevo = 0.0
	Partida.activar_enemigos()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(4)
	var jugador: Jugador = main.get_node("Jugador")

	# --- La culebra
	var culebras := _bichos(main, &"culebra")
	_ok(culebras.size() == datos.zonas_culebra["res://scenes/world/finca.tscn"].size(), "hay una culebra en cada zona de pasto alto de la finca (%d)" % culebras.size())
	var culebra := culebras[0]
	_ok(Rect2(datos.zonas_culebra["res://scenes/world/finca.tscn"][0]).grow(32).has_point(culebra.global_position), "la culebra está en su zona")
	jugador.global_position = culebra.global_position + Vector2(0, 2)
	await _esperar(6)
	_ok(Partida.vida.actual == 4, "pisarla: la culebra pica (%d corazones)" % Partida.vida.actual)
	Partida.elegir_ranura(Partida.inventario.buscar(&"azadon"))
	EventBus.accion_en_celda.emit(_celda(culebra), &"usar")
	_ok(culebra.sim.estado != EnemigoSim.Estado.HUYE, "el azadón no la espanta")
	Partida.elegir_ranura(Partida.inventario.buscar(&"hacha"))
	EventBus.accion_en_celda.emit(_celda(culebra), &"usar")
	_ok(culebra.sim.estado == EnemigoSim.Estado.HUYE, "un hachazo la espanta")
	jugador.global_position += Vector2(0, -80)
	await _esperar_que_se_vayan([culebra])
	_ok(Partida.enemigos.espantados_hoy.has(EnemigosSim.clave("res://scenes/world/finca.tscn", "culebra0")), "por hoy no vuelve")
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "Inicio")
	await _esperar(4)
	_ok(_bichos(main, &"culebra").size() == culebras.size() - 1, "al volver a la finca solo está la otra culebra")
	Partida.vida.llenar()

	# --- La noche en el gallinero
	Partida.dar(&"gallina", 2)
	Partida.animales.gallinero.echar_alimento(Partida.item(&"concentrado"), 5)
	_ok(_bichos(main, &"rata").is_empty() and _bichos(main, &"zorro").is_empty(), "de día no hay ratas ni zorro")
	TimeManager.avanzar_minutos(datos.minuto_noche - TimeManager.minuto_del_dia)
	await _esperar(3)
	_ok(Partida.enemigos.ratas_esta_noche and Partida.enemigos.zorro_esta_noche, "a las 6 p. m. se sortearon ratas (había comida) y zorro")
	var ratas := _bichos(main, &"rata")
	_ok(ratas.size() == datos.ratas_por_noche, "llegaron %d ratas al comedero" % ratas.size())
	_ok(_bichos(main, &"zorro").size() == 1, "llegó el zorro")

	# Diana ahuyenta las ratas con el azadón (de lejos para que no la muerdan)
	Partida.elegir_ranura(Partida.inventario.buscar(&"azadon"))
	jugador.global_position = ratas[0].global_position + Vector2(0, 60)
	for rata in ratas:
		EventBus.accion_en_celda.emit(_celda(rata), &"usar")
	await _esperar_que_se_vayan(ratas)
	_ok(Partida.enemigos.ratas_ahuyentadas, "las ratas se fueron del gallinero")
	await _esperar(3)
	_ok(_bichos(main, &"rata").is_empty(), "y no vuelven esta noche")

	# Al zorro hay que pegarle dos veces
	var zorro := _bichos(main, &"zorro")[0]
	zorro.sim.estado = EnemigoSim.Estado.QUIETO
	EventBus.accion_en_celda.emit(_celda(zorro), &"usar")
	_ok(zorro.sim.estado != EnemigoSim.Estado.HUYE, "un golpe no alcanza para el zorro")
	_ok(not Partida.enemigos.zorro_ahuyentado, "el zorro sigue rondando")

	# Diana se va a dormir sin terminar de espantarlo
	var gallina := Partida.animales.gallinero.animales[0]
	var mensajes: Array[String] = []
	EventBus.mensaje.connect(func(texto: String) -> void: mensajes.append(texto))
	TimeManager.dormir()
	await _esperar(3)
	_ok(mensajes.any(func(t: String) -> bool: return t.contains("zorro")), "al amanecer un aviso cuenta que rondó el zorro")
	_ok(not mensajes.any(func(t: String) -> bool: return t.contains("ratas")), "de las ratas no hay aviso: se ahuyentaron")
	_ok(gallina.bienestar < 1.0, "las gallinas amanecieron asustadas (bienestar %.2f)" % gallina.bienestar)
	_ok(Partida.animales.gallinero.animales.size() == 2, "y ninguna murió")
	await _esperar(3)
	var quedan := _bichos(main, &"zorro")
	_ok(quedan.is_empty() or quedan[0].sim.estado == EnemigoSim.Estado.HUYE, "al amanecer el zorro se va")
	_ok(not Partida.enemigos.hay_ratas() and not Partida.enemigos.hay_zorro(), "la noche nueva todavía no se ha sorteado")

	# --- Otras zonas: avisperos en la vereda, culebras en la orilla del río
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/vereda.tscn", "SalidaCasaComunal")
	await _esperar(4)
	var avisperos := (_mapa(main).get_node("Enemigos") as EnemigosEnMapa).panales()
	_ok(avisperos.size() == 3 and avisperos.all(func(p: Panal) -> bool: return p.tipo == EnemigosSim.AVISPERO), "en la vereda cuelgan 3 avisperos: 2 en árboles y 1 en el alero de la casa de Mateo (%d)" % avisperos.size())
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/rio.tscn", "DesdePueblo")
	await _esperar(4)
	var en_rio := _bichos(main, &"culebra")
	_ok(en_rio.size() == 1, "en la orilla del río hay una culebra")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
