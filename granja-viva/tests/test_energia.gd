extends GutTest
## Pruebas de la energía de Diana.

var energia: Energia


func before_each() -> void:
	energia = Energia.new(100)


func test_empieza_llena() -> void:
	assert_eq(energia.actual, 100)


func test_gastar_resta() -> void:
	assert_true(energia.gastar(2))
	assert_eq(energia.actual, 98)


func test_si_no_alcanza_no_gasta_nada() -> void:
	energia.gastar(99)
	assert_false(energia.gastar(2))
	assert_eq(energia.actual, 1)


func test_dormir_la_llena() -> void:
	energia.gastar(60)
	energia.recuperar_al_dormir(false)
	assert_eq(energia.actual, 100)


func test_trasnochar_recupera_menos() -> void:
	energia.gastar(60)
	energia.recuperar_al_dormir(true)
	assert_eq(energia.actual, 70)
