extends GutTest
## Pruebas de AnimalesSim: carga las razas solas, recibe los animales que llegan,
## avisa los cambios y se guarda.

var animales: AnimalesSim


func before_each() -> void:
	animales = AnimalesSim.new()
	animales.azar.seed = 3


func test_carga_las_razas_de_la_carpeta() -> void:
	var criolla := animales.raza(&"gallina_criolla")
	assert_not_null(criolla)
	assert_eq(animales.raza_de_especie(&"gallina"), criolla)
	assert_null(animales.raza_de_especie(&"vaca"), "la vaca todavía no tiene raza")


func test_recibir_una_gallina_la_mete_al_gallinero() -> void:
	var gallina := animales.recibir(&"gallina", {"raza": "gallina_criolla"})
	assert_not_null(gallina)
	assert_eq(animales.gallinero.gallinas.size(), 1)
	assert_eq(gallina.especie, &"gallina")
	assert_eq(gallina.raza, &"gallina_criolla")
	assert_true(gallina.nombre in animales.raza(&"gallina_criolla").nombres, gallina.nombre)
	assert_eq(gallina.edad_dias, animales.raza(&"gallina_criolla").edad_produccion_dias, "llega lista para poner")
	assert_eq(animales.ultimo, gallina)


func test_respeta_el_nombre_y_la_edad_que_traiga() -> void:
	var gallina := animales.recibir(&"gallina", {"nombre": "Josefina", "edad_dias": 30})
	assert_eq(gallina.nombre, "Josefina")
	assert_eq(gallina.edad_dias, 30)


func test_los_ids_no_se_repiten() -> void:
	var a := animales.recibir(&"gallina")
	var b := animales.recibir(&"gallina")
	assert_ne(a.id, b.id)


func test_no_recibe_si_no_hay_sitio_o_no_hay_donde() -> void:
	var capacidad := animales.gallinero.instalacion.capacidad
	for i in capacidad:
		assert_not_null(animales.recibir(&"gallina"))
	assert_false(animales.cabe(&"gallina"))
	assert_null(animales.recibir(&"gallina"), "gallinero lleno")
	assert_false(animales.cabe(&"vaca"), "el corral todavía no existe")
	assert_null(animales.recibir(&"vaca", {"nombre": "Lucero"}))
	assert_null(animales.recibir(&"gallina", {"raza": "no_existe"}))


func test_avisa_cuando_cambia_algo() -> void:
	watch_signals(animales)
	animales.recibir(&"gallina")
	assert_signal_emitted(animales, "cambio")
	animales.nuevo_dia()
	assert_signal_emit_count(animales, "cambio", 2)


func test_nuevo_dia_pasa_la_noche_en_el_gallinero() -> void:
	var gallina := animales.recibir(&"gallina")
	var edad := gallina.edad_dias
	animales.nuevo_dia()
	assert_eq(gallina.edad_dias, edad + 1)
	assert_false(gallina.comio_hoy, "nadie llenó el comedero")


func test_guardar_y_cargar_por_json() -> void:
	animales.recibir(&"gallina", {"nombre": "Pinta"})
	animales.recibir(&"gallina", {"nombre": "Copetona"})
	animales.gallinero.huevos = 1
	var otro := AnimalesSim.new()
	otro.cargar(JSON.parse_string(JSON.stringify(animales.guardar())))
	assert_eq(otro.gallinero.gallinas.size(), 2)
	assert_eq(otro.gallinero.gallinas[1].nombre, "Copetona")
	assert_eq(otro.gallinero.huevos, 1)
	var nueva := otro.recibir(&"gallina")
	for vieja in otro.gallinero.gallinas.slice(0, 2):
		assert_ne(nueva.id, vieja.id, "después de cargar no repite ids")
