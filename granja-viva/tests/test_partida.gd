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


func test_las_herramientas_iniciales_caben_en_la_barra_con_un_espacio_libre() -> void:
	partida.inventario.pila_de = partida._pila_de
	partida.llenar_mochila_inicial()
	assert_lt(partida.HERRAMIENTAS_INICIALES.size(), Inventario.ESPACIOS_BARRA)
	for i in partida.HERRAMIENTAS_INICIALES.size():
		assert_eq(partida.inventario.id_en(i), partida.HERRAMIENTAS_INICIALES[i], "la herramienta %d va en su ranura" % i)
	assert_true(partida.inventario.esta_vacio(Inventario.ESPACIOS_BARRA - 1), "la última ranura de la barra queda libre")


func test_el_regalo_de_la_abuela_va_a_la_mochila() -> void:
	partida.inventario.pila_de = partida._pila_de
	partida.llenar_mochila_inicial()
	for id in partida.REGALO_DE_LA_ABUELA:
		assert_eq(partida.inventario.cantidad(id), partida.REGALO_DE_LA_ABUELA[id], "llegan todas: %s" % id)
		assert_gte(partida.inventario.buscar(id), Inventario.ESPACIOS_BARRA, "%s no tapa la barra" % id)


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
	# El cajón paga el 80 %: fríjol 35 → 28, papa 40 → 32.
	var esperado: int = 2 * 28 + 32
	assert_eq(venta["total"], esperado)
	assert_eq(partida.dinero, antes + esperado)
	assert_signal_emitted(partida, "envio_vendido")
	assert_true(partida.cajon.esta_vacio())


func test_no_compra_lo_que_no_cabe_en_la_mochila() -> void:
	for i in Inventario.ESPACIOS:
		partida.inventario.agregar(StringName("cosa_%d" % i))
	assert_false(partida.comprar(&"semilla_maiz", 1, 30))
	assert_eq(partida.dinero, partida.DINERO_INICIAL, "no cobra")


# --- Animales: una gallina comprada llega al gallinero, no a la mochila.

## Conecta la partida de la prueba a EventBus.animal_llega en lugar de la global
## (en la prueba no corre _ready), para no llenar el gallinero de la Partida de verdad.
func _escuchar_llegadas() -> void:
	if EventBus.animal_llega.is_connected(Partida._al_llegar_animal):
		EventBus.animal_llega.disconnect(Partida._al_llegar_animal)
	EventBus.animal_llega.connect(partida._al_llegar_animal)


func _dejar_de_escuchar() -> void:
	if EventBus.animal_llega.is_connected(partida._al_llegar_animal):
		EventBus.animal_llega.disconnect(partida._al_llegar_animal)
	if not EventBus.animal_llega.is_connected(Partida._al_llegar_animal):
		EventBus.animal_llega.connect(Partida._al_llegar_animal)


func test_comprar_una_gallina_la_manda_al_gallinero_y_cobra_su_precio() -> void:
	_escuchar_llegadas()
	watch_signals(EventBus)
	var gallina: ItemData = partida.item(&"gallina")
	assert_eq(gallina.tipo, ItemData.Tipo.ANIMAL)
	assert_gt(gallina.precio_compra, 0, "el precio está en gallina.tres")
	assert_true(partida.comprar(&"gallina", 1, gallina.precio_compra))
	assert_eq(partida.dinero, partida.DINERO_INICIAL - gallina.precio_compra)
	assert_eq(partida.inventario.cantidad(&"gallina"), 0, "no entra a la mochila")
	assert_eq(partida.animales.gallinero.gallinas.size(), 1, "está en el gallinero")
	assert_signal_emitted_with_parameters(EventBus, "animal_llega", [&"gallina", {"raza": "gallina_criolla"}])
	_dejar_de_escuchar()


func test_sin_sitio_en_el_gallinero_no_cobra() -> void:
	_escuchar_llegadas()
	partida.dinero = 100000
	for i in partida.animales.gallinero.instalacion.capacidad:
		partida.animales.recibir(&"gallina")
	assert_false(partida.cabe_animal(partida.item(&"gallina")))
	assert_false(partida.comprar(&"gallina", 1, 250))
	assert_eq(partida.dinero, 100000, "no cobra")
	_dejar_de_escuchar()


