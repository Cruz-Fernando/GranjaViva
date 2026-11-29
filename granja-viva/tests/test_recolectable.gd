extends GutTest
## Prueba una mora de verdad dentro de la vereda: se cosecha, se queda sin
## fruta y vuelve a dar después de dormir los días que le tocan.

var vereda: Node2D


func before_each() -> void:
	Recolectable.registro = RecolectablesSim.new()
	TimeManager.corriendo = false
	vereda = load("res://scenes/world/vereda.tscn").instantiate()
	add_child_autofree(vereda)


func _primera(prefijo: String) -> Recolectable:
	for planta in vereda.get_node("Plantas").get_children():
		if planta.name.begins_with(prefijo):
			return planta
	return null


func test_la_mora_empieza_con_fruta() -> void:
	var mora := _primera("ArbustoMora")
	assert_true(mora.esta_lista())
	assert_eq(mora.get_node("Sprite2D").frame, 0)


func test_al_cosecharla_queda_sin_fruta() -> void:
	var mora := _primera("ArbustoMora")
	mora._cosechar()
	assert_false(mora.esta_lista())
	assert_eq(mora.get_node("Sprite2D").frame, 1)


func test_vuelve_a_dar_despues_de_sus_dias() -> void:
	var mora := _primera("ArbustoMora")
	mora._cosechar()
	for i in mora.dias_para_volver:
		TimeManager.dormir()
	assert_true(mora.esta_lista())
	assert_eq(mora.get_node("Sprite2D").frame, 0)


func test_la_silvestre_desaparece_al_recogerla() -> void:
	var guascas := _primera("SilvestreGuascas")
	guascas._cosechar()
	assert_false(guascas.get_node("Sprite2D").visible)


func test_lo_cosechado_se_recuerda_al_volver_al_mapa() -> void:
	_primera("ArbustoMora")._cosechar()
	var otra_vez: Node2D = load("res://scenes/world/vereda.tscn").instantiate()
	add_child_autofree(otra_vez)
	var mora: Recolectable = otra_vez.get_node("Plantas/ArbustoMora")
	assert_false(mora.esta_lista())


func test_lo_cosechado_llega_al_inventario() -> void:
	var antes := Partida.inventario.cantidad(&"mora")
	_primera("ArbustoMora")._cosechar()
	assert_gt(Partida.inventario.cantidad(&"mora"), antes)
	assert_not_null(Partida.item(&"mora"), "La mora debe tener ficha en Partida.ITEMS")


func test_todo_lo_que_se_recoge_tiene_ficha() -> void:
	for id in [&"mora", &"uchuva", &"guayaba", &"tomate_arbol", &"durazno", &"guascas",
			&"hierbabuena", &"berros", &"trucha", &"capitan"]:
		assert_not_null(Partida.item(id), "%s no tiene ficha en Partida.ITEMS" % id)
