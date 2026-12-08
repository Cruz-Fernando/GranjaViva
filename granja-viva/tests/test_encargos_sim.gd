extends GutTest
## Pruebas de los encargos de los vecinos (EncargosSim) y de sus datos.

const CARPETA := "res://data/encargos/pedidos/"
const AJUSTES := preload("res://data/encargos/encargos.tres")
const PERSONAJES := "res://data/personajes/personajes.json"

var enc: EncargosSim


func _encargo(id: StringName, vecino: StringName, objeto := &"huevo", cantidad := 12, plazo := 3, bandera := "") -> EncargoData:
	var e := EncargoData.new()
	e.id = id
	e.vecino = vecino
	e.objeto = objeto
	e.cantidad = cantidad
	e.plazo = plazo
	e.pago = 150
	e.que = "%d cosas" % cantidad
	e.requiere_bandera = bandera
	return e


func _azar(semilla := 7) -> RandomNumberGenerator:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	return azar


func _por_json(datos: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(datos))


func before_each() -> void:
	var ajustes := EncargosData.new()
	ajustes.maximo_activos = 3
	ajustes.maximo_ofrecidos = 2
	ajustes.probabilidad_pedido = 1.0
	ajustes.dias_publicado = 3
	ajustes.dias_para_repetir = 5
	enc = EncargosSim.new(ajustes)
	enc.agregar(_encargo(&"rosalba_huevos", &"rosalba", &"huevo", 12, 3, "primera_gallina"))
	enc.agregar(_encargo(&"efrain_lena", &"efrain", &"lena", 15, 3))
	enc.agregar(_encargo(&"aurelio_papa", &"aurelio", &"papa", 6, 5))
	enc.agregar(_encargo(&"aurelio_maiz", &"aurelio", &"maiz", 6, 6))
	enc.agregar(_encargo(&"camila_pasto", &"camila", &"pasto_corte", 12, 3))


# ---------------------------------------------------------------- datos

func test_los_encargos_de_la_carpeta_estan_bien_hechos() -> void:
	var todos := EncargosSim.new(AJUSTES)
	todos.cargar_carpeta(CARPETA)
	assert_gte(todos.catalogo.size(), 10, "hay al menos 10 encargos")
	var vecinos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PERSONAJES))
	for id in todos.catalogo:
		var e: EncargoData = todos.catalogo[id]
		assert_true(vecinos.has(String(e.vecino)), "%s: el vecino %s no está en personajes.json" % [id, e.vecino])
		var item: ItemData = load("res://data/items/%s.tres" % e.objeto) if ResourceLoader.exists("res://data/items/%s.tres" % e.objeto) else null
		assert_not_null(item, "%s: el objeto %s no existe" % [id, e.objeto])
		assert_ne(e.que, "", "%s: falta 'que'" % id)
		var texto := e.preparar(e.texto_pide).replace("{diana}", "Diana")
		assert_lte(texto.length(), 120, "%s: el pedido no cabe en la caja de diálogo" % id)
		assert_false(texto.contains("{"), "%s: quedó una marca sin cambiar: %s" % [id, texto])
		if e.regalo != &"":
			assert_true(ResourceLoader.exists("res://data/items/%s.tres" % e.regalo), "%s: el regalo no existe" % id)
		if item and e.pago > 0:
			# Un encargo paga un poco más que la tienda (docs/diseno/economia.md).
			var tienda := item.precio_venta * e.cantidad
			assert_between(float(e.pago) / tienda, 1.0, 1.26, "%s: paga %d por lo que en la tienda vale %d" % [id, e.pago, tienda])


func test_el_encargo_de_rosalba_es_el_de_la_historia() -> void:
	var e: EncargoData = load(CARPETA + "rosalba_huevos.tres")
	assert_eq(e.cantidad, 12)
	assert_eq(e.pago, 150)
	assert_eq(e.plazo, 3)
	assert_eq(e.requiere_bandera, "primera_gallina", "pide huevos solo cuando Diana tiene gallinas")


