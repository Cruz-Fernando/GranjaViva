extends GutTest
## Pruebas del suelo vivo (docs/diseno/cultivos/suelo_vivo.md): la fertilidad de
## cada casilla, sus bandas, la cosecha según la banda y el compost.

const MAIZ := preload("res://data/crops/maiz.tres")
const FRIJOL := preload("res://data/crops/frijol.tres")
const PASTO := preload("res://data/crops/pasto_corte.tres")
const PLATANO := preload("res://data/crops/platano.tres")
const COMPOST := preload("res://data/items/compost.tres")
const SUELO := preload("res://data/suelo/suelo.tres")
const CELDA := Vector2i(3, 4)

var tierra: CultivosSim


func before_each() -> void:
	tierra = CultivosSim.new()
	tierra.suelo = SUELO
	tierra.arar(CELDA)


func _por_json(datos: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(datos))


## Siembra, riega hasta que esté listo y cosecha. Devuelve la fertilidad después.
func _ciclo(cultivo: CultivoData) -> int:
	tierra.sembrar(CELDA, cultivo)
	_hasta_lista()
	tierra.cosechar(CELDA)
	return tierra.fertilidad(CELDA)


func _hasta_lista() -> void:
	while not tierra.esta_lista(CELDA):
		tierra.regar(CELDA)
		tierra.nuevo_dia()


func test_los_efectos_de_cada_cultivo() -> void:
	assert_eq(MAIZ.efecto_suelo, -15)
	assert_eq(FRIJOL.efecto_suelo, 10)
	assert_eq(PASTO.efecto_suelo, -4)
	assert_eq(preload("res://data/crops/papa.tres").efecto_suelo, -15)
	assert_eq(preload("res://data/crops/fresa.tres").efecto_suelo, -3)
	assert_eq(PLATANO.efecto_suelo, -4)
	assert_eq(COMPOST.abono, 25)
	assert_eq(COMPOST.precio_venta, 6)


func test_arar_por_primera_vez_empieza_en_65() -> void:
	assert_eq(tierra.fertilidad(CELDA), 65)
	assert_eq(tierra.banda(CELDA), SueloData.Banda.NORMAL)


func test_bandas() -> void:
	for caso in [[100, SueloData.Banda.RICA], [75, SueloData.Banda.RICA], [74, SueloData.Banda.NORMAL],
			[45, SueloData.Banda.NORMAL], [44, SueloData.Banda.CANSADA], [20, SueloData.Banda.CANSADA],
			[19, SueloData.Banda.AGOTADA], [0, SueloData.Banda.AGOTADA]]:
		assert_eq(SUELO.banda(caso[0]), caso[1], str(caso[0]))
	assert_eq(SUELO.factor(80), 1.25)
	assert_eq(SUELO.factor(10), 0.5)


func test_maiz_tras_maiz_agota_la_tierra() -> void:
	assert_eq(_ciclo(MAIZ), 50)
	tierra.sembrar(CELDA, MAIZ)
	assert_eq(tierra.fertilidad(CELDA), 40, "repetir maíz castiga 10 al sembrar")
	_hasta_lista()
	assert_eq(tierra.banda(CELDA), SueloData.Banda.CANSADA, "la segunda mazorca sale cansada")
	tierra.cosechar(CELDA)
	assert_eq(tierra.fertilidad(CELDA), 25)
	tierra.sembrar(CELDA, MAIZ)
	assert_eq(tierra.fertilidad(CELDA), 15)
	assert_eq(tierra.banda(CELDA), SueloData.Banda.AGOTADA, "la tercera sale agotada")


func test_maiz_y_frijol_alternados_aguantan() -> void:
	var esperado := [50, 60, 45, 55, 40]
	var cultivos := [MAIZ, FRIJOL, MAIZ, FRIJOL, MAIZ]
	for i in cultivos.size():
		assert_eq(_ciclo(cultivos[i]), esperado[i], "ciclo %d" % i)


func test_frijol_tras_frijol_se_sostiene() -> void:
	assert_eq(_ciclo(FRIJOL), 75)
	assert_eq(_ciclo(FRIJOL), 75, "65 al sembrar y 75 al cosechar")


func test_pasto_cinco_cortes_baja_a_45() -> void:
	tierra.sembrar(CELDA, PASTO)
	for corte in 5:
		_hasta_lista()
		tierra.cosechar(CELDA)
	assert_eq(tierra.fertilidad(CELDA), 45)


func test_los_perennes_no_se_castigan_al_resembrar() -> void:
	tierra.sembrar(CELDA, PLATANO)
	_hasta_lista()
	tierra.cosechar(CELDA)
	tierra.tumbar(CELDA)
	tierra.sembrar(CELDA, PLATANO)
	assert_eq(tierra.fertilidad(CELDA), 61, "solo los −4 del racimo")


func test_la_tierra_vacia_descansa_hasta_65() -> void:
	_ciclo(MAIZ)
	for noche in 20:
		tierra.nuevo_dia()
	assert_eq(tierra.fertilidad(CELDA), 65, "+1 por noche, pero no pasa de 65")
	_ciclo(FRIJOL)
	tierra.nuevo_dia()
	assert_eq(tierra.fertilidad(CELDA), 75, "arriba de 65 no sube descansando")


func test_con_algo_sembrado_no_descansa() -> void:
	_ciclo(MAIZ)
	tierra.sembrar(CELDA, FRIJOL)
	tierra.nuevo_dia()
	assert_eq(tierra.fertilidad(CELDA), 50)


