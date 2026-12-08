extends Node
## Diana pesca en el río: cada lance gasta energía y el pozo da 2 peces al día.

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

## Lanza, espera el pique y jala a tiempo.
func _pescar_uno(pozo: Node) -> void:
	await _pulsar("interactuar")
	if pozo._pesca == null:
		return
	pozo._pesca.avanzar(PescaSim.ESPERA_MAXIMA + 0.01)
	await _pulsar("interactuar")

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/rio.tscn", "DesdePueblo")
	await _esperar(3)
	var rio: Node = main.get_node("Mundo").get_child(0)
	var pozo: Node = rio.get_node("Pesca/PozoTrucha6")
	var j: Jugador = main.get_node("Jugador")
	j.global_position = pozo.global_position
	await _esperar(3)
	_ok(pozo._jugador != null, "Diana está en la orilla del pozo")

	var energia := Partida.energia.actual
	var peces_antes := Partida.inventario.cantidad(&"trucha") + Partida.inventario.cantidad(&"capitan")
	await _pescar_uno(pozo)
	_ok(Partida.energia.actual == energia - 2, "el lance gastó 2 de energía (%d → %d)" % [energia, Partida.energia.actual])
	await _pescar_uno(pozo)
	var peces := Partida.inventario.cantidad(&"trucha") + Partida.inventario.cantidad(&"capitan")
	_ok(peces == peces_antes + 2, "sacó 2 peces (%d)" % peces)

	var energia_lleno := Partida.energia.actual
	await _pulsar("interactuar")
	_ok(pozo._pesca == null, "el tercer lance no sale: el pozo ya no da más hoy")
	_ok(Partida.energia.actual == energia_lleno, "y no gasta energía")
	_ok(" | ".join(main.get_node("HUD").textos_en_fila()).contains("ya no da más"), "el HUD lo avisa: " + " | ".join(main.get_node("HUD").textos_en_fila()))

	TimeManager.dormir()
	await _esperar(2)
	_ok(Partida.pozos.quedan(pozo._clave(), Partida.economia.peces_por_pozo) == 2, "en la noche volvieron los peces")

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
