extends GutTest
## Pruebas de la ficha de un animal: nutrición, salud, bienestar, enfermar,
## curarse sin morir y la fórmula de producción del diseño.
## Usan una raza armada aquí con números fijos, para que no fallen cuando Diana
## ajuste gallina_criolla.tres.

var raza: RazaData
var animal: AnimalSim
var azar: RandomNumberGenerator


func before_each() -> void:
	raza = RazaData.new()
	raza.id = &"prueba"
	raza.especie = &"gallina"
	raza.potencial = 0.8
	raza.edad_produccion_dias = 0
	raza.energia_requerida = 2.5
	raza.proteina_requerida = 0.16
	raza.ajuste_nutricion = 0.5
	raza.nutricion_minima = 0.5
	raza.umbral_enfermedad = 0.4
	raza.dias_para_recuperarse = 3
	raza.salud_sube_con_cuidado = 0.1
	raza.salud_baja_sin_comida = 0.15
	raza.salud_baja_sin_agua = 0.2
	raza.salud_baja_desnutricion = 0.05
	animal = AnimalSim.new()
	animal.id = "gallina_1"
	animal.nombre = "Pinta"
	animal.especie = &"gallina"
	animal.raza = raza.id
	azar = RandomNumberGenerator.new()
	azar.seed = 7


func _cuidar(dias: int) -> void:
	for i in dias:
		animal.pasar_dia(raza, 1.0, 1.0, 1.0)


func _descuidar(dias: int) -> void:
	for i in dias:
		animal.pasar_dia(raza, 0.0, 0.0, 0.0)


func test_bien_cuidado_sigue_sano() -> void:
	_cuidar(10)
	assert_almost_eq(animal.salud, 1.0, 0.001)
	assert_almost_eq(animal.bienestar, 1.0, 0.001)
	assert_almost_eq(animal.nutricion, 1.0, 0.01)
	assert_false(animal.enfermo)
	assert_eq(animal.edad_dias, 10, "cada noche cumple un día")


func test_la_racion_manda_el_nutriente_que_mas_falta() -> void:
	assert_almost_eq(raza.factor_racion(3.0, 0.16, 0.0), 1.0, 0.001, "con todo lo que pide")
	assert_almost_eq(raza.factor_racion(3.3, 0.08, 0.0), 0.5, 0.001, "la mitad de la proteína")
	assert_almost_eq(raza.factor_racion(1.25, 0.20, 0.0), 0.5, 0.001, "la mitad de la energía")
	assert_almost_eq(raza.factor_racion(0.0, 0.0, 0.0), 0.0, 0.001, "nada")
	assert_almost_eq(RazaData.new().factor_racion(0.0, 0.0, 0.0), 1.0, 0.001, "una raza que no exige nada")


func test_poca_proteina_baja_la_nutricion_despacio() -> void:
	animal.pasar_dia(raza, 1.0, 1.0, 0.5)
	assert_almost_eq(animal.nutricion, 0.75, 0.001, "se acerca la mitad del camino")
	for i in 10:
		animal.pasar_dia(raza, 1.0, 1.0, 0.5)
	assert_almost_eq(animal.nutricion, 0.5, 0.01, "termina en lo que da la ración")


func test_produccion_es_potencial_por_nutricion_salud_y_bienestar() -> void:
	animal.nutricion = 0.5
	animal.salud = 0.8
	animal.bienestar = 0.5
	assert_almost_eq(animal.produccion_esperada(raza), 0.8 * 0.5 * 0.8 * 0.5, 0.0001)


func test_sin_agua_o_sin_comida_no_produce() -> void:
	animal.pasar_dia(raza, 1.0, 0.0, 1.0)
	assert_false(animal.bebio_hoy)
	assert_false(animal.puede_producir(raza))
	assert_eq(animal.producir(raza, azar), 0)
	animal.pasar_dia(raza, 0.0, 1.0, 0.0)
	assert_false(animal.comio_hoy)
	assert_eq(animal.producir(raza, azar), 0)


func test_no_produce_antes_de_la_edad() -> void:
	raza.edad_produccion_dias = 100
	_cuidar(5)
	assert_false(animal.puede_producir(raza))
	animal.edad_dias = 100
	assert_true(animal.puede_producir(raza))