func test_sin_plata_no_llega_la_gallina() -> void:
	_escuchar_llegadas()
	assert_false(partida.comprar(&"gallina", 1, partida.DINERO_INICIAL + 1))
	assert_true(partida.animales.gallinero.esta_vacio())
	_dejar_de_escuchar()


func test_dar_un_animal_no_lo_mete_a_la_mochila() -> void:
	_escuchar_llegadas()
	assert_eq(partida.dar(&"gallina", 2), 0)
	assert_eq(partida.inventario.cantidad(&"gallina"), 0)
	assert_eq(partida.animales.gallinero.gallinas.size(), 2)
	_dejar_de_escuchar()


func test_los_animales_no_se_venden_ni_se_envian() -> void:
	assert_false(partida.se_vende(&"gallina"))
	assert_false(Gente.le_compra(&"aurelio", partida.item(&"gallina")), "Aurelio no compra gallinas")
	assert_true(partida.se_vende(&"huevo"), "los huevos sí")


func test_el_cajon_paga_el_80_por_ciento() -> void:
	assert_almost_eq(partida.economia.pago_cajon, 0.8, 0.001)
	assert_eq(partida.precio_cajon(&"frijol"), 28)
	assert_eq(partida.precio_cajon(&"maiz"), 40)
	assert_eq(partida.texto_pago_cajon(), "La chiva de Yeison paga el 80 %")


func test_precios_de_la_economia_de_la_fase_1() -> void:
	assert_eq(partida.item(&"gallina").precio_compra, 180)
	assert_eq(partida.item(&"concentrado").precio_compra, 20)
	assert_eq(partida.item(&"semilla_papa").precio_compra, 25, "la papa de semilla se vuelve a comprar")
	assert_eq(partida.item(&"semilla_fresa").precio_compra, 35, "la plántula de fresa se vuelve a comprar")


func test_desgranar_una_mazorca_da_tres_de_maiz_con_los_mismos_nutrientes() -> void:
	var receta: RecetaData = null
	for r: RecetaData in partida.recetas:
		if r.resultado == &"maiz_desgranado":
			receta = r
	assert_not_null(receta, "existe la receta de desgranar")
	partida.inventario.agregar(&"maiz", 1)
	assert_true(partida.fabricar(receta))
	assert_eq(partida.inventario.cantidad(&"maiz_desgranado"), 3)
	var grano: ItemData = partida.item(&"maiz_desgranado")
	var mazorca: ItemData = partida.item(&"maiz")
	assert_true(grano.es_alimento())
	assert_almost_eq(grano.proteina, mazorca.proteina, 0.001)
	assert_almost_eq(grano.energia, mazorca.energia, 0.001)
	assert_eq(grano.precio_venta, 12)


func test_el_maiz_y_el_concentrado_son_alimento() -> void:
	assert_true(partida.item(&"maiz").es_alimento())
	assert_true(partida.item(&"concentrado").es_alimento())
	assert_gt(partida.item(&"concentrado").proteina, partida.item(&"maiz").proteina, "el concentrado de postura trae más proteína")
	assert_gt(partida.item(&"concentrado").precio_compra, 0, "Aurelio lo vende")
	assert_false(partida.item(&"huevo").es_alimento())
	assert_false(partida.item(&"azadon").es_alimento())


func test_al_terminar_el_dia_pasan_la_noche_los_animales() -> void:
	var gallina: AnimalSim = partida.animales.recibir(&"gallina")
	var edad: int = gallina.edad_dias
	partida._al_terminar_dia(null)
	assert_eq(gallina.edad_dias, edad + 1)


# --- Cuajada: se aprende con Ruperta (bandera receta_cuajada).

func _recetas_de_cuajada() -> Array:
	return partida.recetas.filter(func(r: RecetaData) -> bool: return r.resultado == &"cuajada")


func test_hay_tres_recetas_de_cuajada_segun_la_leche() -> void:
	var por_leche := {}
	for receta: RecetaData in _recetas_de_cuajada():
		assert_eq(receta.ingredientes.get(&"cuajo", 0), 1, "toda cuajada lleva 1 cuajo")
		for id in receta.ingredientes:
			if id != &"cuajo":
				por_leche[id] = receta.ingredientes[id]
	assert_eq(por_leche, {&"leche_buena": 3, &"leche_corriente": 4, &"leche_excelente": 3})


