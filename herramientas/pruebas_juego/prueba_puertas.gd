extends Node

var main: Node
var j: Node2D
var mundo: Node
var fallos := 0

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _mapa() -> Node:
	return mundo.get_child(mundo.get_child_count() - 1)

func _ready() -> void:
	TimeManager.corriendo = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	mundo = main.get_node("Mundo")
	var mapas := []
	for d in ["res://scenes/world/", "res://scenes/world/interiores/"]:
		for f in ResourceLoader.list_directory(d):
			if f.ends_with(".tscn") and not f in ["puerta.tscn", "campo.tscn", "lluvia.tscn"]:
				mapas.append(d + f)
	var conexiones := 0
	for ruta in mapas:
		var plantilla: Node = load(ruta).instantiate()
		var llegada: String = plantilla.get_node("Llegadas").get_child(0).name
		var puertas := []
		for p in plantilla.find_children("*", "Area2D", true, false):
			if p.get("mapa_destino") != null:
				puertas.append([plantilla.get_path_to(p), p.mapa_destino, p.punto_llegada])
		plantilla.free()
		for datos in puertas:
			EventBus.cambio_de_mapa_pedido.emit(ruta, llegada)
			await _esperar(5)
			var puerta: Area2D = _mapa().get_node(datos[0])
			j.global_position = puerta.global_position + Vector2(0, 4)
			await _esperar(6)
			var destino: Node = _mapa()
			var marca: Node2D = destino.get_node_or_null("Llegadas/" + datos[2])
			var bien: bool = destino.scene_file_path == datos[1] and marca != null and j.global_position.distance_to(marca.global_position) < 24
			if not bien: fallos += 1
			conexiones += 1
			print(("  OK   " if bien else "  FALLA ") + "%s --%s--> %s (%s)" % [ruta.get_file().get_basename(), datos[0], datos[1].get_file().get_basename(), datos[2]])
	print("RESULTADO: %d conexiones, %s" % [conexiones, "TODO BIEN" if fallos == 0 else "%d fallos" % fallos])
	get_tree().quit(fallos)
