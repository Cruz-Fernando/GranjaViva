extends GutTest
## Pruebas de la compostera (docs/diseno/instalaciones/compostera.md): lote
## cerrado, 14 noches sin voltear y 7 volteando, 2 cargas por compost.

const FIBRA := preload("res://data/items/fibra.tres")
const PASTO := preload("res://data/items/pasto_corte.tres")
const BONIGA := preload("res://data/items/boniga.tres")
const MAIZ := preload("res://data/items/maiz.tres")
const DATOS := preload("res://data/compost/compostera.tres")

var composta: CompostaSim


func before_each() -> void:
	composta = CompostaSim.new(DATOS)


func _llenar(item: ItemData, cuantos: int) -> void:
	for i in cuantos:
		composta.echar(item)


func test_que_recibe_y_cuanto_vale() -> void:
	assert_eq(FIBRA.cargas_compost, 1)
	assert_eq(PASTO.cargas_compost, 1)
	assert_eq(BONIGA.cargas_compost, 2, "la boñiga cuenta 2")
	assert_eq(BONIGA.precio_venta, 0, "la boñiga no se vende")
	assert_false(composta.echar(MAIZ), "las cosechas buenas no se compostan")
	assert_true(composta.echar(BONIGA))
	assert_eq(composta.cargas, 2)


func test_caben_10_cargas() -> void:
	_llenar(FIBRA, 9)
	assert_false(composta.echar(BONIGA), "la boñiga no cabe en 1 carga")
	assert_true(composta.echar(FIBRA))
	assert_false(composta.echar(FIBRA), "llena")
	assert_eq(composta.cargas, 10)


func test_el_lote_se_cierra_al_pasar_la_noche() -> void:
	composta.echar(FIBRA)
	composta.nuevo_dia(1)
	assert_true(composta.tapada)
	assert_false(composta.echar(FIBRA), "tapada no recibe más")


func test_vacia_no_se_tapa() -> void:
	composta.nuevo_dia(1)
	assert_false(composta.tapada)
	assert_eq(composta.estado(), CompostaSim.Estado.VACIA)


func test_sin_voltear_tarda_14_noches() -> void:
	_llenar(FIBRA, 10)
	for noche in 13:
		composta.nuevo_dia(noche + 1)
	assert_false(composta.esta_lista())
	assert_eq(composta.compost_que_da(), 0)
	composta.nuevo_dia(14)
	assert_true(composta.esta_lista())
	assert_eq(composta.estado(), CompostaSim.Estado.LISTA)


func test_volteando_cada_3_dias_tarda_7_noches() -> void:
	_llenar(BONIGA, 5)
	for dia in range(1, 8):
		if (dia - 1) % 3 == 0:
			assert_true(composta.voltear(dia), "día %d" % dia)
		if dia < 7:
			composta.nuevo_dia(dia)
			assert_false(composta.esta_lista(), "noche %d" % dia)
	composta.nuevo_dia(7)
	assert_true(composta.esta_lista())


func test_se_voltea_una_vez_al_dia() -> void:
	composta.echar(FIBRA)
	assert_true(composta.voltear(3))
	assert_false(composta.voltear(3))
	assert_true(composta.voltear(4))
	assert_false(CompostaSim.new(DATOS).voltear(1), "vacía no se voltea")


func test_10_cargas_dan_5_compost_y_queda_vacia() -> void:
	_llenar(FIBRA, 10)
	composta.puntos = DATOS.puntos_para_madurar
	composta.tapada = true
	assert_eq(composta.compost_que_da(), 5)
	assert_eq(composta.sacar(), 5)
	assert_true(composta.esta_vacia())
	assert_false(composta.tapada)
	assert_true(composta.echar(FIBRA), "lista para otro lote")


func test_no_se_saca_antes_de_tiempo() -> void:
	_llenar(FIBRA, 4)
	composta.nuevo_dia(1)
	assert_eq(composta.sacar(), 0)
	assert_eq(composta.cargas, 4)


func test_se_guarda_y_se_carga() -> void:
	_llenar(BONIGA, 3)
	composta.voltear(5)
	composta.nuevo_dia(5)
	var otra := CompostaSim.new(DATOS)
	otra.cargar(JSON.parse_string(JSON.stringify(composta.guardar())))
	assert_eq(otra.cargas, 6)
	assert_true(otra.tapada)
	assert_eq(otra.puntos, 2)
	assert_eq(otra.ultimo_volteo, 5)


func test_las_composteras_de_la_finca() -> void:
	var todas := ComposterasSim.new(DATOS)
	watch_signals(todas)
	var una := todas.construir(Vector2i(4, 5))
	assert_signal_emitted(todas, "construida")
	assert_eq(todas.construir(Vector2i(4, 5)), una, "la misma de esa casilla")
	assert_signal_emit_count(todas, "construida", 1)
	una.echar(FIBRA)
	todas.nuevo_dia(1)
	assert_true(una.tapada)
	var otras := ComposterasSim.new(DATOS)
	otras.cargar(JSON.parse_string(JSON.stringify(todas.guardar())))
	assert_eq(otras.en(Vector2i(4, 5)).cargas, 1)
	otras.quitar(Vector2i(4, 5))
	assert_null(otras.en(Vector2i(4, 5)))
	otras.cargar([])
	assert_true(otras.celdas().is_empty(), "partida vieja: sin composteras")


func test_la_receta() -> void:
	var receta: RecetaData = load("res://data/recetas/compostera.tres")
	assert_eq(receta.resultado, &"compostera")
	assert_eq(receta.ingredientes, {&"lena": 8, &"piedra": 2})
	var item: ItemData = load("res://data/items/compostera.tres")
	assert_eq(item.ancho, 2)
	assert_eq(item.colocacion, ItemData.Colocacion.ESCENA)
