extends Node

var main: Node
var j: Node2D
var mundo: Node
var fallos := 0
const CERRADAS := ["proyecto_puente_colgante_hecho", "proyecto_reserva_nacimiento_hecho"]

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
	# Las zonas altas se abren con los proyectos de la Junta: aquí se prueban abiertas
	# y al final, cerradas.
	for bandera in CERRADAS:
		Gente.relaciones.banderas[bandera] = true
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
	# Sin los proyectos de la Junta, las puertas del bosque y del páramo no dejan pasar.
	for bandera in CERRADAS:
		Gente.relaciones.banderas.erase(bandera)
	for datos in [["res://scenes/world/finca.tscn", "SalidaBosque", "puente colgante"],
			["res://scenes/world/nacimiento.tscn", "Salidas/HaciaBosque", "puente colgante"],
			["res://scenes/world/nacimiento.tscn", "Salidas/HaciaParamo", "Reserva del nacimiento"]]:
		var plantilla: Node = load(datos[0]).instantiate()
		var llegada: String = plantilla.get_node("Llegadas").get_child(0).name
		plantilla.free()
		EventBus.cambio_de_mapa_pedido.emit(datos[0], llegada)
		await _esperar(5)
		var avisos := []
		var oir := func(texto: String) -> void: avisos.append(texto)
		EventBus.mensaje.connect(oir)
		j.global_position = _mapa().get_node(datos[1]).global_position + Vector2(0, 4)
		await _esperar(6)
		EventBus.mensaje.disconnect(oir)
		var bien: bool = _mapa().scene_file_path == datos[0] and avisos.size() == 1 and String(avisos[0]).contains(datos[2])
		if not bien: fallos += 1
		print(("  OK   " if bien else "  FALLA ") + "%s --%s--> cerrada sin el proyecto (%s)" % [datos[0].get_file().get_basename(), datos[1], avisos])
	print("RESULTADO: %d conexiones, %s" % [conexiones, "TODO BIEN" if fallos == 0 else "%d fallos" % fallos])
	get_tree().quit(fallos)
