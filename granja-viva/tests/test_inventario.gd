extends GutTest
## Pruebas de la mochila: 36 espacios, los 5 primeros son la barra.

var inventario: Inventario


func before_each() -> void:
	inventario = Inventario.new()
	inventario.pila_de = func(id: StringName) -> int: return 1 if id == &"azadon" else 99


func test_vacio_tiene_cero() -> void:
	assert_eq(inventario.cantidad(&"frijol"), 0)
	assert_eq(inventario.buscar(&"frijol"), -1)


func test_agregar_suma() -> void:
	inventario.agregar(&"frijol", 3)
	inventario.agregar(&"frijol")
	assert_eq(inventario.cantidad(&"frijol"), 4)


func test_lo_igual_se_apila_en_el_mismo_espacio() -> void:
	inventario.agregar(&"frijol", 3)
	inventario.agregar(&"maiz", 2)
	inventario.agregar(&"frijol", 5)
	assert_eq(inventario.id_en(0), &"frijol")
	assert_eq(inventario.cantidad_en(0), 8)
	assert_eq(inventario.id_en(1), &"maiz")
	assert_true(inventario.esta_vacio(2))


func test_al_llenar_una_pila_sigue_en_el_proximo_espacio_libre() -> void:
	inventario.agregar(&"frijol", 150)
	assert_eq(inventario.cantidad_en(0), 99)
	assert_eq(inventario.cantidad_en(1), 51)
	assert_eq(inventario.cantidad(&"frijol"), 150)


func test_las_herramientas_van_de_a_una() -> void:
	inventario.agregar(&"azadon", 2)
	assert_eq(inventario.cantidad_en(0), 1)
	assert_eq(inventario.cantidad_en(1), 1)


func test_mochila_llena_devuelve_lo_que_sobra() -> void:
	for i in Inventario.ESPACIOS:
		inventario.agregar(StringName("cosa_%d" % i))
	assert_false(inventario.cabe(&"frijol"))
	assert_eq(inventario.agregar(&"frijol", 3), 3)
	assert_eq(inventario.cantidad(&"frijol"), 0)
	assert_true(inventario.cabe(&"cosa_0", 98), "en una pila a medias todavía caben")
	assert_eq(inventario.agregar(&"cosa_0", 100), 2)


func test_quitar_si_hay() -> void:
	inventario.agregar(&"maiz", 2)
	assert_true(inventario.quitar(&"maiz"))
	assert_eq(inventario.cantidad(&"maiz"), 1)


func test_no_quita_si_no_alcanza() -> void:
	inventario.agregar(&"maiz", 1)
	assert_false(inventario.quitar(&"maiz", 2))
	assert_eq(inventario.cantidad(&"maiz"), 1)


func test_quitar_vacia_el_espacio_al_llegar_a_cero() -> void:
	inventario.agregar(&"maiz", 2)
	inventario.quitar(&"maiz", 2)
	assert_true(inventario.esta_vacio(0))


func test_quitar_gasta_primero_el_espacio_de_mas_a_la_izquierda() -> void:
	inventario.agregar(&"frijol", 120)  # 99 en el 0 y 21 en el 1
	inventario.quitar(&"frijol", 100)
	assert_true(inventario.esta_vacio(0))
	assert_eq(inventario.cantidad_en(1), 20)


func test_quitar_de_un_espacio() -> void:
	inventario.agregar(&"frijol", 5)
	assert_true(inventario.quitar_de(0, 5))
	assert_true(inventario.esta_vacio(0))
	assert_false(inventario.quitar_de(0, 1))


func test_mover_a_un_espacio_vacio() -> void:
	inventario.agregar(&"frijol", 5)
	inventario.mover(0, 20)
	assert_true(inventario.esta_vacio(0))
	assert_eq(inventario.id_en(20), &"frijol")
	assert_eq(inventario.cantidad_en(20), 5)


func test_mover_sobre_otro_objeto_los_intercambia() -> void:
	inventario.agregar(&"frijol", 5)
	inventario.agregar(&"maiz", 2)
	inventario.mover(0, 1)
	assert_eq(inventario.id_en(0), &"maiz")
	assert_eq(inventario.id_en(1), &"frijol")


func test_mover_sobre_lo_mismo_junta_las_pilas() -> void:
	inventario.agregar(&"frijol", 90)
	inventario.mover(0, 5)
	inventario.agregar(&"frijol", 20)  # 9 al espacio 5 y 11 al 0
	inventario.mover(0, 5)
	assert_eq(inventario.cantidad_en(5), 99)
	assert_eq(inventario.cantidad_en(0), 11, "lo que no cabe se queda donde estaba")


func test_avisa_que_cambio_con_el_total() -> void:
	watch_signals(inventario)
	inventario.agregar(&"frijol", 150)
	assert_signal_emitted_with_parameters(inventario, "cambio", [&"frijol", 150])


func test_guardar_y_cargar_deja_todo_en_su_espacio() -> void:
	inventario.agregar(&"azadon")
	inventario.agregar(&"frijol", 7)
	inventario.mover(1, 30)
	var otro := Inventario.new()
	otro.cargar(JSON.parse_string(JSON.stringify(inventario.guardar())))
	assert_eq(otro.id_en(0), &"azadon")
	assert_eq(otro.id_en(30), &"frijol")
	assert_eq(otro.cantidad_en(30), 7)
	assert_true(otro.esta_vacio(1))


func test_totales_suma_los_espacios() -> void:
	var mochila := Inventario.new()
	assert_eq(mochila.totales(), {})
	mochila.agregar(&"maiz", 120)
	mochila.agregar(&"huevo", 2)
	assert_eq(mochila.totales(), {"maiz": 120, "huevo": 2})


func test_cuantos_caben() -> void:
	var mochila := Inventario.new()
	assert_eq(mochila.cuantos_caben(&"maiz"), Inventario.ESPACIOS * Inventario.PILA_MAXIMA)
	for i in Inventario.ESPACIOS - 1:
		mochila.agregar(&"piedra", Inventario.PILA_MAXIMA)
	mochila.agregar(&"maiz", 90)
	assert_eq(mochila.cuantos_caben(&"maiz"), 9, "solo lo que falta para llenar la pila")
	assert_eq(mochila.cuantos_caben(&"huevo"), 0)


func test_agregar_desde_un_espacio() -> void:
	var mochila := Inventario.new()
	mochila.agregar(&"azadon")
	mochila.agregar(&"maiz", 3, Inventario.ESPACIOS_BARRA)
	assert_eq(mochila.buscar(&"maiz"), Inventario.ESPACIOS_BARRA)
	mochila.agregar(&"maiz", 2, 0)
	assert_eq(mochila.cantidad_en(Inventario.ESPACIOS_BARRA), 5, "lo igual se apila donde ya está")
