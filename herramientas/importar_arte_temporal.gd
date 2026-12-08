extends SceneTree
## Arma en Godot los recursos del arte temporal:
##   - el TileSet de la finca, con colisiones y terrains (autotile) para el agua y el camino
##   - las animaciones de Diana (SpriteFrames): caminar, quieta (respira) y trabajar
##
## Uso, después de generar las imágenes con arte_temporal.py:
##   cd granja-viva
##   godot --headless --import
##   godot --headless -s ../herramientas/importar_arte_temporal.gd

const TILESET := "res://assets/tiles/temporal/finca_temporal.tres"
const DIANA := "res://assets/sprites/temporal/diana_frames.tres"
const LADOS_DIANA: Array[String] = ["abajo", "arriba", "lado"]
## Filas de diana_acciones.png, de a tres (abajo, arriba, lado). Ver arte_temporal.py.
const ACCIONES_DIANA: Array[String] = ["azadon", "hacha", "pico", "regar", "agacharse"]
## Cuadros por segundo y cuántos cuadros tiene cada acción (si no está, 16 y 4).
const VELOCIDAD_ACCION := {"agacharse": 12.0}
const CUADROS_ACCION := {"agacharse": 3}
## Duración relativa de cada cuadro. Los golpes se toman su tiempo arriba
## (anticipación), caen rápido y se quedan un momento abajo (remate); suman lo
## mismo que antes (4 cuadros a 16 por segundo = 0,25 s).
const DURACION_CUADROS := {
	"azadon": [1.7, 0.6, 1.1, 0.6],
	"hacha": [1.7, 0.6, 1.1, 0.6],
	"pico": [1.7, 0.6, 1.1, 0.6],
}

## Coordenadas en el atlas (ver atlas_tiles() en arte_temporal.py)
const SOLIDOS: Array[Vector2i] = [
	Vector2i(7, 0),  # roca
	Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),  # cercas de guadua
	Vector2i(3, 1),  # arbusto
	Vector2i(5, 1), Vector2i(6, 1), Vector2i(0, 6),  # paredes y muros interiores
	# (2, 6) maleza no estorba al caminar; (3, 6) camino de piedra es suelo
]
const FILA_AGUA := 2
const FILA_CAMINO := 4
const FILA_CERCA := 7
## Fila 9: pasto variado (margaritas, trébol, piedritas, pasto alto...). Se ara como el pasto.
const FILA_PASTO_VARIADO := 9
const FILAS_ATLAS := 10
const TERRAIN_CAMINO := 0
const TERRAIN_AGUA := 1
const TERRAIN_CERCA := 2
## Tiles de suelo donde se puede arar (además de todo el camino de tierra).
const ARABLES: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),  # pastos
	Vector2i(3, 0), Vector2i(4, 0),  # pasto con flores
]
## Datos propios de cada tile que el código puede leer con get_custom_data().
const DATO_ARABLE := "arable"
## Agua donde se llena la regadera (la quebrada).
const DATO_AGUA := "agua"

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
	ts.add_terrain(0)
	ts.set_terrain_name(0, TERRAIN_CERCA, "Cerca")
	ts.set_terrain_color(0, TERRAIN_CERCA, Color(0.6, 0.45, 0.25))

	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, DATO_ARABLE)
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, DATO_AGUA)
	ts.set_custom_data_layer_type(1, TYPE_BOOL)

	var fuente := TileSetAtlasSource.new()
	fuente.texture = load("res://assets/tiles/temporal/finca_temporal.png")
	fuente.texture_region_size = Vector2i(16, 16)
	ts.add_source(fuente, 0)

	var cuadro := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for y in FILAS_ATLAS:
		for x in 8:
			var coords := Vector2i(x, y)
			fuente.create_tile(coords)
			var datos := fuente.get_tile_data(coords, 0)
			var es_agua := y == FILA_AGUA or y == FILA_AGUA + 1
			var es_camino := y == FILA_CAMINO or y == FILA_CAMINO + 1
			var es_cerca := y == FILA_CERCA or y == FILA_CERCA + 1
			if coords in SOLIDOS or es_agua or es_cerca:
				datos.add_collision_polygon(0)
				datos.set_collision_polygon_points(0, 0, cuadro)
			datos.set_custom_data(DATO_ARABLE, coords in ARABLES or es_camino or y == FILA_PASTO_VARIADO)
			datos.set_custom_data(DATO_AGUA, es_agua)
			if es_agua or es_camino or es_cerca:
				var terrain := TERRAIN_AGUA if es_agua else (TERRAIN_CAMINO if es_camino else TERRAIN_CERCA)
				var mascara := x + (y - (FILA_AGUA if es_agua else (FILA_CAMINO if es_camino else FILA_CERCA))) * 8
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
		var lado: String = LADOS_DIANA[fila]
		var quieta := "quieta_" + lado
		var caminar := "caminar_" + lado
		cuadros.add_animation(quieta)
		cuadros.add_animation(caminar)
		cuadros.set_animation_speed(caminar, 8.0)
		# Quieta: respira (1,5 s arriba y 0,75 s con el cuerpo 1 px abajo) y de vez en
		# cuando parpadea (columna 5, un instante).
		cuadros.set_animation_speed(quieta, 2.0)
		var quieta_0 := _recorte(hoja, Rect2(0, fila * 24, 16, 24))
		var respira := _recorte(hoja, Rect2(4 * 16, fila * 24, 16, 24))
		var parpadeo := _recorte(hoja, Rect2(5 * 16, fila * 24, 16, 24))
		for col in 4:
			cuadros.add_frame(caminar, _recorte(hoja, Rect2(col * 16, fila * 24, 16, 24)))
		cuadros.add_frame(quieta, quieta_0, 3.0)
		cuadros.add_frame(quieta, respira, 1.5)
		cuadros.add_frame(quieta, quieta_0, 1.6)
		cuadros.add_frame(quieta, parpadeo, 0.3)
		cuadros.add_frame(quieta, quieta_0, 1.4)
		cuadros.add_frame(quieta, respira, 1.5)
	_crear_acciones_diana(cuadros)
	_crear_herida_diana(cuadros)
	ResourceSaver.save(cuadros, DIANA)


