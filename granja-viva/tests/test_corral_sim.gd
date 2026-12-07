extends GutTest
## Pruebas del corral de Lucero: pesebre con pasto, bebedero, leche según el
## cuidado, ordeño una vez al día, leche perdida y mastitis por no ordeñar,
## enfermar y curarse sin morir, preñez y guardado.

const PASTO := preload("res://data/items/pasto_corte.tres")
const MAIZ := preload("res://data/items/maiz.tres")
const CONCENTRADO := preload("res://data/items/concentrado.tres")
const ORE := preload("res://data/breeds/blanco_orejinegro.tres")
const INSTALACION := preload("res://data/instalaciones/corral.tres")

var corral: CorralSim
var lucero: AnimalSim


func before_each() -> void:
	corral = _nuevo_corral(ORE, 1)
	lucero = _poner_lucero(corral)


func _nuevo_corral(raza: RazaData, semilla: int) -> CorralSim:
	var c := CorralSim.new(INSTALACION, func(id: StringName) -> RazaData: return raza if id == raza.id else null)
	c.azar.seed = semilla
	return c


func _poner_lucero(c: CorralSim, dias_prenez := -1) -> AnimalSim:
	var vaca := AnimalSim.new()
	vaca.id = "vaca_1"
	vaca.nombre = "Lucero"
	vaca.especie = &"vaca"
	vaca.raza = ORE.id
	vaca.edad_dias = ORE.edad_produccion_dias
	vaca.dias_prenez = dias_prenez
	c.agregar(vaca)
	return vaca


## Una noche con el pesebre y el bebedero llenos de [param alimento].
## Si [param ordenar] es true, ordeña la leche de esa noche (como haría Diana al
## día siguiente) y devuelve los litros; si no, devuelve 0 y la deja ahí.
func _noche(c: CorralSim, alimento: ItemData = PASTO, ordenar := true) -> int:
	if alimento:
		c.echar_alimento(alimento, 99)
	c.llenar_bebedero()
	c.nuevo_dia()
	return c.ordenar() if ordenar else 0


func _noches(c: CorralSim, dias: int, alimento: ItemData = PASTO, ordenar := true) -> int:
	var total := 0
	for i in dias:
		total += _noche(c, alimento, ordenar)
	return total


func test_cabe_una_vaca_y_el_pesebre_acepta_pasto() -> void:
	assert_eq(corral.vaca(), lucero)
	assert_eq(corral.espacio_libre(), 0)
	assert_false(corral.agregar(AnimalSim.new()), "por ahora cabe una sola")
	assert_true(PASTO.es_alimento(), "el pasto de corte ya tiene nutrientes")
	assert_eq(corral.echar_alimento(PASTO, 99), floori(INSTALACION.capacidad_comedero))
	assert_eq(corral.llenar_bebedero(), 10, "una carga por unidad de agua")


func test_el_pasto_de_corte_cubre_la_racion_de_la_vaca() -> void:
	assert_almost_eq(ORE.factor_racion(PASTO.energia, PASTO.proteina, PASTO.fibra), 1.0, 0.001)
	assert_lt(ORE.factor_racion(MAIZ.energia, MAIZ.proteina, MAIZ.fibra), 0.5, "el maíz solo no tiene fibra")
	assert_lt(ORE.factor_racion(CONCENTRADO.energia, CONCENTRADO.proteina, CONCENTRADO.fibra), 0.5)


func test_come_lo_que_dice_su_raza() -> void:
	corral.echar_alimento(PASTO, 9)
	corral.llenar_bebedero()
	corral.nuevo_dia()
	assert_almost_eq(corral.alimento, 9.0 - ORE.consumo_diario, 0.0001)
	assert_almost_eq(corral.agua, INSTALACION.capacidad_bebedero - ORE.agua_diaria, 0.0001)
	assert_true(lucero.comio_hoy and lucero.bebio_hoy)


func test_la_leche_queda_para_ordenar_al_dia_siguiente_una_vez() -> void:
	assert_false(corral.hay_leche(), "recién llegada no hay leche")
	_noche(corral, PASTO, false)
	assert_eq(corral.leche, roundi(ORE.potencial), "bien cuidada da su potencial")
	assert_eq(corral.calidad, &"excelente")
	assert_eq(corral.objeto_leche(), &"leche_excelente")
	assert_eq(corral.ordenar(), roundi(ORE.potencial))
	assert_false(corral.hay_leche())
	assert_true(corral.ordenada_hoy)
	assert_eq(corral.ordenar(), 0, "se ordeña una vez al día")
	corral.nuevo_dia()
	assert_false(corral.ordenada_hoy, "al otro día se puede volver a ordeñar")


