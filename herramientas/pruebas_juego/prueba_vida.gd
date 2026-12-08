extends Node
## Un enemigo golpea a Diana: retrocede, el HUD baja un corazón y se cura con el
## tiempo. Después se queda sin corazones, se desmaya y amanece en la cama de la
## abuela con media energía, con 50 Dz menos y con todo lo de la mochila.

var fallos := 0

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _llenos(corazones: CorazonesHud) -> int:
	var n := 0
	for i in Partida.vida.maximo:
		if corazones.cuadro(i) == CorazonesHud.Cuadro.LLENO:
			n += 1
	return n

## Golpes seguidos (saltándose la invulnerabilidad) hasta que se desmaya.
func _desmayar() -> void:
	while not Partida.vida.desmayo:
		Partida.golpear_a_diana(Vector2.ZERO, 1, &"prueba")
		Partida.vida.avanzar(Partida.vida.datos.segundos_invulnerable + 0.05)

func _mapa(main: Node) -> Node:
	var mundo: Node = main.get_node("Mundo")
	return mundo.get_child(mundo.get_child_count() - 1)

func _ready() -> void:
	TimeManager.corriendo = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	_ok(not Partida.enemigos_activos, "en las pruebas no aparecen enemigos")
	var jugador: Jugador = main.get_node("Jugador")
	var corazones: CorazonesHud = main.get_node("HUD/Corazones")
	_ok(Partida.vida.actual == 5 and _llenos(corazones) == 5, "Diana empieza con 5 corazones en el HUD")

	# --- Un golpe desde la izquierda
	var antes := jugador.global_position
	_ok(Partida.golpear_a_diana(antes + Vector2(-20, 0), 1, &"abeja"), "el golpe le hace daño")
	await _esperar(12)
	_ok(Partida.vida.actual == 4, "le queda 4 corazones")
	_ok(_llenos(corazones) == 4, "el HUD muestra 4 llenos")
	_ok(jugador.global_position.x > antes.x + 4, "retrocedió hacia la derecha (%.1f px)" % (jugador.global_position.x - antes.x))
	_ok(not Partida.golpear_a_diana(antes, 1, &"abeja"), "enseguida no la pueden golpear otra vez")
	_ok(Partida.vida.actual == 4, "sigue con 4")

	# --- Se cura con el tiempo (15 s sin golpes)
	await get_tree().create_timer(CorazonesHud.SEGUNDOS_GOLPE).timeout
	Partida.vida.avanzar(13.6)
	await _esperar(2)
	_ok(Partida.vida.actual == 4, "a los 14 s todavía no se cura")
	_ok(corazones.cuadro(4) == CorazonesHud.Cuadro.CURANDOSE, "el corazón vacío se ve curándose")
	Partida.vida.avanzar(1.2)
	await _esperar(2)
	_ok(Partida.vida.actual == 5 and _llenos(corazones) == 5, "a los 15 s volvió el corazón")

	# --- Desmayo con plata
	var fecha := TimeManager.fecha.dia_total()
	var dinero := Partida.dinero
	var azadones := Partida.inventario.cantidad(&"azadon")
	var semillas := Partida.inventario.cantidad(&"semilla_frijol")
	_desmayar()
	_ok(Partida.vida.actual == 0 and jugador.desmayada, "con 0 corazones Diana se desmaya")
	Input.action_press("mover_derecha")
	var quieta := jugador.global_position
	await _esperar(10)
	Input.action_release("mover_derecha")
	_ok(jugador.global_position.distance_to(quieta) < 0.5, "desmayada no camina")
	await get_tree().create_timer(Partida.vida.datos.segundos_desmayo + 0.3).timeout
	await _esperar(4)
	_ok(TimeManager.fecha.dia_total() == fecha + 1, "amaneció al día siguiente")
	_ok(TimeManager.minuto_del_dia == Calendario.MINUTO_DESPERTAR, "a las 6:00 a. m.")
	_ok(_mapa(main).scene_file_path == Partida.MAPA_DESMAYO, "en la casa de la abuela")
	var cama: Node2D = _mapa(main).get_node("Muebles/Cama")
	_ok(jugador.global_position.distance_to(cama.global_position) < 24, "junto a la cama")
	_ok(Partida.energia.actual == Partida.energia.maximo / 2, "con media energía (%d)" % Partida.energia.actual)
	_ok(Partida.dinero == dinero - 50, "pagó 50 Dz a la Dra. Camila (%d → %d)" % [dinero, Partida.dinero])
	_ok(Partida.inventario.cantidad(&"azadon") == azadones and Partida.inventario.cantidad(&"semilla_frijol") == semillas, "no perdió nada de la mochila")
	_ok(Partida.vida.actual == 5 and not jugador.desmayada, "despertó con los 5 corazones y se puede mover")
	_ok(Gente.relaciones.banderas.get(Partida.BANDERA_DESMAYO, false), "queda la bandera diana_se_desmayo")
	_ok(Gente.relaciones.relacion(&"ines").animos.get("preocupada", 0.0) > 0.0, "la abuela Inés amaneció preocupada")
	await get_tree().create_timer(1.2).timeout
	var hud_mensaje: Label = main.get_node("HUD/Mensaje")
	_ok(hud_mensaje.text.contains("Camila"), "el HUD explica lo que pasó: %s" % hud_mensaje.text)

	# --- Desmayo sin plata suficiente: paga lo que tiene
	Partida.gastar_dinero(Partida.dinero - 30)
	_desmayar()
	await get_tree().create_timer(Partida.vida.datos.segundos_desmayo + 0.3).timeout
	await _esperar(4)
	_ok(Partida.dinero == 0, "con 30 Dz paga los 30 y no queda debiendo (%d)" % Partida.dinero)
	_desmayar()
	await get_tree().create_timer(Partida.vida.datos.segundos_desmayo + 0.3).timeout
	await _esperar(4)
	_ok(Partida.dinero == 0, "sin plata no queda en negativo")
	_ok(Partida.texto_desmayo(0).contains("sin cobrarle"), "el aviso dice que no le cobró")

	# --- Desmayo en la finca justo antes de las 2:00 a. m.: el reloj la duerme antes
	# de que pase el segundo en el suelo, pero igual amanece en la cama de la abuela
	EventBus.cambio_de_mapa_pedido.emit(Partida.MAPA_FINCA, "Inicio")
	await _esperar(4)
	TimeManager.avanzar_minutos(Calendario.MINUTO_LIMITE - Calendario.PASO_MINUTOS - TimeManager.minuto_del_dia)
	fecha = TimeManager.fecha.dia_total()
	_desmayar()
	TimeManager.avanzar_minutos(Calendario.PASO_MINUTOS)
	await get_tree().create_timer(Partida.vida.datos.segundos_desmayo + 0.3).timeout
	await _esperar(4)
	_ok(TimeManager.fecha.dia_total() == fecha + 1, "a las 2:00 a. m. pasó al día siguiente una sola vez")
	_ok(_mapa(main).scene_file_path == Partida.MAPA_DESMAYO, "y amaneció en la casa de la abuela, como dice el aviso (%s)" % _mapa(main).scene_file_path.get_file())
	_ok(not jugador.desmayada, "se puede mover")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
