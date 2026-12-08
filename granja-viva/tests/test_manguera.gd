extends GutTest
## La manguera de la pila a los bebederos con flotador: solo se ve, pero sus puntos
## tienen que ir de un lado al otro en píxeles enteros.


func test_va_de_la_pila_al_bebedero() -> void:
	var desde := Vector2(416, 204)
	var hasta := Vector2(528, 183)
	var puntos := Manguera.puntos(desde, hasta)
	assert_gt(puntos.size(), 2)
	assert_eq(puntos[0], desde + Vector2(0.5, 0.5))
	assert_eq(puntos[puntos.size() - 1], hasta + Vector2(0.5, 0.5))


func test_cada_punto_cae_en_el_centro_de_un_pixel() -> void:
	for p in Manguera.puntos(Vector2(10, 10), Vector2(90, 40)):
		assert_eq(p - p.floor(), Vector2(0.5, 0.5))


func test_se_comba_hacia_abajo() -> void:
	var puntos := Manguera.puntos(Vector2(0, 0), Vector2(80, 0), 3.0)
	var medio := puntos[puntos.size() / 2]
	assert_gt(medio.y, 0.5, "cuelga un poco en la mitad")


func test_sin_largo_no_falla() -> void:
	assert_eq(Manguera.puntos(Vector2(5, 5), Vector2(5, 5)).size(), 2)
