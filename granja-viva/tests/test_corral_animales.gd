extends GutTest
## Prueba la escena del corral sola (todavía no está en la finca): la vaca aparece
## solo cuando llega, el pesebre y el bebedero son los del corral, y ordeñarla
## pone la leche en la mochila una vez al día.

var corral: Node2D
var _animales_antes: Dictionary
var _mochila_antes: Array


func before_each() -> void:
	_animales_antes = Partida.animales.guardar()
	_mochila_antes = Partida.inventario.guardar()
	Partida.animales.cargar({})
	corral = load("res://scenes/animals/corral_animales.tscn").instantiate()
	add_child_autofree(corral)


func after_each() -> void:
	Partida.animales.cargar(_animales_antes)
	Partida.inventario.cargar(_mochila_antes)


func _llega_lucero() -> void:
	EventBus.animal_llega.emit(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 10})


func test_sin_lucero_no_hay_vaca() -> void:
	assert_null(corral.vaca())
	assert_not_null(corral.get_node("Pesebre"))
	assert_not_null(corral.get_node("Bebedero"))


func test_cuando_llega_lucero_aparece_en_el_corral() -> void:
	_llega_lucero()
	var vaca: Vaca = corral.vaca()
	assert_not_null(vaca)
	assert_eq(vaca.ficha().nombre, "Lucero")
	assert_eq(vaca.position, corral.puerta, "entra por la puerta")
	assert_string_contains(vaca.descripcion(), "preñada")


func test_pesebre_y_bebedero_son_del_corral() -> void:
	var pesebre: Comedero = corral.get_node("Pesebre")
	var bebedero := corral.get_node("Bebedero")
	assert_eq(pesebre.sim(), Partida.animales.corral)
	assert_eq(bebedero.sim(), Partida.animales.corral)
	Partida.inventario.agregar(&"pasto_corte", 2)
	assert_true(pesebre.echar(Partida.item(&"pasto_corte")))
	assert_almost_eq(Partida.animales.corral.alimento, 1.0, 0.001)
	assert_almost_eq(Partida.animales.gallinero.alimento, 0.0, 0.001, "el gallinero no se toca")
	# El bebedero se llena con la regadera que Diana tiene en la mano (la de lata, llena).
	Partida.elegir_ranura(Partida.inventario.buscar(&"regadera"))
	Partida.regaderas.cargar({})
	bebedero.golpear()
	assert_true(Partida.animales.corral.bebedero_lleno())
	assert_eq(Partida.regaderas.cargas(Partida.item(&"regadera")), 2, "10 cargas para el bebedero de Lucero")
	Partida.regaderas.cargar({})


func test_ordenar_pone_la_leche_en_la_mochila_una_vez() -> void:
	_llega_lucero()
	var vaca: Vaca = corral.vaca()
	Partida.animales.corral.leche = 4
	Partida.animales.corral.calidad = &"buena"
	var antes := Partida.inventario.cantidad(&"leche_buena")
	assert_true(vaca.ordenar())
	assert_eq(Partida.inventario.cantidad(&"leche_buena"), antes + 4)
	assert_false(vaca.ordenar(), "ya se ordeñó hoy")
	assert_string_contains(vaca.descripcion(), "ya se ordeñó")


func test_si_la_mochila_esta_llena_no_se_ordena() -> void:
	_llega_lucero()
	var vaca: Vaca = corral.vaca()
	Partida.animales.corral.leche = 3
	# Llena todos los espacios libres con piedras.
	Partida.inventario.agregar(&"piedra", Inventario.ESPACIOS * Inventario.PILA_MAXIMA)
	assert_false(Partida.inventario.cabe(&"leche_corriente", 3))
	assert_false(vaca.ordenar())
	assert_eq(Partida.animales.corral.leche, 3, "la leche sigue ahí")
