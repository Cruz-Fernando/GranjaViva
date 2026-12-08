extends GutTest
## El Tablero de la Junta: aportes, proyectos que se terminan, guardado, y lo que
## pasa en el juego al aportar (Metas).

var junta: JuntaSim


func _proyecto(id: StringName, aportes: Dictionary, dinero: int, requiere := "") -> ProyectoData:
	var p := ProyectoData.new()
	p.id = id
	p.nombre = String(id)
	p.aportes = aportes
	p.dinero = dinero
	p.requiere_bandera = requiere
	return p


func before_each() -> void:
	junta = JuntaSim.new()
	var puente := _proyecto(&"puente", {&"lena": 30, &"fibra": 20}, 250)
	puente.orden = 1
	var camino := _proyecto(&"camino", {&"piedra": 40}, 0, "proyecto_puente_hecho")
	camino.orden = 2
	camino.bono_cajon = 0.1
	junta.agregar(camino)
	junta.agregar(puente)


func test_los_proyectos_de_verdad() -> void:
	var real := JuntaSim.new()
	real.cargar_carpeta()
	assert_eq(real.proyectos.size(), 4)
	var ids := real.proyectos.map(func(p: ProyectoData) -> StringName: return p.id)
	assert_eq(ids, [&"puente_colgante", &"camino_real", &"reserva_nacimiento", &"antena"], "en orden")
	for p in real.proyectos:
		assert_ne(p.nombre, "", "%s sin nombre" % p.id)
		assert_lte(p.descripcion.length(), 170, "%s: la descripción no cabe" % p.id)
		assert_eq(p.aportes.size(), 3, "%s: tres objetos y la plata" % p.id)
		assert_gt(p.dinero, 0)
		for objeto in p.aportes:
			assert_true(ResourceLoader.exists("res://data/items/%s.tres" % objeto), "%s pide %s, que no existe" % [p.id, objeto])
	# Lo que abren las puertas y el encargo de Fernando.
	assert_eq(real.proyecto(&"puente_colgante").bandera_hecho(), "proyecto_puente_colgante_hecho")
	assert_eq(real.proyecto(&"reserva_nacimiento").bandera_hecho(), "proyecto_reserva_nacimiento_hecho")
	assert_eq(real.proyecto(&"antena").bandera_hecho(), Metas.encargos.encargo(&"fernando_pedido_ciudad").requiere_bandera)
	assert_almost_eq(real.proyecto(&"camino_real").bono_cajon, 0.1, 0.001)


func test_orden_y_disponibles() -> void:
	assert_eq(junta.proyectos[0].id, &"puente")
	assert_eq(junta.disponibles({}).size(), 1)
	assert_eq(junta.bloqueados({})[0].id, &"camino")
	assert_eq(junta.disponibles({"proyecto_puente_hecho": true}).size(), 2)


func test_aportar_hasta_lo_que_falta() -> void:
	assert_eq(junta.aportar(&"puente", &"lena", 12), 12)
	assert_eq(junta.falta(&"puente", &"lena"), 18)
	assert_eq(junta.aportar(&"puente", &"lena", 50), 18, "no recibe de más")
	assert_eq(junta.aportar(&"puente", &"lena", 5), 0)
	assert_eq(junta.aportar(&"puente", &"maiz", 5), 0, "lo que no pide no lo recibe")
	assert_eq(junta.aportar_dinero(&"puente", 300), 250)
	assert_eq(junta.falta_dinero(&"puente"), 0)


func test_progreso_y_terminar() -> void:
	assert_eq(junta.progreso(&"puente"), 0.0)
	junta.aportar(&"puente", &"lena", 30)
	assert_almost_eq(junta.progreso(&"puente"), 1.0 / 3.0, 0.001)
	assert_false(junta.completo(&"puente"))
	assert_false(junta.terminar(&"puente"), "no se termina sin todo")
	junta.aportar(&"puente", &"fibra", 20)
	junta.aportar_dinero(&"puente", 250)
	assert_true(junta.completo(&"puente"))
	assert_true(junta.terminar(&"puente"))
	assert_true(junta.esta_hecho(&"puente"))
	assert_false(junta.terminar(&"puente"), "una sola vez")
	assert_eq(junta.aportar(&"puente", &"lena", 1), 0, "terminado no recibe más")
	assert_eq(junta.progreso(&"puente"), 1.0)


