extends GutTest
## Pruebas de los cambios que Diana le hace a la finca.

var finca: FincaSim


func before_each() -> void:
	finca = FincaSim.new()


func test_un_arbol_cae_con_los_golpes_necesarios() -> void:
	assert_false(finca.golpear("arbol:A", 3))
	assert_false(finca.golpear("arbol:A", 3))
	assert_true(finca.golpear("arbol:A", 3))


func test_los_golpes_de_cada_cosa_van_aparte() -> void:
	finca.golpear("arbol:A", 3)
	finca.golpear("arbol:A", 3)
	assert_false(finca.golpear("arbol:B", 3))
	assert_eq(finca.golpes("arbol:A"), 2)


func test_lo_quitado_se_recuerda() -> void:
	finca.quitar("arbol:A")
	assert_true(finca.esta_quitado("arbol:A"))
	assert_false(finca.esta_quitado("arbol:B"))


func test_no_se_construye_dos_veces_en_la_misma_casilla() -> void:
	assert_true(finca.colocar(Vector2i(2, 3), &"cerca"))
	assert_false(finca.colocar(Vector2i(2, 3), &"porton"))
	assert_eq(finca.colocado_en(Vector2i(2, 3)), &"cerca")


func test_retirar_devuelve_lo_que_habia() -> void:
	finca.colocar(Vector2i(2, 3), &"porton")
	assert_eq(finca.retirar(Vector2i(2, 3)), &"porton")
	assert_eq(finca.colocado_en(Vector2i(2, 3)), &"")
	assert_eq(finca.retirar(Vector2i(2, 3)), &"", "en una casilla vacía no hay nada que retirar")


func test_clave_de_casilla() -> void:
	assert_eq(FincaSim.clave_celda(Vector2i(-1, 7)), "celda:-1,7")


func test_terrenos_desbloqueados() -> void:
	finca.desbloquear(&"cafetal")
	assert_true(finca.esta_desbloqueado(&"cafetal"))
	assert_false(finca.esta_desbloqueado(&"vega"))