func test_desarar_y_arar_no_reinicia_la_fertilidad() -> void:
	_ciclo(MAIZ)
	_ciclo(FRIJOL)
	_ciclo(MAIZ)
	assert_eq(tierra.fertilidad(CELDA), 45)
	tierra.desarar(CELDA)
	assert_eq(tierra.fertilidad(CELDA), 45, "se recuerda desarada")
	tierra.nuevo_dia()
	assert_eq(tierra.fertilidad(CELDA), 46, "desarada también descansa")
	tierra.arar(CELDA)
	assert_eq(tierra.fertilidad(CELDA), 46)
	tierra.sembrar(CELDA, MAIZ)
	assert_eq(tierra.fertilidad(CELDA), 36, "y recuerda el último cultivo")


func test_el_compost_sube_25_y_no_pasa_de_100() -> void:
	assert_true(tierra.abonar(CELDA, COMPOST.abono))
	assert_eq(tierra.fertilidad(CELDA), 90)
	assert_true(tierra.abonar(CELDA, COMPOST.abono))
	assert_eq(tierra.fertilidad(CELDA), 100)
	assert_false(tierra.abonar(CELDA, COMPOST.abono), "ya está en 100")
	assert_false(tierra.abonar(Vector2i(9, 9), COMPOST.abono), "solo en tierra arada")


func test_la_cosecha_sigue_la_banda() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	tierra.sembrar(CELDA, MAIZ)
	_hasta_lista()
	assert_eq(tierra.cantidad_de_cosecha(CELDA, azar), 2, "normal: × 1")
	tierra.parcela(CELDA).fertilidad = 10
	assert_eq(tierra.cantidad_de_cosecha(CELDA, azar), 1, "agotada: × 0,5")
	tierra.parcela(CELDA).fertilidad = 30
	var total := 0
	for i in 1000:
		total += tierra.cantidad_de_cosecha(CELDA, azar)
	assert_almost_eq(total / 1000.0, 1.5, 0.08, "cansada: 2 × 0,75 = 1 segura y 50 % de otra")
	tierra.parcela(CELDA).fertilidad = 90
	total = 0
	for i in 1000:
		total += tierra.cantidad_de_cosecha(CELDA, azar)
	assert_almost_eq(total / 1000.0, 2.5, 0.08, "rica: 2 × 1,25")


func test_nunca_da_menos_de_1() -> void:
	tierra.sembrar(CELDA, PASTO)
	_hasta_lista()
	tierra.parcela(CELDA).fertilidad = 0
	assert_eq(tierra.cantidad_de_cosecha(CELDA), maxi(1, floori(PASTO.cantidad_cosecha * 0.5)))
	assert_eq(tierra.cantidad_de_cosecha(Vector2i(9, 9)), 0, "sin cultivo no da nada")


func test_avisa_cuando_la_tierra_se_cansa() -> void:
	watch_signals(tierra)
	_ciclo(MAIZ)
	assert_signal_not_emitted(tierra, "tierra_cansada")
	tierra.sembrar(CELDA, MAIZ)
	assert_signal_emitted_with_parameters(tierra, "tierra_cansada", [CELDA])


func test_se_guarda_y_se_carga() -> void:
	_ciclo(MAIZ)
	tierra.arar(Vector2i(5, 5))
	tierra.parcela(Vector2i(5, 5)).fertilidad = 50
	tierra.desarar(Vector2i(5, 5))
	tierra.parcela(CELDA).fertilidad = 33
	var otra := CultivosSim.new()
	var buscar := func(id: StringName) -> CultivoData: return MAIZ if id == &"maiz" else null
	otra.cargar(_por_json(tierra.guardar()), buscar)
	assert_eq(otra.fertilidad(CELDA), 33)
	assert_eq(otra.parcela(CELDA).ultimo_cultivo, &"maiz")
	assert_false(otra.esta_arada(Vector2i(5, 5)), "la desarada sigue desarada")
	otra.arar(Vector2i(5, 5))
	assert_eq(otra.fertilidad(Vector2i(5, 5)), 50, "al volver a ararla tiene la que tenía")


func test_partida_vieja_sin_fertilidad_carga_en_65() -> void:
	var otra := CultivosSim.new()
	otra.cargar([{"x": 1, "y": 2, "mojada": false, "cultivo": "", "dias": 0}], func(_id: StringName) -> CultivoData: return null)
	assert_eq(otra.fertilidad(Vector2i(1, 2)), 65)
	assert_eq(otra.parcela(Vector2i(1, 2)).ultimo_cultivo, &"")


func test_el_campo_pinta_la_tierra_segun_la_banda() -> void:
	assert_eq(Campo.tile_de(SueloData.Banda.NORMAL, false), Campo.ARADA)
	assert_eq(Campo.tile_de(SueloData.Banda.NORMAL, true), Campo.MOJADA)
	assert_eq(Campo.tile_de(SueloData.Banda.RICA, false), Vector2i(4, 6))
	assert_eq(Campo.tile_de(SueloData.Banda.RICA, true), Vector2i(5, 6))
	assert_eq(Campo.tile_de(SueloData.Banda.CANSADA, false), Vector2i(6, 6))
	assert_eq(Campo.tile_de(SueloData.Banda.AGOTADA, true), Vector2i(7, 6))
	var atlas := (preload("res://assets/tiles/temporal/finca_temporal.tres") as TileSet).get_source(0) as TileSetAtlasSource
	for tile in [Campo.RICA, Campo.RICA_MOJADA, Campo.CANSADA, Campo.CANSADA_MOJADA]:
		assert_true(atlas.has_tile(tile), "el tile %s está en el atlas" % tile)