func test_bono_del_cajon() -> void:
	assert_eq(junta.bono_cajon(), 0.0)
	junta.aportar(&"camino", &"piedra", 40)
	junta.terminar(&"camino")
	assert_almost_eq(junta.bono_cajon(), 0.1, 0.001)


func test_guardar_y_cargar() -> void:
	junta.aportar(&"puente", &"lena", 7)
	junta.aportar_dinero(&"puente", 100)
	junta.aportar(&"camino", &"piedra", 40)
	junta.terminar(&"camino")
	var datos: Variant = JSON.parse_string(JSON.stringify(junta.guardar()))
	var otra := JuntaSim.new()
	otra.agregar(junta.proyecto(&"puente"))
	otra.agregar(junta.proyecto(&"camino"))
	otra.cargar(datos)
	assert_eq(otra.aportado_de(&"puente", &"lena"), 7)
	assert_eq(otra.dinero_aportado(&"puente"), 100)
	assert_true(otra.esta_hecho(&"camino"))


func test_partida_vieja_y_proyectos_que_ya_no_existen() -> void:
	junta.cargar({})
	assert_eq(junta.hechos.size(), 0)
	junta.cargar({"aportado": {"viejo": {"lena": 3}}, "dinero": {"viejo": 5}, "hechos": ["viejo"]})
	assert_eq(junta.aportado.size(), 0)
	assert_eq(junta.hechos.size(), 0)


# ---------------------------------------------------------------- en el juego

var _gente: Dictionary
var _partida: Dictionary
var _metas: Dictionary


func _guardar_todo() -> void:
	_gente = Gente.guardar()
	_partida = Partida.guardar()
	_metas = Metas.guardar()
	Metas.cargar({})
	Partida.inventario.cargar([])
	Gente.relaciones.banderas["tablero_junta_abierto"] = true


func _devolver_todo() -> void:
	Gente.cargar(_gente)
	Partida.cargar(_partida)
	Metas.cargar(_metas)


func test_metas_aportar_quita_de_la_mochila() -> void:
	_guardar_todo()
	Partida.inventario.agregar(&"lena", 40)
	assert_eq(Metas.aportar_objeto(&"puente_colgante", &"lena"), 30)
	assert_eq(Partida.inventario.cantidad(&"lena"), 10, "se queda con lo que sobra")
	assert_true(Gente.relaciones.banderas.has("junta_primer_aporte"))
	assert_eq(Metas.aportar_objeto(&"puente_colgante", &"fibra"), 0, "no lleva fibra")
	assert_eq(Metas.lineas_junta(), ["El puente colgante: 25 %"] as Array[String])
	_devolver_todo()


func test_metas_aportar_dinero() -> void:
	_guardar_todo()
	Partida.dinero = 120
	assert_eq(Metas.aportar_dinero(&"puente_colgante"), 50)
	assert_eq(Partida.dinero, 70)
	Partida.dinero = 10
	assert_eq(Metas.aportar_dinero(&"puente_colgante"), 0, "no le alcanza")
	assert_eq(Partida.dinero, 10)
	assert_eq(Metas.junta.dinero_aportado(&"puente_colgante"), 50)
	_devolver_todo()


