extends GutTest
## Pruebas de las reglas del calendario: horas, fechas y días de la semana.


func test_formatea_horas_de_la_manana_y_la_tarde() -> void:
	assert_eq(Calendario.formatear_hora(6 * 60), "6:00 a. m.")
	assert_eq(Calendario.formatear_hora(9 * 60 + 10), "9:10 a. m.")
	assert_eq(Calendario.formatear_hora(12 * 60), "12:00 p. m.")
	assert_eq(Calendario.formatear_hora(18 * 60 + 30), "6:30 p. m.")


func test_despues_de_medianoche_vuelve_a_a_m() -> void:
	assert_eq(Calendario.formatear_hora(Calendario.MINUTO_MEDIANOCHE), "12:00 a. m.")
	assert_eq(Calendario.formatear_hora(25 * 60 + 50), "1:50 a. m.")


func test_el_dia_siguiente_suma_uno() -> void:
	var manana := Fecha.new(5, Calendario.Temporada.VERANILLO, 1).siguiente()
	assert_true(manana.es_igual(Fecha.new(6, Calendario.Temporada.VERANILLO, 1)))


func test_despues_del_dia_28_empieza_la_siguiente_temporada() -> void:
	var manana := Fecha.new(28, Calendario.Temporada.VERANO_GRANDE, 1).siguiente()
	assert_true(manana.es_igual(Fecha.new(1, Calendario.Temporada.PRIMERAS_LLUVIAS, 1)))


func test_despues_de_segundas_lluvias_empieza_otro_ano() -> void:
	var manana := Fecha.new(28, Calendario.Temporada.SEGUNDAS_LLUVIAS, 1).siguiente()
	assert_true(manana.es_igual(Fecha.new(1, Calendario.Temporada.VERANO_GRANDE, 2)))


func test_siguiente_no_cambia_la_fecha_original() -> void:
	var hoy := Fecha.new(3, Calendario.Temporada.VERANILLO, 1)
	hoy.siguiente()
	assert_eq(hoy.dia, 3)


func test_el_juego_empieza_un_lunes_y_los_domingos_caen_en_multiplos_de_7() -> void:
	assert_eq(Fecha.new(1).dia_de_la_semana(), "Lunes")
	assert_eq(Fecha.new(7).dia_de_la_semana(), "Domingo")
	assert_eq(Fecha.new(28).dia_de_la_semana(), "Domingo")


func test_cada_temporada_empieza_en_lunes() -> void:
	for t in Calendario.TEMPORADAS_POR_AÑO:
		assert_eq(Fecha.new(1, t, 2).dia_de_la_semana(), "Lunes", Calendario.NOMBRES_TEMPORADA[t])


func test_texto_de_la_fecha() -> void:
	assert_eq(Fecha.new(5, Calendario.Temporada.VERANILLO).texto(), "Veranillo · Día 5")
