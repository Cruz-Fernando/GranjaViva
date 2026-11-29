extends GutTest
## Pruebas de la pesca: esperar el pique y jalar a tiempo.

const PECES := {&"trucha": 3, &"capitan": 1}


func _pesca(semilla := 1) -> PescaSim:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	return PescaSim.new(PECES, azar)


func test_empieza_esperando_y_elige_un_pez_de_la_lista() -> void:
	var pesca := _pesca()
	assert_eq(pesca.estado, PescaSim.Estado.ESPERANDO)
	assert_has(PECES.keys(), pesca.pez)


func test_despues_de_la_espera_pica() -> void:
	var pesca := _pesca()
	pesca.avanzar(PescaSim.ESPERA_MAXIMA + 0.01)
	assert_eq(pesca.estado, PescaSim.Estado.PICANDO)


func test_jalar_cuando_pica_atrapa_el_pez() -> void:
	var pesca := _pesca()
	pesca.avanzar(PescaSim.ESPERA_MAXIMA + 0.01)
	pesca.jalar()
	assert_eq(pesca.estado, PescaSim.Estado.ATRAPADO)


func test_jalar_antes_de_tiempo_espanta_el_pez() -> void:
	var pesca := _pesca()
	pesca.jalar()
	assert_eq(pesca.estado, PescaSim.Estado.ESCAPADO)


func test_si_no_jala_a_tiempo_el_pez_se_va() -> void:
	var pesca := _pesca()
	pesca.avanzar(PescaSim.ESPERA_MAXIMA + 0.01)
	pesca.avanzar(PescaSim.VENTANA_MAXIMA + 0.01)
	assert_eq(pesca.estado, PescaSim.Estado.ESCAPADO)


func test_cuando_termina_ya_no_cambia() -> void:
	var pesca := _pesca()
	pesca.jalar()
	pesca.avanzar(10.0)
	pesca.jalar()
	assert_eq(pesca.estado, PescaSim.Estado.ESCAPADO)


func test_los_peces_comunes_salen_mas() -> void:
	var truchas := 0
	for semilla in 200:
		if _pesca(semilla).pez == &"trucha":
			truchas += 1
	assert_between(truchas, 120, 180, "Con peso 3 a 1, la trucha debe salir cerca del 75 %")
