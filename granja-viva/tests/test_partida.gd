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


func test_todo_lo_inicial_existe() -> void:
	for id in partida.HERRAMIENTAS_INICIALES + partida.REGALO_DE_LA_ABUELA.keys():
		assert_not_null(partida.item(id), "Diana empieza con %s pero no existe en data/items" % id)


func test_lo_inicial_cabe_en_la_barra() -> void:
	assert_true(partida.HERRAMIENTAS_INICIALES.size() + partida.REGALO_DE_LA_ABUELA.size() <= Inventario.ESPACIOS_BARRA)


func test_las_herramientas_no_se_apilan() -> void:
	assert_eq(partida._pila_de(&"azadon"), 1)
	assert_eq(partida._pila_de(&"frijol"), Inventario.PILA_MAXIMA)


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


func test_enviar_un_espacio_lo_pasa_al_cajon() -> void:
	partida.inventario.agregar(&"frijol", 6)
	assert_true(partida.enviar_espacio(0))
	assert_true(partida.inventario.esta_vacio(0))
	assert_eq(partida.cajon.cantidad(&"frijol"), 6)


func test_las_herramientas_y_lo_vacio_no_se_envian() -> void:
	partida.inventario.agregar(&"azadon")
	assert_false(partida.enviar_espacio(0), "una herramienta no se vende")
	assert_false(partida.enviar_espacio(5), "un espacio vacío")
	assert_true(partida.cajon.esta_vacio())


func test_sacar_del_cajon_lo_devuelve_a_la_mochila() -> void:
	partida.inventario.agregar(&"papa", 3)
	partida.enviar_espacio(0)
	assert_true(partida.sacar_del_cajon(&"papa"))
	assert_eq(partida.inventario.cantidad(&"papa"), 3)
	assert_true(partida.cajon.esta_vacio())


func test_vender_el_cajon_suma_duraznos() -> void:
	partida.inventario.agregar(&"frijol", 2)
	partida.inventario.agregar(&"papa", 1)
	partida.enviar_espacio(0)
	partida.enviar_espacio(1)
	var antes: int = partida.dinero
	watch_signals(partida)
	var venta: Dictionary = partida.vender_cajon()
	var esperado: int = 2 * partida.item(&"frijol").precio_venta + partida.item(&"papa").precio_venta
	assert_eq(venta["total"], esperado)
	assert_eq(partida.dinero, antes + esperado)
	assert_signal_emitted(partida, "envio_vendido")
	assert_true(partida.cajon.esta_vacio())


func test_no_compra_lo_que_no_cabe_en_la_mochila() -> void:
	for i in Inventario.ESPACIOS:
		partida.inventario.agregar(StringName("cosa_%d" % i))
	assert_false(partida.comprar(&"semilla_maiz", 1, 30))
	assert_eq(partida.dinero, partida.DINERO_INICIAL, "no cobra")
