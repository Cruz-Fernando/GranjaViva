extends GutTest
## Los encargos con la mochila, el dinero y los vecinos de verdad (autoloads
## Metas, Gente y Partida): aceptar, entregar hablando, vencer y la radio.

var _gente: Dictionary
var _partida: Dictionary
var _metas: Dictionary


func before_each() -> void:
	_gente = Gente.guardar()
	_partida = Partida.guardar()
	_metas = Metas.guardar()
	Metas.encargos.cargar({})
	Partida.inventario.cargar([])


func after_each() -> void:
	Gente.cargar(_gente)
	Partida.cargar(_partida)
	Metas.cargar(_metas)


func test_carga_los_encargos_de_data() -> void:
	assert_not_null(Metas.encargos.encargo(&"rosalba_huevos"))
	assert_eq(Metas.encargos.datos.maximo_activos, 3)


func test_entregar_hablando_paga_y_sube_el_carino() -> void:
	assert_true(Metas.aceptar_encargo(&"rosalba_huevos"))
	assert_true(Metas.escena_entrega(&"rosalba").is_empty(), "sin los huevos no hay entrega")
	Partida.inventario.agregar(&"huevo", 14)
	var escena := Metas.escena_entrega(&"rosalba")
	assert_eq(escena.get("id"), Metas.ESCENA_ENTREGA)
	var dinero := Partida.dinero
	var r := Gente.relaciones.relacion(&"rosalba")
	var carino := r.carino
	var confianza := r.confianza
	# El efecto va en el paso donde ella da las gracias (como lo aplica la caja de diálogo).
	Gente.aplicar_efectos(&"rosalba", escena["pasos"][1]["efectos"])
	assert_eq(Partida.inventario.cantidad(&"huevo"), 2, "se lleva los 12 huevos")
	assert_eq(Partida.dinero, dinero + 150)
	assert_eq(r.carino, carino + 5)
	assert_eq(r.confianza, confianza + 8)
	assert_eq(r.animos.get("gratitud"), 1.0)
	assert_true(Gente.relaciones.banderas.has("encargo_rosalba_huevos_cumplido"))
	assert_true(Gente.relaciones.banderas.has(Metas.BANDERA_PRIMER_ENCARGO))
	assert_false(Metas.encargos.esta_activo(&"rosalba_huevos"))


func test_el_regalo_de_la_abuela() -> void:
	Metas.aceptar_encargo(&"ines_huevos")
	Partida.inventario.agregar(&"huevo", 6)
	assert_true(Metas.entregar_encargo(&"ines_huevos"))
	assert_eq(Partida.inventario.cantidad(&"semilla_fresa"), 3, "la abuela no paga: regala plántulas")


func test_la_escena_de_entrega_gana_a_las_de_la_historia() -> void:
	Metas.aceptar_encargo(&"rosalba_huevos")
	Partida.inventario.agregar(&"huevo", 12)
	Gente.relaciones.relacion(&"rosalba").escena_hoy = false
	assert_eq(Gente.escena_disponible(&"rosalba").get("id"), Metas.ESCENA_ENTREGA)


func test_entregar_no_gasta_la_escena_del_dia() -> void:
	Metas.aceptar_encargo(&"rosalba_huevos")
	Partida.inventario.agregar(&"huevo", 12)
	var r := Gente.relaciones.relacion(&"rosalba")
	r.escena_hoy = true  # lo pone la caja de diálogo al abrir la escena
	Metas.aplicar_efectos(&"rosalba", {"entrega_encargo": "rosalba_huevos"})
	assert_false(r.escena_hoy)


func test_el_vecino_pide_lo_publicado() -> void:
	Metas.encargos.publicar(&"efrain_lena", Metas.hoy())
	var escena := Metas.escena_pide(&"efrain")
	assert_eq(escena.get("id"), Metas.ESCENA_PIDE)
	var opciones: Array = escena["pasos"][-1]["opciones"]
	assert_eq(opciones.size(), 2)
	Gente.aplicar_efectos(&"efrain", opciones[0]["efectos"])
	assert_true(Metas.encargos.esta_activo(&"efrain_lena"), "la primera opción lo acepta")


