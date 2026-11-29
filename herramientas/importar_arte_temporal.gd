extends SceneTree
## Arma en Godot los recursos del arte temporal:
##   - el TileSet de la finca, con colisiones y terrains (autotile) para el agua y el camino
##   - las animaciones de Diana (SpriteFrames)
##
## Uso, después de generar las imágenes con arte_temporal.py:
##   cd granja-viva
##   godot --headless --import
##   godot --headless -s ../herramientas/importar_arte_temporal.gd

const TILESET := "res://assets/tiles/temporal/finca_temporal.tres"
const DIANA := "res://assets/sprites/temporal/diana_frames.tres"

## Coordenadas en el atlas (ver atlas_tiles() en arte_temporal.py)
const SOLIDOS: Array[Vector2i] = [
	Vector2i(7, 0),  # roca
	Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),  # cercas de guadua
	Vector2i(3, 1),  # arbusto
	Vector2i(5, 1), Vector2i(6, 1), Vector2i(0, 6),  # paredes y muros interiores
]
const FILA_AGUA := 2
const FILA_CAMINO := 4
const TERRAIN_CAMINO := 0
const TERRAIN_AGUA := 1

## Bits de la máscara del arte: N=1, E=2, S=4, O=8 (vecino del mismo terrain)
const LADOS := {
	1: TileSet.CELL_NEIGHBOR_TOP_SIDE,
	2: TileSet.CELL_NEIGHBOR_RIGHT_SIDE,
	4: TileSet.CELL_NEIGHBOR_BOTTOM_SIDE,
	8: TileSet.CELL_NEIGHBOR_LEFT_SIDE,
}


func _init() -> void:
	_crear_tileset()
	_crear_animaciones_diana()
	print("Recursos del arte temporal listos")
	quit()


func _crear_tileset() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()

	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_SIDES)
	ts.add_terrain(0)
	ts.set_terrain_name(0, TERRAIN_CAMINO, "Camino")
	ts.set_terrain_color(0, TERRAIN_CAMINO, Color(0.73, 0.54, 0.34))
	ts.add_terrain(0)
	ts.set_terrain_name(0, TERRAIN_AGUA, "Agua")
	ts.set_terrain_color(0, TERRAIN_AGUA, Color(0.25, 0.5, 0.7))

	var fuente := TileSetAtlasSource.new()
	fuente.texture = load("res://assets/tiles/temporal/finca_temporal.png")
	fuente.texture_region_size = Vector2i(16, 16)
	ts.add_source(fuente, 0)

	var cuadro := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for y in 7:
		for x in (2 if y == 6 else 8):
			var coords := Vector2i(x, y)
			fuente.create_tile(coords)
			var datos := fuente.get_tile_data(coords, 0)
			var es_agua := y == FILA_AGUA or y == FILA_AGUA + 1
			if coords in SOLIDOS or es_agua:
				datos.add_collision_polygon(0)
				datos.set_collision_polygon_points(0, 0, cuadro)
			if es_agua or y == FILA_CAMINO or y == FILA_CAMINO + 1:
				var terrain := TERRAIN_AGUA if es_agua else TERRAIN_CAMINO
				var mascara := x + (y % 2) * 8
				datos.terrain_set = 0
				datos.terrain = terrain
				for bit in LADOS:
					if mascara & bit:
						datos.set_terrain_peering_bit(LADOS[bit], terrain)
	ResourceSaver.save(ts, TILESET)


func _crear_animaciones_diana() -> void:
	var hoja: Texture2D = load("res://assets/sprites/temporal/diana.png")
	var cuadros := SpriteFrames.new()
	cuadros.remove_animation("default")
	for fila in 3:
		var lado: String = ["abajo", "arriba", "lado"][fila]
		var quieta := "quieta_" + lado
		var caminar := "caminar_" + lado
		cuadros.add_animation(quieta)
		cuadros.add_animation(caminar)
		cuadros.set_animation_speed(caminar, 8.0)
		for col in 4:
			var recorte := AtlasTexture.new()
			recorte.atlas = hoja
			recorte.region = Rect2(col * 16, fila * 24, 16, 24)
			cuadros.add_frame(caminar, recorte)
			if col == 0:
				cuadros.add_frame(quieta, recorte)
	ResourceSaver.save(cuadros, DIANA)