func test_los_objetos_de_leche_existen_y_se_venden() -> void:
	var precios := []
	for calidad in ["corriente", "buena", "excelente"]:
		var item: ItemData = load("res://data/items/leche_%s.tres" % calidad)
		assert_not_null(item, calidad)
		assert_eq(item.id, StringName("leche_" + calidad))
		assert_eq(item.tipo, ItemData.Tipo.PRODUCTO)
		assert_eq(item.precio_compra, 0, "la tienda no vende leche")
		precios.append(item.precio_venta)
	assert_gt(precios[0], 0)
	assert_gt(precios[1], precios[0], "cuidar bien paga más")
	assert_gt(precios[2], precios[1])


func test_la_calidad_sube_con_buen_cuidado() -> void:
	lucero.nutricion = 0.3
	lucero.salud = 0.7
	lucero.bienestar = 0.6
	_noche(corral)
	assert_eq(corral.calidad, &"corriente", "llega flaca y maltratada")
	var calidades := [corral.calidad]
	for i in 12:
		_noche(corral)
		calidades.append(corral.calidad)
	assert_true(&"buena" in calidades, "pasa por buena")
	assert_eq(corral.calidad, &"excelente", "bien cuidada termina en excelente")


func test_con_mala_racion_da_menos_leche_y_peor() -> void:
	var con_pasto := _nuevo_corral(ORE, 5)
	var con_maiz := _nuevo_corral(ORE, 5)
	_poner_lucero(con_pasto)
	_poner_lucero(con_maiz)
	var litros_pasto := _noches(con_pasto, 20, PASTO)
	var litros_maiz := _noches(con_maiz, 20, MAIZ)
	assert_gt(litros_pasto, litros_maiz, "%d con pasto, %d con maíz" % [litros_pasto, litros_maiz])
	assert_eq(con_pasto.calidad, &"excelente")
	assert_ne(con_maiz.calidad, &"excelente")


func test_sin_ordenar_se_pierde_la_leche_y_baja_la_salud() -> void:
	var ordenada := _nuevo_corral(ORE, 2)
	var vaca_ordenada := _poner_lucero(ordenada)
	_noche(corral, PASTO, false)
	_noche(ordenada, PASTO, false)
	var de_ayer := corral.leche
	assert_gt(de_ayer, 0)
	ordenada.ordenar()
	# Segunda noche: una se ordeñó y la otra no.
	_noche(corral, PASTO, false)
	_noche(ordenada, PASTO, false)
	assert_eq(corral.leche_perdida, de_ayer, "la leche de ayer se perdió")
	assert_eq(ordenada.leche_perdida, 0)
	assert_eq(corral.noches_sin_ordenar, 1)
	assert_eq(ordenada.noches_sin_ordenar, 0)
	assert_lt(lucero.salud, vaca_ordenada.salud, "no ordeñarla le baja la salud")
	assert_lte(corral.leche, corral.leche_perdida, "no se amontona")


func test_ordenar_reinicia_las_noches_sin_ordenar() -> void:
	corral.noches_sin_ordenar = 2
	corral.leche = 4
	assert_eq(corral.ordenar(), 4)
	assert_eq(corral.noches_sin_ordenar, 0)
	corral.nuevo_dia()
	assert_eq(corral.leche_perdida, 0, "lo ordeñado no se pierde")


func test_sin_ordenar_varias_noches_le_da_mastitis_pero_no_muere() -> void:
	var dias := 0
	while not lucero.enfermo and dias < 10:
		_noche(corral, PASTO, false)
		dias += 1
	assert_true(lucero.enfermo, "con 20 %% por noche seguida, a la quinta es seguro (%d noches)" % dias)
	assert_eq(lucero.enfermedad, &"mastitis")
	assert_lte(dias, 6)
	assert_eq(corral.leche, 0, "con mastitis no da leche")
	assert_string_contains(lucero.descripcion(ORE), "ubre")
	assert_eq(corral.vaca(), lucero, "nunca se muere")


func test_con_cuidado_se_cura_de_la_mastitis_y_vuelve_a_dar_leche() -> void:
	lucero.enfermar(&"mastitis")
	var dias := 0
	while lucero.enfermo and dias < 20:
		_noche(corral)
		dias += 1
	assert_false(lucero.enfermo, "se curó en %d días" % dias)
	assert_gte(dias, ORE.dias_para_recuperarse, "no de un día para otro")
	assert_gt(_noches(corral, 3), 0, "y vuelve a dar leche")