func test_los_ajustes_dicen_maximo_tres() -> void:
	assert_eq(AJUSTES.maximo_activos, 3)


# ---------------------------------------------------------------- pedidos

func test_solo_pide_lo_que_diana_puede_producir() -> void:
	var ids := enc.candidatos({}, 1).map(func(e: EncargoData) -> StringName: return e.id)
	assert_false(ids.has(&"rosalba_huevos"), "sin gallinas no pide huevos")
	ids = enc.candidatos({"primera_gallina": true}, 1).map(func(e: EncargoData) -> StringName: return e.id)
	assert_true(ids.has(&"rosalba_huevos"))


func test_el_pedido_del_dia_se_publica() -> void:
	var e := enc.pedir_del_dia({}, 1, _azar())
	assert_not_null(e)
	assert_true(enc.esta_ofrecido(e.id))
	assert_eq(enc.ofrecido_de(e.vecino), e)


func test_no_se_publican_mas_del_maximo() -> void:
	enc.pedir_del_dia({}, 1, _azar(1))
	enc.pedir_del_dia({}, 1, _azar(2))
	assert_null(enc.pedir_del_dia({}, 1, _azar(3)), "ya hay 2 publicados")
	assert_eq(enc.ofrecidos.size(), 2)


func test_con_probabilidad_cero_no_llega_nada() -> void:
	enc.datos.probabilidad_pedido = 0.0
	assert_null(enc.pedir_del_dia({}, 1, _azar()))


func test_un_vecino_pide_una_cosa_a_la_vez() -> void:
	enc.publicar(&"aurelio_papa", 1)
	assert_true(enc.ocupado(&"aurelio"))
	var ids := enc.candidatos({}, 1).map(func(e: EncargoData) -> StringName: return e.id)
	assert_false(ids.has(&"aurelio_maiz"), "Aurelio ya está pidiendo papa")


func test_lo_publicado_se_despublica_a_los_dias() -> void:
	enc.publicar(&"efrain_lena", 1)
	enc.nuevo_dia(3)
	assert_true(enc.esta_ofrecido(&"efrain_lena"), "dura 3 días: del 1 al 3")
	enc.nuevo_dia(4)
	assert_false(enc.esta_ofrecido(&"efrain_lena"))
	assert_false(enc.se_puede_pedir(enc.encargo(&"efrain_lena"), {}, 5), "espera antes de volver a pedirlo")
	assert_true(enc.se_puede_pedir(enc.encargo(&"efrain_lena"), {}, 9))


# ---------------------------------------------------------------- aceptar

func test_aceptar_corre_el_plazo() -> void:
	enc.publicar(&"rosalba_huevos", 4)
	assert_true(enc.aceptar(&"rosalba_huevos", 4))
	assert_false(enc.esta_ofrecido(&"rosalba_huevos"), "ya no está publicado")
	assert_true(enc.esta_activo(&"rosalba_huevos"))
	assert_eq(enc.dias_que_quedan(&"rosalba_huevos", 4), 3)
	assert_eq(enc.dias_que_quedan(&"rosalba_huevos", 7), 0, "el día 7 es el último")
	assert_eq(enc.activo_de(&"rosalba").id, &"rosalba_huevos")


func test_maximo_tres_aceptados() -> void:
	assert_true(enc.aceptar(&"rosalba_huevos", 1))
	assert_true(enc.aceptar(&"efrain_lena", 1))
	assert_true(enc.aceptar(&"aurelio_papa", 1))
	assert_false(enc.cabe_otro())
	assert_false(enc.aceptar(&"camila_pasto", 1), "el cuarto no cabe")
	assert_false(enc.aceptar(&"rosalba_huevos", 1), "no se acepta dos veces")


func test_rechazar_deja_esperando() -> void:
	enc.publicar(&"camila_pasto", 2)
	enc.rechazar(&"camila_pasto", 2)
	assert_false(enc.esta_ofrecido(&"camila_pasto"))
	assert_false(enc.se_puede_pedir(enc.encargo(&"camila_pasto"), {}, 6))
	assert_true(enc.se_puede_pedir(enc.encargo(&"camila_pasto"), {}, 7))


