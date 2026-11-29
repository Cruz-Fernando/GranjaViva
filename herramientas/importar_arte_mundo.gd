extends SceneTree
## Arma el TileSet de los mapas del mundo (vereda, pueblo, río) con colisiones
## y el terrain "Empedrado" para pintar calles con autotile.
##
## Uso, después de generar las imágenes con arte_mundo.py:
##   cd granja-viva
##   godot --headless --import
##   godot --headless -s ../herramientas/importar_arte_mundo.gd

const TILESET := "res://assets/tiles/temporal/mundo_temporal.tres"

## Coordenadas en el atlas (ver atlas_mundo() en arte_mundo.py)
const SOLIDOS: Array[Vector2i] = [
	Vector2i(3, 2),  # pirca
	Vector2i(4, 2),  # piedras en el agua
	Vector2i(6, 2),  # derrumbe
	Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3),  # paredes
	Vector2i(0, 4), Vector2i(2, 4),  # barandas del puente
	Vector2i(0, 5),  # roca de la cueva
	Vector2i(4, 5), Vector2i(6, 5),  # barandas del puente colgante
]
const FILAS := 6
## Tiles por fila cuando la fila no está llena.
const TILES_EN_FILA := {4: 3, 5: 7}
const TERRAIN_EMPEDRADO := 0

## Bits de la máscara del arte: N=1, E=2, S=4, O=8 (vecino del mismo terrain)
const LADOS := {
	1: TileSet.CELL_NEIGHBOR_TOP_SIDE,
	2: TileSet.CELL_NEIGHBOR_RIGHT_SIDE,
	4: TileSet.CELL_NEIGHBOR_BOTTOM_SIDE,
	8: TileSet.CELL_NEIGHBOR_LEFT_SIDE,
}


func _init() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_SIDES)
	ts.add_terrain(0)
	ts.set_terrain_name(0, TERRAIN_EMPEDRADO, "Empedrado")
	ts.set_terrain_color(0, TERRAIN_EMPEDRADO, Color(0.6, 0.58, 0.55))

	var fuente := TileSetAtlasSource.new()
	fuente.texture = load("res://assets/tiles/temporal/mundo_temporal.png")
	fuente.texture_region_size = Vector2i(16, 16)
	ts.add_source(fuente, 0)

	var cuadro := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for y in FILAS:
		var en_fila: int = TILES_EN_FILA.get(y, 8)
		for x in en_fila:
			var coords := Vector2i(x, y)
			fuente.create_tile(coords)
			var datos := fuente.get_tile_data(coords, 0)
			if coords in SOLIDOS:
				datos.add_collision_polygon(0)
				datos.set_collision_polygon_points(0, 0, cuadro)
			if y < 2:
				var mascara := x + y * 8
				datos.terrain_set = 0
				datos.terrain = TERRAIN_EMPEDRADO
				for bit in LADOS:
					if mascara & bit:
						datos.set_terrain_peering_bit(LADOS[bit], TERRAIN_EMPEDRADO)
	ResourceSaver.save(ts, TILESET)
	print("TileSet del mundo listo")
	quit()