func test_sin_comida_ni_agua_enferma_y_se_recupera_sin_morir() -> void:
	for i in 10:
		corral.nuevo_dia()
		corral.ordenar()
	assert_true(lucero.enfermo)
	assert_eq(lucero.enfermedad, &"", "es por descuido, no mastitis")
	assert_string_contains(lucero.descripcion(ORE), "decaída")
	assert_eq(corral.leche, 0)
	_noches(corral, 20)
	assert_false(lucero.enfermo, "con pasto y agua se curó")
	assert_gt(_noches(corral, 3), 0)
	assert_eq(corral.vaca(), lucero)


func test_la_prenez_avanza_cada_noche_y_no_pasa_del_tope() -> void:
	var otro := _nuevo_corral(ORE, 1)
	var prenada := _poner_lucero(otro, 20)
	_noches(otro, 3)
	assert_eq(prenada.dias_prenez, 23)
	assert_string_contains(prenada.descripcion(ORE), "5 días para el parto")
	_noches(otro, 30)
	assert_eq(prenada.dias_prenez, ORE.dias_gestacion, "se queda en el tope: el parto viene después")
	assert_string_contains(prenada.descripcion(ORE), "parto")
	assert_eq(otro.vaca(), prenada, "sin parto todavía: sigue sola en el corral")


func test_la_misma_semilla_da_la_misma_leche() -> void:
	var a := _nuevo_corral(ORE, 11)
	var b := _nuevo_corral(ORE, 11)
	_poner_lucero(a).nutricion = 0.6
	_poner_lucero(b).nutricion = 0.6
	assert_eq(_noches(a, 15, MAIZ), _noches(b, 15, MAIZ))


func test_guardar_y_cargar_ida_y_vuelta() -> void:
	lucero.dias_prenez = 7
	_noches(corral, 2, PASTO, false)
	corral.echar_alimento(CONCENTRADO, 1)
	var otro := _nuevo_corral(ORE, 1)
	otro.cargar(JSON.parse_string(JSON.stringify(corral.guardar())))
	var vaca := otro.vaca()
	assert_not_null(vaca)
	assert_eq(vaca.nombre, "Lucero")
	assert_eq(vaca.id, lucero.id)
	assert_eq(vaca.dias_prenez, lucero.dias_prenez)
	assert_almost_eq(vaca.salud, lucero.salud, 0.0001)
	assert_eq(otro.leche, corral.leche)
	assert_typeof(otro.leche, TYPE_INT)
	assert_eq(otro.calidad, corral.calidad)
	assert_eq(otro.noches_sin_ordenar, corral.noches_sin_ordenar)
	assert_eq(otro.ordenada_hoy, corral.ordenada_hoy)
	assert_typeof(otro.noches_sin_ordenar, TYPE_INT)
	assert_almost_eq(otro.alimento, corral.alimento, 0.0001)
	assert_almost_eq(otro.fibra, corral.fibra, 0.0001)
	assert_almost_eq(otro.agua, corral.agua, 0.0001)


func test_cargar_vacio_deja_el_corral_sin_vaca() -> void:
	corral.leche = 3
	corral.cargar({})
	assert_null(corral.vaca())
	assert_true(corral.esta_vacio())
	assert_eq(corral.leche, 0)
	corral.nuevo_dia()
	assert_eq(corral.leche, 0, "sin vaca no hay leche")


func test_llenar_el_bebedero_con_6_cargas_lo_deja_en_6() -> void:
	corral.agua = 0.0
	assert_eq(corral.llenar_bebedero(6), 6)
	assert_almost_eq(corral.agua, 6.0, 0.001)
	assert_eq(corral.agua_que_falta(), 4)


func test_deja_una_boniga_por_noche_que_comio_y_no_mas_de_3() -> void:
	assert_eq(INSTALACION.max_bonigas, 3)
	corral.echar_alimento(PASTO, 1)
	corral.llenar_bebedero()
	corral.nuevo_dia()
	assert_eq(corral.bonigas, 1)
	corral.alimento = 0.0
	corral.nuevo_dia()
	assert_eq(corral.bonigas, 1, "sin comer no deja boñiga")
	for noche in 5:
		corral.echar_alimento(PASTO, 1)
		corral.nuevo_dia()
	assert_eq(corral.bonigas, 3, "como mucho 3 en el corral")


func test_recoger_boniga_y_guardarla() -> void:
	corral.bonigas = 2
	assert_true(corral.recoger_boniga())
	assert_eq(corral.bonigas, 1)
	var otro := _nuevo_corral(ORE, 1)
	otro.cargar(JSON.parse_string(JSON.stringify(corral.guardar())))
	assert_eq(otro.bonigas, 1)
	otro.cargar({})
	assert_eq(otro.bonigas, 0, "partida vieja: sin boñigas")
	assert_false(otro.recoger_boniga())
