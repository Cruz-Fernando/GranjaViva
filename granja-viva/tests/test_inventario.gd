extends GutTest
## Pruebas del inventario.

var inventario: Inventario


func before_each() -> void:
	inventario = Inventario.new()


func test_vacio_tiene_cero() -> void:
	assert_eq(inventario.cantidad(&"frijol"), 0)


func test_agregar_suma() -> void:
	inventario.agregar(&"frijol", 3)
	inventario.agregar(&"frijol")
	assert_eq(inventario.cantidad(&"frijol"), 4)


func test_quitar_si_hay() -> void:
	inventario.agregar(&"maiz", 2)
	assert_true(inventario.quitar(&"maiz"))
	assert_eq(inventario.cantidad(&"maiz"), 1)


func test_no_quita_si_no_alcanza() -> void:
	inventario.agregar(&"maiz", 1)
	assert_false(inventario.quitar(&"maiz", 2))
	assert_eq(inventario.cantidad(&"maiz"), 1)
