extends GutTest
## Lo que Diana conoce (Partida.conocidos): la radio solo anuncia precios de eso.

var _mochila_antes: Array
var _conocidos_antes: Dictionary
var _mapa_antes: String


func before_each() -> void:
	_mochila_antes = Partida.inventario.guardar()
	_conocidos_antes = Partida.conocidos.duplicate()
	_mapa_antes = Partida.mapa_actual
	Partida.mapa_actual = ""
	Partida.conocidos.clear()


func after_each() -> void:
	Partida.inventario.cargar(_mochila_antes)
	Partida.conocidos = _conocidos_antes
	Partida.mapa_actual = _mapa_antes


func test_lo_que_recibe_lo_conoce() -> void:
	assert_false(Partida.conocidos.has("miel"))
	Partida.dar(&"miel", 1)
	assert_true(Partida.conocidos.has("miel"), "cosechado, producido o regalado: entra por dar()")


func test_lo_que_vende_lo_conoce() -> void:
	Partida.inventario.agregar(&"trucha", 2)
	assert_false(Partida.conocidos.has("trucha"))
	assert_true(Partida.vender(&"trucha", 1, 40))
	assert_true(Partida.conocidos.has("trucha"))


func test_lo_que_fabrica_lo_conoce() -> void:
	var receta: RecetaData = load("res://data/recetas/desgranar_maiz.tres")
	Partida.inventario.agregar(&"maiz", 1)
	assert_true(Partida.fabricar(receta))
	assert_true(Partida.conocidos.has(String(receta.resultado)))


func test_se_guarda_y_una_partida_vieja_toma_lo_de_la_mochila() -> void:
	Partida.conocer(&"frijol")
	Partida.conocer(&"cuajada")
	var guardado: Array = JSON.parse_string(JSON.stringify(Partida.guardar()["conocidos"]))
	Partida.cargar_conocidos(guardado)
	assert_eq(Partida.conocidos, {"frijol": true, "cuajada": true})
	Partida.inventario.vaciar()
	Partida.inventario.agregar(&"papa", 3)
	Partida.cargar_conocidos(null)
	assert_eq(Partida.conocidos, {"papa": true}, "sin el dato, lo que hay en la mochila")
