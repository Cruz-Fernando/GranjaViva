extends GutTest
## Pruebas del color de la luz según la hora.


func test_al_mediodia_la_luz_es_blanca() -> void:
	assert_eq(LuzDelDia.color_para(12 * 60), Color.WHITE)


func test_la_noche_es_mas_oscura_que_el_amanecer() -> void:
	var amanecer := LuzDelDia.color_para(6 * 60)
	var noche := LuzDelDia.color_para(23 * 60)
	assert_lt(noche.get_luminance(), amanecer.get_luminance())


func test_entre_dos_horas_el_color_se_mezcla() -> void:
	var siete := LuzDelDia.color_para(7 * 60)
	assert_almost_eq(siete.b, (0.72 + 1.0) / 2.0, 0.001)