func test_la_cuajada_solo_se_ve_despues_de_ruperta() -> void:
	for receta: RecetaData in _recetas_de_cuajada():
		assert_eq(receta.requiere_bandera, "receta_cuajada")
		assert_false(receta.disponible({}))
		assert_true(receta.disponible({"receta_cuajada": true}))


func test_el_cuajo_se_vende_solo_despues_de_ruperta() -> void:
	var cuajo: ItemData = partida.item(&"cuajo")
	assert_eq(cuajo.precio_compra, 5)
	assert_eq(cuajo.precio_venta, 1)
	assert_false(cuajo.disponible({}))
	assert_true(cuajo.disponible({"receta_cuajada": true}))
	assert_eq(partida.item(&"cuajada").precio_venta, 95)


func test_hacer_cuajada_con_leche_buena() -> void:
	var receta: RecetaData = null
	for r: RecetaData in _recetas_de_cuajada():
		if r.ingredientes.has(&"leche_buena"):
			receta = r
	partida.inventario.agregar(&"leche_buena", 3)
	partida.inventario.agregar(&"cuajo", 1)
	assert_true(partida.fabricar(receta))
	assert_eq(partida.inventario.cantidad(&"cuajada"), 1)
	assert_eq(partida.inventario.cantidad(&"leche_buena"), 0)


func test_la_puerta_del_gallinero_pone_y_quita_la_bandera() -> void:
	var bandera: String = partida.datos_enemigos.bandera_gallinero_cerrado
	var banderas := Gente.relaciones.banderas
	var habia := banderas.has(bandera)
	partida.animales.gallinero.cerrar_puerta()
	partida.anotar_puerta_gallinero()
	assert_true(banderas.get(bandera, false), "cerrada: el zorro lo sabe")
	partida.animales.gallinero.abrir_puerta()
	partida.anotar_puerta_gallinero()
	assert_false(banderas.has(bandera), "abierta: sin bandera")
	if habia:
		banderas[bandera] = true


func test_aurelio_no_compra_lo_que_pide_una_bandera_que_falta() -> void:
	var miel: ItemData = partida.item(&"miel")
	var banderas := Gente.relaciones.banderas
	var habia := banderas.has(miel.requiere_bandera)
	banderas.erase(miel.requiere_bandera)
	assert_false(Gente.le_compra(&"aurelio", miel), "sin receta_ahumador no le compra miel")
	banderas[miel.requiere_bandera] = true
	assert_true(Gente.le_compra(&"aurelio", miel), "con la bandera sí")
	if not habia:
		banderas.erase(miel.requiere_bandera)
	assert_true(Gente.le_compra(&"aurelio", partida.item(&"huevo")), "lo que no pide bandera, siempre")


func test_elegir_objeto_lo_pasa_de_la_mochila_a_la_barra() -> void:
	partida.inventario.pila_de = partida._pila_de
	partida.llenar_mochila_inicial()
	assert_true(partida.elegir_objeto(&"semilla_maiz"))
	assert_eq(partida.inventario.id_en(Inventario.ESPACIOS_BARRA - 1), &"semilla_maiz", "va al espacio libre de la barra")
	assert_eq(partida.ranura, Inventario.ESPACIOS_BARRA - 1)
	assert_eq(partida.item_en_mano().id, &"semilla_maiz")
	# Con la barra llena va a la última ranura y lo que había ahí pasa a la mochila.
	assert_true(partida.elegir_objeto(&"semilla_papa"))
	assert_eq(partida.inventario.id_en(Inventario.ESPACIOS_BARRA - 1), &"semilla_papa")
	assert_gte(partida.inventario.buscar(&"semilla_maiz"), Inventario.ESPACIOS_BARRA)
	assert_eq(partida.inventario.cantidad(&"semilla_maiz"), 10, "no se pierde nada")
	# Lo que ya está en la barra solo se elige.
	assert_true(partida.elegir_objeto(&"hacha"))
	assert_eq(partida.ranura, partida.inventario.buscar(&"hacha"))
	assert_false(partida.elegir_objeto(&"miel"), "lo que no tiene no se elige")


func test_la_ranura_no_pasa_de_la_barra() -> void:
	partida.elegir_ranura(Inventario.ESPACIOS_BARRA + 3)
	assert_eq(partida.ranura, Inventario.ESPACIOS_BARRA - 1)
	partida.elegir_ranura(Inventario.ESPACIOS_BARRA - 1)
	partida.mover_ranura(1)
	assert_eq(partida.ranura, 0, "la rueda da la vuelta")
