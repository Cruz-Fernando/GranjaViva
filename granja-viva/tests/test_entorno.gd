extends GutTest
## Pruebas de los detalles del entorno que dependen de la hora.


func test_el_farol_se_prende_al_atardecer() -> void:
	assert_false(Farol.prendido(12 * 60))
	assert_false(Farol.prendido(18 * 60))
	assert_true(Farol.prendido(18 * 60 + 30))
	assert_true(Farol.prendido(23 * 60))


func test_el_farol_sigue_prendido_despues_de_medianoche() -> void:
	assert_true(Farol.prendido(25 * 60))


func test_las_mariposas_salen_de_dia() -> void:
	assert_true(Fauna.es_su_hora(10 * 60, Fauna.Horario.DIA))
	assert_false(Fauna.es_su_hora(20 * 60, Fauna.Horario.DIA))


func test_los_bichos_de_noche_salen_de_noche() -> void:
	assert_true(Fauna.es_su_hora(20 * 60, Fauna.Horario.NOCHE))
	assert_false(Fauna.es_su_hora(10 * 60, Fauna.Horario.NOCHE))
	assert_true(Fauna.es_su_hora(3 * 60, Fauna.Horario.SIEMPRE))