func test_la_fraccion_es_probabilidad_y_lo_entero_es_seguro() -> void:
	raza.potencial = 2.5
	var total := 0
	for i in 400:
		var hoy := animal.producir(raza, azar)
		assert_between(hoy, 2, 3)
		total += hoy
	assert_almost_eq(total / 400.0, 2.5, 0.1, "en promedio da 2,5")


func test_descuidado_enferma_pero_no_muere() -> void:
	_descuidar(40)
	assert_true(animal.enfermo)
	assert_eq(animal.salud, 0.0, "la salud toca el piso")
	assert_false(animal.puede_producir(raza), "enfermo no produce")
	assert_string_contains(animal.descripcion(raza), "decaída")


func test_se_recupera_con_dias_de_cuidado() -> void:
	_descuidar(6)
	assert_true(animal.enfermo)
	# El primer día de comida todavía está desnutrido; después cuentan los días de cuidado.
	var dias := 0
	while animal.enfermo and dias < 30:
		_cuidar(1)
		dias += 1
	assert_false(animal.enfermo, "se curó")
	assert_gte(dias, raza.dias_para_recuperarse, "no se cura de un día para otro")
	assert_gte(animal.salud, raza.umbral_enfermedad)


func test_un_dia_sin_cuidado_reinicia_la_cuenta() -> void:
	_descuidar(6)
	_cuidar(2)
	assert_eq(animal.dias_de_cuidado, 2)
	animal.pasar_dia(raza, 0.0, 1.0, 0.0)
	assert_eq(animal.dias_de_cuidado, 0, "un día sin comida y vuelve a empezar")
	assert_true(animal.enfermo)


func test_hambre_y_sed_bajan_el_bienestar() -> void:
	animal.pasar_dia(raza, 0.0, 1.0, 0.0)
	assert_lt(animal.bienestar, 1.0)
	var antes := animal.bienestar
	animal.pasar_dia(raza, 1.0, 0.0, 1.0)
	assert_lt(animal.bienestar, antes)


func test_descripcion_en_palabras() -> void:
	assert_string_contains(animal.descripcion(raza), "Pinta")
	assert_string_contains(animal.descripcion(raza), "sana")
	animal.pasar_dia(raza, 0.0, 0.0, 0.0)
	assert_string_contains(animal.descripcion(raza), "hambre")
	assert_string_contains(animal.descripcion(raza), "sed")


func test_guardar_y_cargar_por_json() -> void:
	_descuidar(4)
	animal.edad_dias = 321
	animal.produjo = 1
	var otro := AnimalSim.desde(JSON.parse_string(JSON.stringify(animal.guardar())))
	assert_eq(otro.id, "gallina_1")
	assert_eq(otro.nombre, "Pinta")
	assert_eq(otro.especie, &"gallina")
	assert_eq(otro.raza, &"prueba")
	assert_eq(otro.edad_dias, 321)
	assert_typeof(otro.edad_dias, TYPE_INT)
	assert_almost_eq(otro.salud, animal.salud, 0.0001)
	assert_almost_eq(otro.bienestar, animal.bienestar, 0.0001)
	assert_almost_eq(otro.nutricion, animal.nutricion, 0.0001)
	assert_eq(otro.enfermo, animal.enfermo)
	assert_eq(otro.comio_hoy, animal.comio_hoy)
	assert_eq(otro.bebio_hoy, animal.bebio_hoy)
	assert_eq(otro.dias_de_cuidado, animal.dias_de_cuidado)
	assert_eq(otro.produjo, 1)


func test_la_raza_de_verdad_tiene_lo_necesario() -> void:
	var criolla: RazaData = load("res://data/breeds/gallina_criolla.tres")
	assert_eq(criolla.especie, &"gallina")
	assert_eq(criolla.producto, &"huevo")
	assert_gt(criolla.nombres.size(), 0, "nombres para las gallinas")
	assert_gt(criolla.proteina_requerida, 0.0, "la postura depende de la proteína")
	assert_between(criolla.potencial, 0.01, 1.0, "una gallina pone a lo sumo un huevo al día")
	assert_string_contains(criolla.notas, "para validar con Diana")
