extends GutTest
## Pruebas de las decisiones de los bichos: perseguir, morder, huir y ahuyentar.

const ABEJA := preload("res://data/enemigos/abeja.tres")
const AVISPA := preload("res://data/enemigos/avispa.tres")
const CULEBRA := preload("res://data/enemigos/culebra.tres")
const RATA := preload("res://data/enemigos/rata.tres")
const ZORRO := preload("res://data/enemigos/zorro.tres")

const E := EnemigoSim.Estado


func test_todos_quitan_un_corazon_y_ninguno_se_mata() -> void:
	for datos: EnemigoData in [ABEJA, AVISPA, CULEBRA, RATA, ZORRO]:
		assert_eq(datos.danio, 1, "%s quita 1 corazón" % datos.id)
		assert_true(ResourceLoader.exists(datos.sprite_temporal), "%s tiene dibujo temporal" % datos.id)


func test_los_insectos_no_se_ahuyentan_a_golpes() -> void:
	for datos: EnemigoData in [ABEJA, AVISPA]:
		var bicho := EnemigoSim.new(datos)
		bicho.perseguir()
		for h in [ItemData.Herramienta.AZADON, ItemData.Herramienta.HACHA, ItemData.Herramienta.PICO]:
			assert_false(bicho.recibir_golpe(h), "a %s no se le pega" % datos.id)
		assert_eq(bicho.estado, E.PERSIGUE)


func test_las_abejas_corren_menos_que_diana() -> void:
	assert_lt(ABEJA.velocidad, 80.0, "Diana camina a 80 px/s y las puede dejar atrás")
	assert_gt(AVISPA.velocidad, ABEJA.velocidad, "las avispas son más bravas")
	assert_gt(AVISPA.radio_abandono, ABEJA.radio_abandono)


func test_tranquilo_hasta_que_diana_se_acerca() -> void:
	var rata := EnemigoSim.new(RATA)
	assert_eq(rata.actualizar(0.1, 100.0), E.QUIETO)
	assert_eq(rata.actualizar(0.1, RATA.radio_alerta - 1.0), E.PERSIGUE)


func test_el_enjambre_no_sale_solo_por_acercarse() -> void:
	var enjambre := EnemigoSim.new(ABEJA)
	assert_eq(enjambre.actualizar(0.1, 1.0), E.QUIETO, "lo alborota el panal, no la cercanía")


func test_si_diana_se_aleja_el_enjambre_se_va() -> void:
	var enjambre := EnemigoSim.new(ABEJA)
	enjambre.perseguir()
	assert_eq(enjambre.actualizar(0.1, 50.0), E.PERSIGUE)
	assert_eq(enjambre.actualizar(0.1, ABEJA.radio_abandono + 1.0), E.HUYE)
	enjambre.actualizar(ABEJA.segundos_huida, 300.0)
	assert_eq(enjambre.estado, E.SE_FUE)


func test_si_diana_se_mete_al_agua_el_enjambre_se_va() -> void:
	var enjambre := EnemigoSim.new(ABEJA)
	enjambre.perseguir()
	assert_eq(enjambre.actualizar(0.1, 5.0, true), E.HUYE)


func test_al_agua_no_le_importa_a_la_rata() -> void:
	var rata := EnemigoSim.new(RATA)
	rata.perseguir()
	assert_eq(rata.actualizar(0.1, 5.0, true), E.PERSIGUE)


func test_el_enjambre_se_cansa() -> void:
	var enjambre := EnemigoSim.new(ABEJA)
	enjambre.perseguir()
	for i in roundi(ABEJA.segundos_persecucion * 10.0) - 1:
		enjambre.actualizar(0.1, 20.0)
	assert_eq(enjambre.estado, E.PERSIGUE)
	enjambre.actualizar(0.2, 20.0)
	assert_eq(enjambre.estado, E.HUYE)


func test_la_rata_que_pierde_a_diana_vuelve_a_comer() -> void:
	var rata := EnemigoSim.new(RATA)
	rata.perseguir()
	assert_eq(rata.actualizar(0.1, RATA.radio_abandono + 1.0), E.QUIETO)


func test_pica_al_alcanzarla_y_espera_para_la_siguiente() -> void:
	var enjambre := EnemigoSim.new(ABEJA)
	assert_false(enjambre.puede_morder(1.0), "tranquilo no pica")
	enjambre.perseguir()
	assert_false(enjambre.puede_morder(ABEJA.radio_mordisco + 1.0), "lejos no alcanza")
	assert_true(enjambre.puede_morder(ABEJA.radio_mordisco - 1.0))
	enjambre.morder()
	assert_false(enjambre.puede_morder(1.0), "acaba de picar")
	enjambre.actualizar(ABEJA.segundos_entre_mordiscos + 0.05, 1.0)
	assert_true(enjambre.puede_morder(1.0))


func test_la_culebra_pica_si_la_pisan() -> void:
	var culebra := EnemigoSim.new(CULEBRA)
	assert_eq(culebra.estado, E.QUIETO)
	assert_true(culebra.puede_morder(2.0), "pisarla: pica aunque esté tranquila")


func test_la_culebra_solo_se_alerta_de_frente() -> void:
	var culebra := EnemigoSim.new(CULEBRA)
	assert_eq(culebra.actualizar(0.1, 15.0, false, false), E.QUIETO, "por detrás no se entera")
	assert_eq(culebra.actualizar(0.1, 15.0, false, true), E.PERSIGUE, "de frente se le tira")


func test_la_culebra_se_espanta_con_el_hacha() -> void:
	var culebra := EnemigoSim.new(CULEBRA)
	assert_false(culebra.recibir_golpe(ItemData.Herramienta.AZADON), "el azadón no le sirve")
	assert_true(culebra.recibir_golpe(ItemData.Herramienta.HACHA))
	assert_eq(culebra.estado, E.HUYE)
	assert_false(culebra.puede_morder(1.0), "huyendo no pica")


func test_la_rata_huye_de_un_golpe() -> void:
	var rata := EnemigoSim.new(RATA)
	assert_true(rata.recibir_golpe(ItemData.Herramienta.AZADON))
	assert_eq(rata.estado, E.HUYE)
	rata.actualizar(RATA.segundos_huida, 10.0)
	assert_eq(rata.estado, E.SE_FUE, "no muere: se va")


func test_el_zorro_necesita_dos_golpes() -> void:
	var zorro := EnemigoSim.new(ZORRO)
	assert_true(zorro.recibir_golpe(ItemData.Herramienta.PICO))
	assert_ne(zorro.estado, E.HUYE)
	assert_true(zorro.recibir_golpe(ItemData.Herramienta.HACHA))
	assert_eq(zorro.estado, E.HUYE)


func test_el_humo_espanta_a_los_insectos_y_no_a_las_plagas() -> void:
	var enjambre := EnemigoSim.new(ABEJA)
	enjambre.perseguir()
	assert_true(enjambre.humo())
	assert_eq(enjambre.estado, E.HUYE)
	var rata := EnemigoSim.new(RATA)
	assert_false(rata.humo())


func test_con_diana_desmayada_todos_se_van() -> void:
	var zorro := EnemigoSim.new(ZORRO)
	zorro.perseguir()
	assert_eq(zorro.actualizar(0.1, 5.0, false, true, true), E.HUYE)
	var rata := EnemigoSim.new(RATA)
	assert_eq(rata.actualizar(0.1, 5.0, false, true, true), E.QUIETO, "tranquila no la ataca")
