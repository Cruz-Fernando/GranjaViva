extends GutTest
## Revisa que cada puerta de cada mapa lleve a un mapa que existe y a un punto
## de llegada que existe en ese mapa. Si alguien mueve o borra una llegada al
## editar un mapa en Godot, esta prueba lo avisa.

const CARPETAS := ["res://scenes/world/", "res://scenes/world/interiores/"]
const NO_SON_MAPAS := ["puerta.tscn", "campo.tscn", "lluvia.tscn"]


func _mapas() -> Array:
	var rutas := []
	for carpeta in CARPETAS:
		for archivo in ResourceLoader.list_directory(carpeta):
			if archivo.ends_with(".tscn") and not archivo in NO_SON_MAPAS:
				rutas.append(carpeta + archivo)
	return rutas


func test_todas_las_puertas_llevan_a_una_llegada_que_existe() -> void:
	var revisadas := 0
	for ruta in _mapas():
		var mapa: Node = load(ruta).instantiate()
		for puerta in mapa.find_children("*", "Area2D", true, false):
			if puerta.get("mapa_destino") == null:
				continue
			revisadas += 1
			var destino: String = puerta.mapa_destino
			assert_true(ResourceLoader.exists(destino), "%s: %s lleva a %s, que no existe" % [ruta.get_file(), puerta.name, destino])
			if ResourceLoader.exists(destino):
				var otro: Node = load(destino).instantiate()
				assert_not_null(otro.get_node_or_null("Llegadas/" + puerta.punto_llegada),
					"%s: %s espera la llegada %s en %s" % [ruta.get_file(), puerta.name, puerta.punto_llegada, destino.get_file()])
				otro.free()
		mapa.free()
	assert_gt(revisadas, 30, "se revisaron %d puertas" % revisadas)


func test_cada_mapa_se_puede_dejar() -> void:
	for ruta in _mapas():
		var mapa: Node = load(ruta).instantiate()
		var salidas := mapa.find_children("*", "Area2D", true, false).filter(func(p: Node) -> bool: return p.get("mapa_destino") != null)
		assert_gt(salidas.size(), 0, "%s no tiene ninguna salida" % ruta.get_file())
		mapa.free()
