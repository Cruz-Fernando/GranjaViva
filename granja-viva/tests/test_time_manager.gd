extends GutTest
## Pruebas del reloj: cómo avanza la hora y qué pasa al dormir.

var reloj: Node


func before_each() -> void:
	reloj = load("res://autoload/time_manager.gd").new()
	reloj.corriendo = false
	add_child_autofree(reloj)
	watch_signals(reloj)


func test_empieza_el_primer_dia_a_las_6() -> void:
	assert_eq(reloj.minuto_del_dia, 6 * 60)
	assert_true(reloj.fecha.es_igual(Fecha.new(1, Calendario.Temporada.VERANO_GRANDE, 1)))
	assert_eq(reloj.hora_texto(), "6:00 a. m.")


func test_avanzar_minutos_avisa_la_hora_nueva() -> void:
	reloj.avanzar_minutos(10)
	assert_eq(reloj.minuto_del_dia, 6 * 60 + 10)
	assert_signal_emitted_with_parameters(reloj, "hora_cambiada", [6 * 60 + 10])


func test_un_dia_de_6_a_medianoche_dura_unos_14_minutos_reales() -> void:
	reloj.corriendo = true
	# Un milisegundo de margen: 840 / 108 pasos no da exacto en decimales.
	reloj._process(14.0 * 60.0 + 0.001)
	assert_eq(reloj.minuto_del_dia, Calendario.MINUTO_MEDIANOCHE)


func test_dormir_pasa_al_dia_siguiente_a_las_6() -> void:
	reloj.avanzar_minutos(12 * 60)
	reloj.dormir()
	assert_eq(reloj.fecha.dia, 2)
	assert_eq(reloj.minuto_del_dia, 6 * 60)
	assert_signal_emitted(reloj, "dia_terminado")
	assert_signal_emitted(reloj, "dia_empezado")
	assert_false(reloj.trasnocho)


func test_dia_terminado_lleva_la_fecha_del_dia_que_acaba() -> void:
	reloj.dormir()
	var fecha_que_termino: Fecha = get_signal_parameters(reloj, "dia_terminado")[0]
	assert_eq(fecha_que_termino.dia, 1)


func test_acostarse_despues_de_medianoche_es_trasnochar() -> void:
	reloj.avanzar_minutos(19 * 60)  # 1:00 a. m.
	reloj.dormir()
	assert_true(reloj.trasnocho)


func test_a_las_2_de_la_manana_se_queda_dormida() -> void:
	reloj.avanzar_minutos(Calendario.MINUTO_LIMITE - Calendario.MINUTO_DESPERTAR)
	assert_eq(reloj.fecha.dia, 2)
	assert_eq(reloj.minuto_del_dia, 6 * 60)
	assert_true(reloj.trasnocho)


func test_al_cambiar_de_temporada_avisa() -> void:
	reloj.fecha = Fecha.new(28, Calendario.Temporada.VERANO_GRANDE, 1)
	reloj.dormir()
	assert_signal_emitted_with_parameters(reloj, "temporada_cambiada", [Calendario.Temporada.PRIMERAS_LLUVIAS])


func test_quieto_si_no_esta_corriendo() -> void:
	reloj._process(60.0)
	assert_eq(reloj.minuto_del_dia, 6 * 60)
