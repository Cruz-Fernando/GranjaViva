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
	assert_eq(animales.raza_de_especie(&"vaca"), animales.raza(&"blanco_orejinegro"))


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
	assert_null(animales.recibir(&"gallina", {"raza": "no_existe"}))
	assert_null(animales.recibir(&"gallina", {"raza": "blanco_orejinegro"}), "una vaca no va al gallinero")
	assert_false(animales.cabe(&"cerdo"), "los cerdos no tienen dónde vivir")
	assert_null(animales.recibir(&"cerdo"))


func test_avisa_cuando_cambia_algo() -> void:
	watch_signals(animales)
	animales.recibir(&"gallina")
	assert_signal_emitted(animales, "cambio")
	animales.nuevo_dia()
	assert_signal_emit_count(animales, "cambio", 3, "uno al llegar y uno por instalación en la noche")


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


# --- Lucero: el contrato de EventBus.animal_llega para la vaca ---

func test_lucero_llega_al_corral_con_los_datos_del_contrato() -> void:
	assert_true(animales.cabe(&"vaca"))
	var lucero := animales.recibir(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 10})
	assert_not_null(lucero)
	assert_eq(animales.corral.vaca(), lucero)
	assert_eq(lucero.nombre, "Lucero")
	assert_eq(lucero.especie, &"vaca")
	assert_eq(lucero.raza, &"blanco_orejinegro")
	assert_eq(lucero.dias_prenez, 10)
	assert_true(lucero.esta_prenada())
	assert_eq(lucero.edad_dias, animales.raza(&"blanco_orejinegro").edad_produccion_dias, "llega adulta, lista para dar leche")
	assert_true(animales.gallinero.esta_vacio(), "no se mete al gallinero")


func test_lucero_sin_datos_usa_los_de_la_raza() -> void:
	var vaca := animales.recibir(&"vaca")
	assert_not_null(vaca)
	assert_eq(vaca.raza, &"blanco_orejinegro")
	assert_eq(vaca.nombre, "Lucero", "el primer nombre de la raza")
	assert_false(vaca.esta_prenada(), "sin dias_prenez no está preñada")


func test_la_prenez_que_llega_no_pasa_del_tope() -> void:
	var tope := animales.raza(&"blanco_orejinegro").dias_gestacion
	var vaca := animales.recibir(&"vaca", {"nombre": "Lucero", "dias_prenez": 500.0})
	assert_eq(vaca.dias_prenez, tope, "un número de JSON también sirve")


func test_en_el_corral_cabe_una_sola_vaca() -> void:
	assert_not_null(animales.recibir(&"vaca", {"nombre": "Lucero"}))
	assert_false(animales.cabe(&"vaca"))
	assert_null(animales.recibir(&"vaca", {"nombre": "Paloma"}))
	assert_true(animales.cabe(&"gallina"), "el gallinero no se llena por eso")


func test_partida_mete_a_lucero_al_oir_animal_llega() -> void:
	var antes := Partida.animales.guardar()
	Partida.animales.cargar({})
	EventBus.animal_llega.emit(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 3})
	var lucero := Partida.animales.corral.vaca()
	assert_not_null(lucero)
	assert_eq(lucero.nombre, "Lucero")
	assert_eq(lucero.dias_prenez, 3)
	Partida.animales.cargar(antes)


func test_la_noche_pasa_tambien_en_el_corral() -> void:
	var lucero := animales.recibir(&"vaca", {"nombre": "Lucero", "dias_prenez": 0})
	animales.nuevo_dia()
	assert_eq(lucero.dias_prenez, 1)
	assert_false(lucero.comio_hoy, "nadie llenó el pesebre")


func test_instalacion_por_id() -> void:
	assert_eq(animales.instalacion(&"gallinero"), animales.gallinero)
	assert_eq(animales.instalacion(&"corral"), animales.corral)
	assert_null(animales.instalacion(&"porqueriza"))


func test_guardar_y_cargar_con_lucero() -> void:
	animales.recibir(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 12})
	animales.corral.leche = 4
	animales.corral.calidad = &"buena"
	var otro := AnimalesSim.new()
	otro.cargar(JSON.parse_string(JSON.stringify(animales.guardar())))
	var lucero := otro.corral.vaca()
	assert_not_null(lucero)
	assert_eq(lucero.nombre, "Lucero")
	assert_eq(lucero.dias_prenez, 12)
	assert_eq(otro.corral.leche, 4)
	assert_eq(otro.corral.calidad, &"buena")
