extends GutTest
## Pruebas del plátano (docs/diseno/cultivos/platano.md): perenne de 32x48 que da
## un racimo a los 14 días y después cada 7, necesita su espacio y se tumba con hacha.

const PLATANO := preload("res://data/crops/platano.tres")
const FRIJOL := preload("res://data/crops/frijol.tres")
const COLINO := preload("res://data/items/colino_platano.tres")
const RACIMO := preload("res://data/items/platano.tres")
const CELDA := Vector2i(10, 10)

var tierra: CultivosSim


func before_each() -> void:
	tierra = CultivosSim.new()


func _regar_dias(celda: Vector2i, dias: int) -> void:
	for i in dias:
		tierra.regar(celda)
		tierra.nuevo_dia()


func test_las_fichas_cuadran_con_el_diseno() -> void:
	assert_eq(PLATANO.dias_a_cosecha, 14)
	assert_eq(PLATANO.rebrota_cada, 7)
	assert_eq(PLATANO.cantidad_cosecha, 4)
	assert_eq(PLATANO.tamano_cuadro, Vector2i(32, 48))
	assert_eq(PLATANO.etapas.get_size(), Vector2(160, 48), "5 cuadros de 32x48 en una fila")
	assert_eq(COLINO.cultivo, PLATANO)
	assert_eq(COLINO.tipo, ItemData.Tipo.SEMILLA)
	assert_eq(COLINO.precio_compra, 60)
	assert_eq(COLINO.precio_venta, 20)
	assert_eq(RACIMO.precio_venta, 25)
	assert_eq(PLATANO.al_tumbar, &"colino_platano")


func test_los_demas_cultivos_siguen_en_16x32() -> void:
	assert_eq(FRIJOL.tamano_cuadro, Vector2i(16, 32))
	assert_eq(FRIJOL.separacion, 0)
	assert_eq(FRIJOL.golpes_hacha, 0, "el hacha no tumba el fríjol")


func test_da_el_primer_racimo_a_los_14_dias_y_rebrota_cada_7() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, PLATANO)
	_regar_dias(CELDA, 13)
	assert_false(tierra.esta_lista(CELDA))
	_regar_dias(CELDA, 1)
	assert_true(tierra.esta_lista(CELDA))
	assert_eq(tierra.cosechar(CELDA), PLATANO)
	assert_eq(tierra.parcela(CELDA).cultivo, PLATANO, "la mata se queda")
	assert_eq(PLATANO.etapa_para(tierra.parcela(CELDA).dias), 2, "vuelve a mata grande sin fruto")
	_regar_dias(CELDA, 6)
	assert_false(tierra.esta_lista(CELDA))
	_regar_dias(CELDA, 1)
	assert_true(tierra.esta_lista(CELDA), "otro racimo a los 7 días")


func test_etapas_de_la_ficha() -> void:
	for caso in [[0, 0], [3, 0], [4, 1], [6, 1], [7, 2], [10, 2], [11, 3], [13, 3], [14, 4]]:
		assert_eq(PLATANO.etapa_para(caso[0]), caso[1], "día %d" % caso[0])


func test_no_se_siembra_al_lado_de_otro_platano() -> void:
	for x in range(8, 14):
		for y in range(8, 14):
			tierra.arar(Vector2i(x, y))
	assert_true(tierra.sembrar(CELDA, PLATANO))
	for vecina in [Vector2i(9, 9), Vector2i(10, 9), Vector2i(11, 11), Vector2i(9, 10)]:
		assert_true(tierra.falta_espacio(vecina, PLATANO))
		assert_false(tierra.sembrar(vecina, PLATANO), "muy cerca: %s" % vecina)
	assert_true(tierra.sembrar(Vector2i(12, 10), PLATANO), "a dos casillas sí")
	assert_true(tierra.sembrar(Vector2i(11, 10), FRIJOL), "otro cultivo sí puede ir al lado")


func test_tumbarlo_deja_la_casilla_arada_y_vacia() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, PLATANO)
	assert_eq(tierra.tumbar(CELDA), PLATANO)
	assert_true(tierra.esta_arada(CELDA))
	assert_null(tierra.parcela(CELDA).cultivo)
	assert_null(tierra.tumbar(CELDA), "ya no hay nada que tumbar")
