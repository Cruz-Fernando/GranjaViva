extends GutTest
## Pruebas del registro de plantas cosechadas: cuándo vuelven a dar.

var registro: RecolectablesSim


func before_each() -> void:
	registro = RecolectablesSim.new()


func test_una_planta_nunca_cosechada_esta_lista() -> void:
	assert_true(registro.esta_lista("vereda:Mora1", 10, 3))


func test_recien_cosechada_no_esta_lista() -> void:
	registro.cosechar("vereda:Mora1", 10)
	assert_false(registro.esta_lista("vereda:Mora1", 10, 3))
	assert_false(registro.esta_lista("vereda:Mora1", 12, 3))


func test_vuelve_a_dar_cuando_pasan_los_dias() -> void:
	registro.cosechar("vereda:Mora1", 10)
	assert_true(registro.esta_lista("vereda:Mora1", 13, 3))


func test_cosechar_una_planta_no_afecta_a_otra() -> void:
	registro.cosechar("vereda:Mora1", 10)
	assert_true(registro.esta_lista("vereda:Mora2", 10, 3))


func test_se_puede_guardar_y_cargar() -> void:
	registro.cosechar("rio:Berros1", 7)
	var otro := RecolectablesSim.new()
	otro.cargar(registro.guardar())
	assert_false(otro.esta_lista("rio:Berros1", 8, 2))
	assert_true(otro.esta_lista("rio:Berros1", 9, 2))