func test_decir_que_no() -> void:
	Metas.encargos.publicar(&"efrain_lena", Metas.hoy())
	var opciones: Array = Metas.escena_pide(&"efrain")["pasos"][-1]["opciones"]
	Gente.aplicar_efectos(&"efrain", opciones[1]["efectos"])
	assert_false(Metas.encargos.esta_activo(&"efrain_lena"))
	assert_false(Metas.encargos.esta_ofrecido(&"efrain_lena"))


func test_con_tres_encargos_nadie_pide_mas() -> void:
	for id in [&"rosalba_huevos", &"aurelio_papa", &"camila_pasto"]:
		assert_true(Metas.aceptar_encargo(id))
	Metas.encargos.publicar(&"efrain_lena", Metas.hoy())
	assert_true(Metas.escena_pide(&"efrain").is_empty())
	assert_false(Metas.aceptar_encargo(&"efrain_lena"))


func test_si_vence_baja_el_carino_y_reclama() -> void:
	Metas.aceptar_encargo(&"rosalba_huevos")
	var r := Gente.relaciones.relacion(&"rosalba")
	var carino := r.carino
	var confianza := r.confianza
	# Se adelanta el límite: ya venció.
	Metas.encargos.activos[0]["dia_limite"] = Metas.hoy() - 1
	Metas.encargos.datos.probabilidad_pedido = 0.0
	Metas.nuevo_dia()
	Metas.encargos.datos.probabilidad_pedido = 0.7
	assert_eq(r.carino, carino - 3)
	assert_eq(r.confianza, maxi(0, confianza - 10))
	assert_gte(float(r.animos.get("molestia", 0.0)), 1.0)
	r.escena_hoy = false
	var escena := Gente.escena_disponible(&"rosalba")
	assert_eq(escena.get("id"), Metas.ESCENA_RECLAMO)
	Gente.aplicar_efectos(&"rosalba", escena["pasos"][0]["efectos"])
	assert_null(Metas.encargos.reclamo_de(&"rosalba"), "lo reclama una sola vez")


func test_la_escena_de_rosalba_abre_el_encargo() -> void:
	var escena := Gente.dialogos.escena(&"rosalba", "rosalba_primer_encargo")
	assert_false(escena.is_empty())
	Gente.aplicar_efectos(&"rosalba", escena["pasos"][-1]["opciones"][0]["efectos"])
	assert_true(Metas.encargos.esta_activo(&"rosalba_huevos"))


func test_la_radio_anuncia_los_pedidos() -> void:
	Metas.encargos.publicar(&"aurelio_papa", Metas.hoy())
	var avisos := Metas.avisos_radio()
	assert_eq(avisos.size(), 1)
	assert_string_contains(avisos[0], "Don Aurelio")
	assert_string_contains(avisos[0], "6 papas")
	var radio := RadioSim.new()
	radio.cargar_texto('{"lineas": []}')
	var lineas := radio.transmision({}, [], {}, RandomNumberGenerator.new(), -1, avisos)
	assert_eq(lineas[RadioSim.ORDEN.find("noticia") + 1], avisos[0], "va después de la noticia")


func test_lineas_del_panel() -> void:
	Metas.aceptar_encargo(&"rosalba_huevos")
	Partida.inventario.agregar(&"huevo", 4)
	var lineas := Metas.lineas_encargos()
	assert_eq(lineas.size(), 1)
	assert_eq(lineas[0], "Rosalba: Huevo 4/12 · quedan 3 días")
	assert_eq(Metas.linea_encargo("Rosalba", "Huevo", 20, 12, 0), "Rosalba: Huevo 12/12 · último día")


func test_se_guarda_con_la_partida() -> void:
	Metas.aceptar_encargo(&"rosalba_huevos")
	var datos := SaveManager.datos()
	assert_true(datos.has("metas"))
	Metas.cargar({})
	assert_false(Metas.encargos.esta_activo(&"rosalba_huevos"))
	Metas.cargar(JSON.parse_string(JSON.stringify(datos["metas"])))
	assert_true(Metas.encargos.esta_activo(&"rosalba_huevos"))