## Diana trabajando (diana_acciones.png, cuadros de 32x32): golpe con azadón,
## hacha y pico, regar y agacharse, cada una en las tres direcciones. No se
## repiten: al terminar, jugador.gd vuelve a quieta o a caminar.
func _crear_acciones_diana(cuadros: SpriteFrames) -> void:
	var hoja: Texture2D = load("res://assets/sprites/temporal/diana_acciones.png")
	for a in ACCIONES_DIANA.size():
		var accion: String = ACCIONES_DIANA[a]
		for l in 3:
			var nombre := accion + "_" + LADOS_DIANA[l]
			cuadros.add_animation(nombre)
			cuadros.set_animation_loop(nombre, false)
			cuadros.set_animation_speed(nombre, VELOCIDAD_ACCION.get(accion, 16.0))
			var duraciones: Array = DURACION_CUADROS.get(accion, [1.0, 1.0, 1.0, 1.0])
			for col in CUADROS_ACCION.get(accion, 4):
				cuadros.add_frame(nombre, _recorte(hoja, Rect2(col * 32, (a * 3 + l) * 32, 32, 32)), duraciones[col])


## Diana herida y desmayada (diana_herida.png, 7 cuadros de 32x32): "herida"
## (cuadros 0 a 2) y "desmayo" (3 a 6, se queda en el último). No se repiten. Las
## dos miran hacia abajo; también están con sufijo de lado (_abajo, _arriba,
## _lado) por si el código las pide así.
func _crear_herida_diana(cuadros: SpriteFrames) -> void:
	var hoja: Texture2D = load("res://assets/sprites/temporal/diana_herida.png")
	var partes := {"herida": [[0, 1.0], [1, 1.4], [2, 1.0]], "desmayo": [[3, 1.4], [4, 1.2], [5, 0.7], [6, 1.0]]}
	var velocidad := {"herida": 10.0, "desmayo": 6.0}
	for base: String in partes:
		for sufijo: String in ["", "_abajo", "_arriba", "_lado"]:
			var nombre := base + sufijo
			cuadros.add_animation(nombre)
			cuadros.set_animation_loop(nombre, false)
			cuadros.set_animation_speed(nombre, velocidad[base])
			for parte: Array in partes[base]:
				cuadros.add_frame(nombre, _recorte(hoja, Rect2(int(parte[0]) * 32, 0, 32, 32)), float(parte[1]))


func _recorte(hoja: Texture2D, region: Rect2) -> AtlasTexture:
	var recorte := AtlasTexture.new()
	recorte.atlas = hoja
	recorte.region = region
	return recorte
