extends GutTest
## Pruebas del agua de la regadera (docs/diseno/objetos/regadera.md).

const LATA := preload("res://data/items/regadera.tres")
const ZINC := preload("res://data/items/regadera_zinc.tres")

var agua: RegaderasSim


func before_each() -> void:
	agua = RegaderasSim.new()


func _por_json(datos: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(datos))


func test_las_fichas_tienen_su_capacidad() -> void:
	assert_eq(LATA.capacidad_agua, 12)
	assert_eq(ZINC.capacidad_agua, 24)
	assert_eq(ZINC.herramienta, ItemData.Herramienta.REGADERA)
	assert_eq(ZINC.precio_compra, 500)
	assert_eq(ZINC.precio_venta, 0, "no se vende")


func test_una_regadera_nueva_llega_llena() -> void:
	assert_eq(agua.cargas(LATA), 12)
	assert_eq(agua.cargas(ZINC), 24)
	assert_true(agua.esta_llena(LATA))


func test_regar_gasta_una_carga_y_vacia_no_alcanza() -> void:
	for i in 12:
		assert_true(agua.gastar(LATA))
	assert_eq(agua.cargas(LATA), 0)
	assert_true(agua.esta_vacia(LATA))
	assert_false(agua.gastar(LATA), "vacía no riega")
	assert_eq(agua.cargas(LATA), 0)
	assert_eq(agua.cargas(ZINC), 24, "cada regadera lleva su agua")


func test_llenar_la_deja_en_el_tope() -> void:
	agua.gastar(LATA, 7)
	assert_eq(agua.llenar(LATA), 7)
	assert_eq(agua.cargas(LATA), 12)
	assert_eq(agua.llenar(LATA), 0, "ya estaba llena")


func test_avisa_cuando_cambia() -> void:
	watch_signals(agua)
	agua.gastar(LATA, 2)
	assert_signal_emitted_with_parameters(agua, "cambio", [&"regadera", 10, 12])


func test_sin_capacidad_nunca_se_acaba() -> void:
	var vieja := ItemData.new()
	vieja.id = &"vieja"
	assert_true(agua.alcanza(vieja, 1000))
	assert_true(agua.gastar(vieja, 5))
	assert_eq(agua.disponibles(vieja), -1)
	assert_eq(agua.llenar(vieja), 0)


func test_llenar_bebedero_del_corral_con_6_cargas() -> void:
	var corral := CorralSim.new(preload("res://data/instalaciones/corral.tres"))
	agua.gastar(LATA, 6)
	var usadas := corral.llenar_bebedero(agua.disponibles(LATA))
	agua.gastar(LATA, usadas)
	assert_almost_eq(corral.agua, 6.0, 0.001)
	assert_eq(agua.cargas(LATA), 0)


func test_se_guarda_y_se_carga() -> void:
	agua.gastar(LATA, 5)
	var otra := RegaderasSim.new()
	otra.cargar(_por_json(agua.guardar()))
	assert_eq(otra.cargas(LATA), 7)
	assert_eq(otra.cargas(ZINC), 24)


func test_partida_vieja_sin_agua_carga_llena() -> void:
	agua.gastar(LATA, 5)
	agua.cargar({})
	assert_eq(agua.cargas(LATA), 12)
