extends Node
## Diana trabaja, duerme (se guarda), se revuelve todo y al cargar vuelve como estaba.
## Usa un archivo aparte: no toca el guardado del jugador.

const RUTA := "user://prueba_guardado.json"

var fallos := 0

func _ok(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FALLA ") + msg)
	if not cond: fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	_ok(not SaveManager.activo, "dentro de una prueba, main no enciende el guardado")
	SaveManager.ruta = RUTA
	SaveManager.borrar()
	SaveManager.activo = true

	# --- Un día de trabajo
	var celda := Vector2i(21, 5)
	Partida.cultivos.arar(celda)
	Partida.cultivos.sembrar(celda, Partida.cultivo(&"papa"))
	Partida.cultivos.regar(celda)
	Partida.finca.quitar("arbol:Arbol12")
	Partida.finca.colocar(Vector2i(30, 20), &"cerca")
	Partida.inventario.mover(Partida.inventario.buscar(&"semilla_papa"), 30)
	Partida.inventario.agregar(&"frijol", 3)
	Partida.enviar_espacio(Partida.inventario.buscar(&"frijol"))
	Partida.energia.gastar(40)
	Partida.elegir_ranura(2)
	Gente.relaciones.hablar(&"ines")
	Gente.relaciones.banderas["prueba_guardado"] = true
	var carino_ines := Gente.relaciones.relacion(&"ines").carino
	Recolectable.registro.cosechar("res://mapa.tscn:Mora", TimeManager.fecha.dia_total())
	Partida.dar(&"gallina", 2)
	EventBus.animal_llega.emit(&"vaca", SaveManager.LUCERO_REGALADA)
	Gente.relaciones.banderas[CercaCorral.BANDERA_LUCERO] = true

	TimeManager.dormir()
	await _esperar(2)
	_ok(FileAccess.file_exists(RUTA), "al despertar se guardó la partida")
	var leido: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	_ok(int(leido["version"]) == SaveManager.VERSION, "el archivo dice su versión")

	var dinero := Partida.dinero
	var fecha := TimeManager.fecha
	var clima := Clima.guardar()
	_ok(leido["clima"] == clima, "el guardado lleva el clima del día nuevo")
	TimeManager.avanzar_minutos(200)

	# --- Se revuelve todo
	TimeManager.cargar({"fecha": {"dia": 9, "temporada": 2, "año": 3}, "minuto": 900})
	Partida.cargar({})
	Partida.inventario.vaciar()
	Partida.cultivos.cargar([], Partida.cultivo)
	Gente.relaciones.relacion(&"ines").carino = -10
	Gente.relaciones.banderas.clear()
	Recolectable.registro.cargar({})
	Clima.poner(ClimaSim.NUBLADO if clima["hoy"] != ClimaSim.NUBLADO else ClimaSim.SOL)

	# --- Se carga
	_ok(SaveManager.cargar(), "carga sin errores")
	_ok(TimeManager.fecha.es_igual(fecha) and TimeManager.minuto_del_dia == Calendario.MINUTO_DESPERTAR, "fecha %s a las 6:00 a. m." % TimeManager.fecha.texto())
	_ok(Partida.dinero == dinero, "dinero %d (venta del cajón incluida)" % Partida.dinero)
	_ok(Clima.guardar() == clima, "el clima de hoy y el pronóstico: %s" % [clima])
	_ok(Partida.energia.actual == Partida.energia.maximo, "energía llena después de dormir")
	_ok(Partida.inventario.id_en(30) == &"semilla_papa" and Partida.inventario.cantidad_en(30) == 5, "las papas de semilla siguen en el espacio 30")
	_ok(Partida.inventario.id_en(0) == &"azadon", "el azadón sigue en la barra")
	_ok(Partida.ranura == 2, "la ranura elegida")
	var parcela := Partida.cultivos.parcela(celda)
	_ok(parcela != null and parcela.cultivo == Partida.cultivo(&"papa") and parcela.dias == 1, "la papa sembrada con 1 día")
	_ok(Partida.finca.esta_quitado("arbol:Arbol12") and Partida.finca.colocado_en(Vector2i(30, 20)) == &"cerca", "el árbol talado y la cerca")
	_ok(Partida.cajon.esta_vacio(), "el cajón quedó vacío (se vendió)")
	_ok(Gente.relaciones.relacion(&"ines").carino == carino_ines and Gente.relaciones.banderas.get("prueba_guardado", false), "el cariño de Inés y las banderas")
	_ok(not Recolectable.registro.esta_lista("res://mapa.tscn:Mora", TimeManager.fecha.dia_total(), 3), "la mora sigue cosechada")
	_ok(Partida.animales.gallinero.gallinas.size() == 2, "las 2 gallinas siguen en el gallinero")
	var lucero := Partida.animales.corral.vaca()
	_ok(lucero != null and lucero.nombre == "Lucero" and lucero.dias_prenez == 8, "Lucero en el corral, preñada de 8 días")

	# --- La finca se arma con lo cargado
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "Inicio")
	await _esperar(3)
	var mundo: Node = main.get_node("Mundo")
	var campo: Node = mundo.get_child(mundo.get_child_count() - 1).get_node("Campo")
	_ok(campo.get_node("Plantas").get_child_count() == 1, "la finca dibuja la papa")

	SaveManager.borrar()
	_ok(not FileAccess.file_exists(RUTA), "borrar() quita el archivo")
	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
