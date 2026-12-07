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
	assert_eq(receta.requiere_bandera, ComposterasSim.BANDERA_RECETA, "la enseña la abuela")
	assert_false(receta.disponible({}), "no está desde el día 1")
	var item: ItemData = load("res://data/items/compostera.tres")
	assert_eq(item.ancho, 2)
	assert_eq(item.colocacion, ItemData.Colocacion.ESCENA)


func test_echa_vapor_en_la_manana_con_el_lote_haciendose() -> void:
	assert_false(Compostera.hay_vapor(composta, 7 * 60), "vacía no echa vapor")
	_llenar(FIBRA, 3)
	assert_false(Compostera.hay_vapor(composta, 7 * 60), "sin tapar todavía no")
	composta.nuevo_dia(1)
	assert_true(composta.tapada)
	assert_true(Compostera.hay_vapor(composta, 7 * 60))
	assert_false(Compostera.hay_vapor(composta, 14 * 60), "en la tarde no")


func test_la_pila_brilla_y_gotea() -> void:
	assert_eq(Pila.cuadro_brillo(0.0), 0)
	assert_eq(Pila.cuadro_brillo(0.9), 1)
	assert_eq(Pila.cuadro_brillo(1.7), 0)
	assert_eq(Pila.cuadro_gota(0.5), -1, "casi toda la vuelta no se ve")
	assert_eq(Pila.cuadro_gota(1.65), 0)
	assert_eq(Pila.cuadro_gota(1.77), 1)
	assert_eq(Pila.cuadro_gota(1.9), 2)
	assert_eq(Pila.cuadro_gota(2.1), -1)
	var pila: Pila = load("res://scenes/world/objetos/pila.tscn").instantiate()
	add_child_autofree(pila)
	assert_eq((pila.get_node("Gota") as Sprite2D).hframes, 3)


func test_la_compostera_se_aprende_con_tierra_cansada_o_tres_bonigas() -> void:
	assert_false(ComposterasSim.receta_aprendida({}, 0))
	assert_false(ComposterasSim.receta_aprendida({}, 2))
	assert_true(ComposterasSim.receta_aprendida({}, 3), "3 boñigas recogidas")
	assert_true(ComposterasSim.receta_aprendida({"tierra_cansada": true}, 0))
	assert_true(ComposterasSim.receta_aprendida({"compostera_hecha": true}, 0), "partida vieja que ya la construyó")


func test_el_corral_cuenta_las_bonigas_recogidas_y_las_guarda() -> void:
	var corral := CorralSim.new(preload("res://data/instalaciones/corral.tres"))
	corral.bonigas = 2
	assert_true(corral.recoger_boniga())
	assert_true(corral.recoger_boniga())
	assert_false(corral.recoger_boniga())
	assert_eq(corral.bonigas_recogidas, 2)
	var otro := CorralSim.new(preload("res://data/instalaciones/corral.tres"))
	otro.cargar(JSON.parse_string(JSON.stringify(corral.guardar())))
	assert_eq(otro.bonigas_recogidas, 2)
	otro.cargar({})
	assert_eq(otro.bonigas_recogidas, 0, "partida vieja: ninguna")


func test_partida_pone_la_bandera_de_la_receta() -> void:
	var banderas := Gente.relaciones.banderas
	var antes := banderas.duplicate()
	var recogidas := Partida.animales.corral.bonigas_recogidas
	for b in [ComposterasSim.BANDERA_RECETA, "tierra_cansada", "compostera_hecha"]:
		banderas.erase(b)
	Partida.animales.corral.bonigas_recogidas = 2
	assert_false(Partida.anotar_receta_compostera(false))
	Partida.animales.corral.bonigas_recogidas = 3
	assert_true(Partida.anotar_receta_compostera(false))
	assert_true(banderas.has(ComposterasSim.BANDERA_RECETA))
	assert_false(Partida.anotar_receta_compostera(false), "solo una vez")
	Partida.animales.corral.bonigas_recogidas = recogidas
	banderas.clear()
	banderas.merge(antes)