func test_metas_terminar_el_puente() -> void:
	_guardar_todo()
	var carino_efrain := Gente.relaciones.relacion(&"efrain").carino
	watch_signals(EventBus)
	Partida.dinero = 1000
	Partida.inventario.agregar(&"lena", 30)
	Partida.inventario.agregar(&"fibra", 20)
	Partida.inventario.agregar(&"piedra", 10)
	for objeto in [&"lena", &"fibra", &"piedra"]:
		Metas.aportar_objeto(&"puente_colgante", objeto)
	for i in 5:
		Metas.aportar_dinero(&"puente_colgante")
	assert_true(Metas.junta.esta_hecho(&"puente_colgante"))
	assert_true(Gente.relaciones.banderas.has("proyecto_puente_colgante_hecho"), "abre el bosque")
	assert_gt(Gente.relaciones.relacion(&"efrain").carino, carino_efrain)
	assert_signal_emitted_with_parameters(EventBus, "mensaje_importante", ["¡La Junta terminó el puente colgante! Ya se puede subir al bosque de niebla."])
	assert_eq(Partida.dinero, 750)
	assert_eq(Partida.inventario.cantidad(&"semilla_maiz"), 10, "la Junta le regala semilla de maíz")
	assert_signal_emitted_with_parameters(EventBus, "mensaje", ["Don Efraín le dio 10 semillas de maíz de parte de la Junta, por ayudar."])
	# Ahora salen el camino y la Reserva.
	assert_eq(Metas.junta.disponibles(Gente.relaciones.banderas).size(), 2)
	_devolver_todo()


func test_metas_camino_real_sube_el_cajon_y_se_guarda() -> void:
	_guardar_todo()
	var antes := Partida.precio_cajon(&"papa")
	Metas.junta.aportado["camino_real"] = {"piedra": 40, "camino_piedra": 10, "lena": 10}
	Metas.junta.dinero["camino_real"] = 250
	assert_true(Metas.terminar_proyecto(&"camino_real"))
	assert_eq(Partida.texto_pago_cajon(), "La chiva de Yeison paga el 90 %")
	assert_gt(Partida.precio_cajon(&"papa"), antes)
	var guardado := Metas.guardar()
	Metas.cargar({})
	assert_eq(Partida.bono_cajon, 0.0, "partida sin la Junta: 80 %")
	Metas.cargar(JSON.parse_string(JSON.stringify(guardado)))
	assert_almost_eq(Partida.bono_cajon, 0.1, 0.001, "al cargar vuelve el 90 %")
	_devolver_todo()
	assert_eq(Partida.bono_cajon, 0.0)


# ---------------------------------------------------------------- lo que se nota

func test_vecinos_y_radio_comentan_los_proyectos() -> void:
	# Banderas que alguna charla de un vecino pide en su condición.
	var comentadas := {}
	for archivo in ResourceLoader.list_directory("res://data/dialogos/"):
		if not archivo.ends_with(".json"):
			continue
		var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogos/" + archivo))
		if not datos is Dictionary:
			continue
		for linea: Dictionary in datos.get("lineas", []):
			if linea.get("tipo", "") == "charla":
				comentadas[String(linea.get("cond", {}).get("bandera", ""))] = true
	var radio := FileAccess.get_file_as_string("res://data/radio/radio.json")
	for bandera in ["proyecto_puente_colgante_hecho", "proyecto_camino_real_hecho", "proyecto_reserva_nacimiento_hecho", "proyecto_antena_hecho", "primer_encargo_cumplido"]:
		assert_true(comentadas.has(bandera), "algún vecino comenta %s" % bandera)
		assert_true(radio.contains('"cond": { "bandera": "%s" }' % bandera), "la radio anuncia %s" % bandera)


func test_efrain_comenta_el_puente_en_la_charla() -> void:
	var guardado := Gente.guardar()
	Gente.relaciones.banderas["proyecto_puente_colgante_hecho"] = true
	var lineas := Gente.dialogos.lineas_que_cumplen(&"efrain", "charla", Gente.contexto(&"efrain"))
	assert_true(lineas.any(func(l: Dictionary) -> bool: return l["id"] == "efrain_charla_puente"))
	Gente.cargar(guardado)
