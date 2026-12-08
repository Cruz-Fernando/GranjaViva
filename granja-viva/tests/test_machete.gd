extends GutTest
## El machete: herramienta que vende Aurelio, tumba el plátano de un golpe, limpia
## la maleza de a tres casillas y espanta a la culebra.

const MACHETE := preload("res://data/items/machete.tres")
const HACHA := preload("res://data/items/hacha.tres")
const PLATANO := preload("res://data/crops/platano.tres")
const MAIZ := preload("res://data/crops/maiz.tres")
const CULEBRA := preload("res://data/enemigos/culebra.tres")


func test_es_una_herramienta_que_vende_aurelio() -> void:
	assert_eq(MACHETE.tipo, ItemData.Tipo.HERRAMIENTA)
	assert_eq(MACHETE.herramienta, ItemData.Herramienta.MACHETE)
	assert_gt(MACHETE.precio_compra, 0, "la tienda lo vende")
	assert_eq(MACHETE.precio_venta, 0, "las herramientas no se venden")
	assert_true(MACHETE.disponible({}), "desde el día 1")
	assert_not_null(MACHETE.icono)


func test_gasta_menos_energia_que_el_hacha() -> void:
	assert_gt(MACHETE.energia_por_uso, 0)
	assert_lt(MACHETE.energia_por_uso, HACHA.energia_por_uso)


func test_tumba_el_platano_mas_rapido_que_el_hacha() -> void:
	var con_machete := PLATANO.golpes_para_tumbar(ItemData.Herramienta.MACHETE)
	assert_gt(con_machete, 0)
	assert_lt(con_machete, PLATANO.golpes_para_tumbar(ItemData.Herramienta.HACHA))
	assert_eq(MAIZ.golpes_para_tumbar(ItemData.Herramienta.MACHETE), 0, "el maíz no se tumba")
	assert_eq(PLATANO.golpes_para_tumbar(ItemData.Herramienta.AZADON), 0)


func test_espanta_a_la_culebra() -> void:
	assert_true(CULEBRA.se_ahuyenta_con(ItemData.Herramienta.MACHETE))
	assert_true(CULEBRA.se_ahuyenta_con(ItemData.Herramienta.HACHA), "el hacha también")
	var culebra := EnemigoSim.new(CULEBRA)
	assert_true(culebra.recibir_golpe(ItemData.Herramienta.MACHETE))


func test_un_machetazo_alcanza_tres_casillas_de_traves() -> void:
	var c := Vector2i(10, 10)
	assert_eq(MapaFinca.celdas_machete(c, Vector2i.UP), [c, Vector2i(9, 10), Vector2i(11, 10)] as Array[Vector2i])
	assert_eq(MapaFinca.celdas_machete(c, Vector2i.LEFT), [c, Vector2i(10, 9), Vector2i(10, 11)] as Array[Vector2i])
