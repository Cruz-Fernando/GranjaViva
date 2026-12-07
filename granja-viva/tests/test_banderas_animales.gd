extends GutTest
## La bandera primera_gallina: queda puesta cuando el gallinero tiene su primera gallina.

var gente: Node


func before_each() -> void:
	gente = load("res://autoload/gente.gd").new()


func after_each() -> void:
	gente.free()


func test_sin_gallinas_no_hay_bandera() -> void:
	var animales := AnimalesSim.new()
	animales.recibir(&"vaca", {"nombre": "Lucero"})
	gente.anotar_animales(animales)
	assert_false(gente.relaciones.banderas.has(gente.BANDERA_PRIMERA_GALLINA), "Lucero no cuenta")


func test_con_la_primera_gallina_queda_puesta() -> void:
	var animales := AnimalesSim.new()
	animales.recibir(&"gallina")
	gente.anotar_animales(animales)
	assert_true(gente.relaciones.banderas.get("primera_gallina", false))
	assert_true(gente.relaciones.banderas.get("gallinas_llegaron", false), "el otro nombre que usan algunos diálogos")


func test_el_nombre_es_el_que_usan_los_dialogos() -> void:
	assert_eq(gente.BANDERA_PRIMERA_GALLINA, "primera_gallina")
