extends Node
func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame
func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	Partida.cultivos.arar(Vector2i(21, 5)); Partida.cultivos.sembrar(Vector2i(21, 5), preload("res://data/crops/maiz.tres"))
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/casa_abuela.tscn", "Entrada")
	await _esperar(3)
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/finca.tscn", "SalidaCasa")
	await _esperar(3)
	var mundo: Node = main.get_node("Mundo")
	var campo: Node = mundo.get_child(mundo.get_child_count() - 1).get_node("Campo")
	var ok: bool = campo.get_node("Plantas").get_child_count() == 1 and campo.get_node("Labranza").get_cell_source_id(Vector2i(21, 5)) == 0
	print(("  OK   " if ok else "  FALLA ") + "el maíz sigue sembrado al volver de la casa")
	get_tree().quit(0 if ok else 1)
