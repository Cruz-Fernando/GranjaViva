extends GutTest
## Pruebas del límite de peces por pozo.

const POZO := "res://scenes/world/rio.tscn:Pesca/PozoTrucha6"
const OTRO := "res://scenes/world/rio.tscn:Pesca/PozoTrucha17"


func test_un_pozo_nuevo_da_todos_sus_peces() -> void:
	assert_eq(PozosSim.new().quedan(POZO, 2), 2)


func test_cada_pez_sacado_cuenta_solo_en_su_pozo() -> void:
	var pozos := PozosSim.new()
	pozos.sacar(POZO)
	assert_eq(pozos.quedan(POZO, 2), 1)
	assert_eq(pozos.quedan(OTRO, 2), 2)
	pozos.sacar(POZO)
	pozos.sacar(POZO)
	assert_eq(pozos.quedan(POZO, 2), 0, "nunca menos de 0")


func test_en_la_noche_vuelven_los_peces() -> void:
	var pozos := PozosSim.new()
	pozos.sacar(POZO)
	pozos.sacar(POZO)
	pozos.nuevo_dia()
	assert_eq(pozos.quedan(POZO, 2), 2)


func test_se_guarda_y_se_carga() -> void:
	var pozos := PozosSim.new()
	pozos.sacar(POZO)
	var otro := PozosSim.new()
	# JSON devuelve los números como decimales.
	otro.cargar(JSON.parse_string(JSON.stringify(pozos.guardar())))
	assert_eq(otro.quedan(POZO, 2), 1)
	assert_eq(otro.quedan(OTRO, 2), 2)


func test_la_economia_limita_la_pesca() -> void:
	var economia: EconomiaData = load("res://data/economia/economia.tres")
	assert_eq(economia.energia_por_lance, 2, "2 de energía por lance, como el hacha")
	assert_eq(economia.peces_por_pozo, 2)
	assert_eq(load("res://data/items/trucha.tres").precio_venta, 40)
	assert_eq(load("res://data/items/capitan.tres").precio_venta, 55)