# ---------------------------------------------------------------- entregar y vencer

func test_faltan_y_listo_para_entregar() -> void:
	enc.aceptar(&"rosalba_huevos", 1)
	assert_eq(enc.faltan(&"rosalba_huevos", {"huevo": 4}), 8)
	assert_null(enc.listo_para_entregar(&"rosalba", {"huevo": 4}))
	assert_eq(enc.faltan(&"rosalba_huevos", {"huevo": 15}), 0)
	assert_eq(enc.listo_para_entregar(&"rosalba", {"huevo": 12}).id, &"rosalba_huevos")
	assert_null(enc.listo_para_entregar(&"efrain", {"lena": 99}), "Efraín no tiene encargo aceptado")


func test_entregar_lo_anota_como_cumplido() -> void:
	enc.aceptar(&"rosalba_huevos", 1)
	assert_true(enc.entregar(&"rosalba_huevos", 2))
	assert_false(enc.esta_activo(&"rosalba_huevos"))
	assert_eq(enc.total_cumplidos(), 1)
	assert_false(enc.entregar(&"rosalba_huevos", 2), "no se entrega dos veces")
	assert_false(enc.se_puede_pedir(enc.encargo(&"rosalba_huevos"), {"primera_gallina": true}, 6), "espera antes de pedir otra vez")


func test_vence_si_pasa_el_plazo() -> void:
	enc.aceptar(&"rosalba_huevos", 1)
	assert_eq(enc.nuevo_dia(4).size(), 0, "el día 4 todavía es el último")
	var vencidos := enc.nuevo_dia(5)
	assert_eq(vencidos.size(), 1)
	assert_eq(vencidos[0].id, &"rosalba_huevos")
	assert_false(enc.esta_activo(&"rosalba_huevos"))
	assert_eq(enc.reclamo_de(&"rosalba").id, &"rosalba_huevos", "Rosalba se lo reclama al hablarle")
	enc.olvidar_reclamo(&"rosalba")
	assert_null(enc.reclamo_de(&"rosalba"))


func test_avisa_cuando_cambia() -> void:
	watch_signals(enc)
	enc.publicar(&"efrain_lena", 1)
	assert_signal_emitted(enc, "cambio")


# ---------------------------------------------------------------- guardado

func test_se_guarda_y_se_carga() -> void:
	enc.publicar(&"camila_pasto", 1)
	enc.aceptar(&"rosalba_huevos", 1)
	enc.aceptar(&"efrain_lena", 1)
	enc.entregar(&"efrain_lena", 2)
	enc.aceptar(&"aurelio_papa", 2)
	enc.nuevo_dia(10)
	enc.publicar(&"camila_pasto", 10)

	var otra := EncargosSim.new(enc.datos)
	for id in enc.catalogo:
		otra.agregar(enc.catalogo[id])
	otra.cargar(_por_json(enc.guardar()))
	assert_eq(otra.guardar(), enc.guardar())
	assert_true(otra.esta_ofrecido(&"camila_pasto"))
	assert_eq(otra.total_cumplidos(), 1)
	assert_eq(otra.reclamo_de(&"rosalba").id, &"rosalba_huevos")


func test_partida_vieja_empieza_sin_encargos() -> void:
	enc.aceptar(&"rosalba_huevos", 1)
	enc.cargar({})
	assert_eq(enc.activos.size(), 0)
	assert_eq(enc.ofrecidos.size(), 0)


func test_se_ignora_un_encargo_que_ya_no_existe() -> void:
	enc.cargar({"activos": [{"id": "ya_no_existe", "dia_limite": 3.0}, {"id": "efrain_lena", "dia_limite": 3.0}]})
	assert_eq(enc.activos.size(), 1)
	assert_eq(enc.dias_que_quedan(&"efrain_lena", 1), 2, "los números del JSON vuelven a ser enteros")
