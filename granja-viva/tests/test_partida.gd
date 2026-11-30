extends GutTest
## Pruebas de dinero, recetas y la carga automática de objetos.

const RECETA_CERCA := preload("res://data/recetas/cerca.tres")
const RECETA_PORTON := preload("res://data/recetas/porton.tres")

var partida: Node


func before_each() -> void:
	partida = load("res://autoload/partida.gd").new()
	# Sin el árbol de escenas no hay TimeManager: se prueba lo que no lo necesita.
	partida._items.clear()
	for archivo in partida._archivos_tres(partida.CARPETA_ITEMS):
		var item: ItemData = load(partida.CARPETA_ITEMS + archivo)
		partida._items[item.id] = item
	for archivo in partida._archivos_tres(partida.CARPETA_RECETAS):
		partida.recetas.append(load(partida.CARPETA_RECETAS + archivo))


func after_each() -> void:
	partida.free()


func test_carga_todos_los_objetos_de_la_carpeta() -> void:
	for id in [&"azadon", &"hacha", &"pico", &"lena", &"cerca", &"porton", &"camino_piedra"]:
		assert_not_null(partida.item(id), "falta %s" % id)


func test_todo_lo_de_la_barra_existe() -> void:
	for id in partida.barra:
		assert_not_null(partida.item(id), "la barra tiene %s pero no existe en data/items" % id)


func test_las_recetas_usan_objetos_que_existen() -> void:
	assert_gt(partida.recetas.size(), 0)
	for receta: RecetaData in partida.recetas:
		assert_not_null(partida.item(receta.resultado), "resultado %s" % receta.resultado)
		for id in receta.ingredientes:
			assert_not_null(partida.item(id), "ingrediente %s" % id)


func test_fabricar_gasta_ingredientes_y_da_el_resultado() -> void:
	partida.inventario.agregar(&"lena", 3)
	assert_true(partida.fabricar(RECETA_CERCA))
	assert_eq(partida.inventario.cantidad(&"lena"), 2)
	assert_eq(partida.inventario.cantidad(&"cerca"), 2)


func test_sin_ingredientes_no_fabrica() -> void:
	partida.inventario.agregar(&"lena", 3)
	assert_false(partida.fabricar(RECETA_PORTON))
	assert_eq(partida.inventario.cantidad(&"lena"), 3, "no gasta nada")


func test_dinero() -> void:
	assert_eq(partida.dinero, 500)
	assert_false(partida.gastar_dinero(600))
	assert_true(partida.gastar_dinero(200))
	partida.ganar_dinero(50)
	assert_eq(partida.dinero, 350)


func test_formato_del_dinero() -> void:
	assert_eq(partida.formatear_dinero(500), "500 Dz")
	assert_eq(partida.formatear_dinero(2500), "2.500 Dz")
	assert_eq(partida.formatear_dinero(1234567), "1.234.567 Dz")


func test_comprar_cobra_y_entrega() -> void:
	assert_true(partida.comprar(&"semilla_maiz", 5, 30))
	assert_eq(partida.dinero, partida.DINERO_INICIAL - 150)
	assert_eq(partida.inventario.cantidad(&"semilla_maiz"), 5)


func test_si_no_alcanza_no_compra_nada() -> void:
	assert_false(partida.comprar(&"semilla_maiz", 100, 30))
	assert_eq(partida.dinero, partida.DINERO_INICIAL)
	assert_eq(partida.inventario.cantidad(&"semilla_maiz"), 0)


func test_vender_entrega_y_cobra() -> void:
	partida.inventario.agregar(&"maiz", 4)
	assert_true(partida.vender(&"maiz", 3, 50))
	assert_eq(partida.dinero, partida.DINERO_INICIAL + 150)
	assert_eq(partida.inventario.cantidad(&"maiz"), 1)


func test_no_vende_lo_que_no_tiene() -> void:
	partida.inventario.agregar(&"maiz", 2)
	assert_false(partida.vender(&"maiz", 3, 50))
	assert_false(partida.vender(&"maiz", 0, 50))
	assert_eq(partida.dinero, partida.DINERO_INICIAL)
	assert_eq(partida.inventario.cantidad(&"maiz"), 2)
