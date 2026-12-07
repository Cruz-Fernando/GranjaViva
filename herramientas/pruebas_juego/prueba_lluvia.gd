extends Node
## El pronóstico dice lluvia: Diana ara sin regar, duerme y la tierra amanece
## mojada; afuera llueve y en la casa no. Los vecinos hablan del clima de hoy.

var fallos := 0

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _ready() -> void:
	TimeManager.corriendo = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	var lluvia: Lluvia = main.get_node("Lluvia")
	_ok(Clima.hoy == ClimaSim.SOL and not lluvia.esta_lloviendo(), "la partida empieza con sol y sin gotas")

	# --- Mañana llueve: la tierra arada amanece mojada sin regarla
	Clima.poner(ClimaSim.SOL, ClimaSim.LLUVIA)
	var celda := Vector2i(21, 5)
	Partida.cultivos.arar(celda)
	Partida.cultivos.sembrar(celda, Partida.cultivo(&"frijol"))
	_ok(not Partida.cultivos.parcela(celda).mojada, "el fríjol queda sembrado sin regar")
	TimeManager.dormir()
	await _esperar(2)
	_ok(Clima.hoy == ClimaSim.LLUVIA, "el pronóstico se cumplió: hoy llueve")
	_ok(ClimaSim.es_valido(Clima.manana), "ya hay pronóstico para mañana: %s" % Clima.manana)
	var parcela := Partida.cultivos.parcela(celda)
	_ok(parcela.mojada and parcela.dias == 1, "la lluvia de la madrugada regó el fríjol y creció")
	_ok(Gente.contexto(&"ines")["clima"] == ClimaSim.LLUVIA, "los vecinos saben que llueve")

	# --- Afuera llueve; en la casa no
	_ok(lluvia.esta_lloviendo() and lluvia.get_node("Tinte").visible, "en la finca caen gotas y la luz está gris")
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/casa_abuela.tscn", "Entrada")
	await _esperar(3)
	_ok(not lluvia.esta_lloviendo() and not lluvia.get_node("Tinte").visible, "dentro de la casa no llueve")
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "SalidaCasa")
	await _esperar(3)
	_ok(lluvia.esta_lloviendo(), "al salir sigue lloviendo")

	# --- Escampa
	var icono: Control = main.get_node("HUD").get_node("%IconoClima")
	_ok(icono.clima == ClimaSim.LLUVIA, "el HUD muestra la lluvia junto a la fecha")
	Clima.poner(ClimaSim.NUBLADO)
	await _esperar(1)
	_ok(not lluvia.esta_lloviendo() and lluvia.get_node("Tinte").visible, "nublado: sin gotas pero la luz apagada")
	_ok(icono.clima == ClimaSim.NUBLADO, "el ícono del HUD pasa a nublado")
	Clima.poner(ClimaSim.SOL)
	await _esperar(1)
	_ok(not lluvia.get_node("Tinte").visible, "con sol la luz vuelve a ser normal")
	_ok(icono.clima == ClimaSim.SOL, "y a sol")

	# La fecha más larga con el ícono cabe en el recuadro del reloj.
	var fecha: Label = main.get_node("HUD").get_node("%Fecha")
	fecha.text = "Segundas lluvias · Día 28"
	await _esperar(1)
	var reloj: Control = main.get_node("HUD/Reloj")
	_ok(reloj.get_combined_minimum_size().x <= reloj.size.x, "la fecha más larga cabe con el ícono (%d de %d px)" % [reloj.get_combined_minimum_size().x, reloj.size.x])

	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
