extends GutTest
## Pruebas del cajón de envío: lo que se deja se vende en la noche.

const PRECIOS := {&"frijol": 35, &"papa": 40}

var cajon: CajonEnvio


func before_each() -> void:
	cajon = CajonEnvio.new()


func _precio(id: StringName) -> int:
	return PRECIOS.get(id, 0)


func test_empieza_vacio() -> void:
	assert_true(cajon.esta_vacio())
	assert_eq(cajon.total(_precio), 0)


func test_depositar_suma() -> void:
	cajon.depositar(&"frijol", 3)
	cajon.depositar(&"frijol", 2)
	assert_eq(cajon.cantidad(&"frijol"), 5)


func test_sacar_devuelve_si_hay() -> void:
	cajon.depositar(&"papa", 3)
	assert_true(cajon.sacar(&"papa", 2))
	assert_eq(cajon.cantidad(&"papa"), 1)
	assert_false(cajon.sacar(&"papa", 2))
	assert_true(cajon.sacar(&"papa", 1))
	assert_true(cajon.esta_vacio())


func test_el_total_es_precio_por_cantidad() -> void:
	cajon.depositar(&"frijol", 3)
	cajon.depositar(&"papa", 2)
	assert_eq(cajon.total(_precio), 3 * 35 + 2 * 40)


func test_vender_paga_todo_y_vacia_el_cajon() -> void:
	cajon.depositar(&"frijol", 3)
	cajon.depositar(&"papa", 2)
	var venta := cajon.vender(_precio)
	assert_eq(venta["total"], 185)
	assert_eq_deep(venta["vendido"], {&"frijol": 3, &"papa": 2})
	assert_true(cajon.esta_vacio())


func test_vender_un_cajon_vacio_da_cero() -> void:
	assert_eq(cajon.vender(_precio)["total"], 0)


func test_guardar_y_cargar() -> void:
	cajon.depositar(&"frijol", 4)
	var otro := CajonEnvio.new()
	otro.cargar(JSON.parse_string(JSON.stringify(cajon.guardar())))
	assert_eq(otro.cantidad(&"frijol"), 4)
