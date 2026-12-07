extends SceneTree
## Vuelca a JSON lo que se dibuja en un mapa, para componer una captura en Python
## sin abrir ventana (headless no dibuja). Lo usa herramientas/capturas/capturar.py.
##
## Uso (desde granja-viva/):
##   godot --headless -s ../herramientas/capturas/volcar_escena.gd -- <mapa.tscn> <llegada> <minuto> <salida.json>

var _main: Node
var _salida: String
var _cuadros := 0
var _minuto := 600
var _ruta := ""
var _llegada := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var ruta: String = args[0]
	var llegada: String = args[1]
	_minuto = int(args[2])
	_salida = args[3]
	_ruta = ruta
	_llegada = llegada
	process_frame.connect(_al_cuadro)


## Se carga en el primer cuadro: en _init todavía no están los autoloads.
func _cargar() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.set("mapa_inicial", _ruta)
	_main.set("llegada_inicial", _llegada)
	root.add_child(_main)


func _al_cuadro() -> void:
	_cuadros += 1
	if _cuadros == 1:
		_cargar()
		return
	if _cuadros == 2:
		var tm: Node = root.get_node("TimeManager")
		tm.set("corriendo", false)
		tm.set("minuto_del_dia", _minuto)
		tm.emit_signal("hora_cambiada", _minuto)
	if _cuadros > 600:
		push_error("No se pudo volcar la escena")
		quit(1)
		return
	if _cuadros < 30:
		return
	var items: Array = []
	_recorrer(_main, [], 0, items)
	var jugador: Node2D = _main.get_node("Jugador")
	# El color de la hora sin esperar el tween de LuzDelDia
	var luz_color: Color = (load("res://scenes/world/luz_del_dia.gd") as Script).call("color_para", _minuto)
	var camara: Camera2D = jugador.get_node("Camera2D")
	var datos := {
		"items": items,
		"centro": [jugador.global_position.x, jugador.global_position.y - 8],
		"limites": [camara.limit_left, camara.limit_top, camara.limit_right, camara.limit_bottom],
		"luz": [luz_color.r, luz_color.g, luz_color.b],
	}
	var f := FileAccess.open(_salida, FileAccess.WRITE)
	f.store_string(JSON.stringify(datos))
	f.close()
	quit()


func _recorrer(nodo: Node, camino: Array, z: int, items: Array) -> void:
	if nodo is CanvasLayer:
		return
	if nodo is CanvasItem and not (nodo as CanvasItem).visible:
		return
	if nodo is CanvasItem:
		var ci := nodo as CanvasItem
		z = (z + ci.z_index) if ci.z_as_relative else ci.z_index
	var mod := Color.WHITE
	if nodo is CanvasItem:
		var n: Node = nodo
		while n is CanvasItem:
			mod *= (n as CanvasItem).modulate
			n = n.get_parent()
		mod *= (nodo as CanvasItem).self_modulate
	if nodo is TileMapLayer:
		_volcar_capa(nodo, camino, z, mod, items)
	elif nodo is Sprite2D:
		_volcar_sprite(nodo, camino, z, mod, items)
	elif nodo is AnimatedSprite2D:
		_volcar_animado(nodo, camino, z, mod, items)
	var y_sort: bool = nodo is Node2D and (nodo as Node2D).y_sort_enabled
	var i := 0
	for hijo in nodo.get_children():
		var clave: Array = [0.0, i]
		if y_sort and hijo is Node2D:
			clave = [(hijo as Node2D).global_position.y, i]
		_recorrer(hijo, camino + [clave], z, items)
		i += 1


func _textura(tex: Texture2D, region: Rect2) -> Dictionary:
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		var r := at.region
		if region.size == Vector2.ZERO:
			region = r
		else:
			region.position += r.position
		return _textura(at.atlas, region)
	if tex == null or tex.resource_path == "":
		return {}
	if region.size == Vector2.ZERO:
		region = Rect2(Vector2.ZERO, tex.get_size())
	return {"tex": ProjectSettings.globalize_path(tex.resource_path), "src": [region.position.x, region.position.y, region.size.x, region.size.y]}


func _agregar(items: Array, t: Dictionary, x: float, y: float, escala: Vector2, flip_h: bool, flip_v: bool, mod: Color, camino: Array, z: int) -> void:
	if t.is_empty():
		return
	t["pos"] = [x, y]
	t["escala"] = [escala.x, escala.y]
	t["flip"] = [flip_h, flip_v]
	t["mod"] = [mod.r, mod.g, mod.b, mod.a]
	t["orden"] = [z, camino]
	items.append(t)


func _volcar_sprite(s: Sprite2D, camino: Array, z: int, mod: Color, items: Array) -> void:
	if s.texture == null:
		return
	var region := Rect2()
	var tam := s.texture.get_size()
	if s.region_enabled:
		region = s.region_rect
		tam = region.size
	if s.hframes > 1 or s.vframes > 1:
		var base_tam := tam if s.region_enabled else s.texture.get_size()
		var cuadro := Vector2(base_tam.x / s.hframes, base_tam.y / s.vframes)
		var origen := region.position if s.region_enabled else Vector2.ZERO
		region = Rect2(origen + Vector2(s.frame % s.hframes, s.frame / s.hframes) * cuadro, cuadro)
		tam = cuadro
	var esc := s.global_scale
	var esquina := s.offset - (tam / 2.0 if s.centered else Vector2.ZERO)
	var pos := s.global_position + esquina * esc
	if esc.x < 0:
		pos.x -= tam.x * absf(esc.x)
	_agregar(items, _textura(s.texture, region), pos.x, pos.y, esc.abs(), s.flip_h != (esc.x < 0), s.flip_v, mod, camino, z)


func _volcar_animado(s: AnimatedSprite2D, camino: Array, z: int, mod: Color, items: Array) -> void:
	if s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
		return
	var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame)
	if tex == null:
		return
	var tam := tex.get_size()
	var esquina := s.offset - (tam / 2.0 if s.centered else Vector2.ZERO)
	var pos := s.global_position + esquina * s.global_scale
	_agregar(items, _textura(tex, Rect2()), pos.x, pos.y, s.global_scale, s.flip_h, s.flip_v, mod, camino, z)


func _volcar_capa(capa: TileMapLayer, camino: Array, z: int, mod: Color, items: Array) -> void:
	if capa.tile_set == null:
		return
	var i := 0
	for celda in capa.get_used_cells():
		var fuente := capa.tile_set.get_source(capa.get_cell_source_id(celda)) as TileSetAtlasSource
		if fuente == null:
			continue
		var coords := capa.get_cell_atlas_coords(celda)
		var region := fuente.get_tile_texture_region(coords)
		var datos := capa.get_cell_tile_data(celda)
		var centro := capa.to_global(capa.map_to_local(celda))
		var pos := centro - Vector2(region.size) / 2.0
		if datos:
			pos -= Vector2(datos.texture_origin)
		var clave: Array = [0.0, i]
		if capa.y_sort_enabled:
			clave = [centro.y + (datos.y_sort_origin if datos else 0), i]
		var t := {"tex": ProjectSettings.globalize_path(fuente.texture.resource_path), "src": [region.position.x, region.position.y, region.size.x, region.size.y]}
		var zc := z + (datos.z_index if datos else 0)
		_agregar(items, t, pos.x, pos.y, Vector2.ONE, false, false, mod, camino + [clave], zc)
		i += 1
