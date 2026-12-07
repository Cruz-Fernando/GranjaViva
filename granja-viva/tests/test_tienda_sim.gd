extends GutTest
## Precios de la tienda según el cariño (docs/personajes/relaciones.md, "Por cariño").


func test_el_factor_sigue_la_tabla_de_corazones() -> void:
	var esperado := {-3: 1.25, -1: 1.25, 0: 1.10, 1: 1.10, 2: 1.0, 3: 1.0, 4: 0.95, 5: 0.95, 6: 0.90, 8: 0.90, 10: 0.90}
	for corazones in esperado:
		assert_almost_eq(TiendaSim.factor(corazones), esperado[corazones], 0.001, "%d corazones" % corazones)


func test_una_molestia_de_2_o_mas_sube_10_por_ciento() -> void:
	assert_almost_eq(TiendaSim.factor(2, 1.5), 1.0, 0.001, "molestia 1,5 no alcanza")
	assert_almost_eq(TiendaSim.factor(2, 2.0), 1.10, 0.001)
	assert_almost_eq(TiendaSim.factor(6, 3.0), 1.0, 0.001, "buen amigo pero molesto: queda en normal")


func test_comprar_con_cariño_sale_mas_barato() -> void:
	assert_eq(TiendaSim.precio_compra(30, TiendaSim.factor(2)), 30)
	assert_eq(TiendaSim.precio_compra(30, TiendaSim.factor(0)), 33)
	assert_eq(TiendaSim.precio_compra(30, TiendaSim.factor(-1)), 38)
	assert_eq(TiendaSim.precio_compra(30, TiendaSim.factor(6)), 27)


func test_vender_con_cariño_paga_mas() -> void:
	assert_eq(TiendaSim.precio_venta(50, TiendaSim.factor(2)), 50)
	assert_eq(TiendaSim.precio_venta(50, TiendaSim.factor(1)), 45)
	assert_eq(TiendaSim.precio_venta(50, TiendaSim.factor(7)), 55)


func test_aurelio_paga_entre_el_90_y_el_110_por_ciento() -> void:
	# Resentido y molesto, igual paga el 90 %: más que el cajón (80 %).
	assert_eq(TiendaSim.precio_venta(50, TiendaSim.factor(-2)), 45)
	assert_eq(TiendaSim.precio_venta(50, TiendaSim.factor(-2, 3.0)), 45)
	assert_eq(TiendaSim.precio_venta(100, 0.5), 110, "nunca pasa del 110 %")


func test_nada_cuesta_menos_de_un_durazno() -> void:
	assert_eq(TiendaSim.precio_compra(1, 0.9), 1)


func test_no_se_gana_comprando_y_revendiendo_semillas() -> void:
	# Ni con el mejor trato la tienda paga por una semilla más de lo que la cobra.
	for archivo in ResourceLoader.list_directory("res://data/items/"):
		if not archivo.ends_with(".tres"):
			continue
		var item: ItemData = load("res://data/items/" + archivo)
		if item.precio_compra > 0:
			var f := TiendaSim.factor(10)
			assert_lt(TiendaSim.precio_venta(item.precio_venta, f), TiendaSim.precio_compra(item.precio_compra, f), String(item.id))


func test_nivel_y_texto() -> void:
	assert_eq(TiendaSim.nivel(1), "Distante")
	assert_eq(TiendaSim.nivel(4), "Amigo")
	assert_eq(TiendaSim.nivel(9), "Cercano")
	assert_eq(TiendaSim.texto_factor(1.0), "precio normal")
	assert_eq(TiendaSim.texto_factor(1.1), "+10 %")
	assert_eq(TiendaSim.texto_factor(0.95), "-5 %")
