extends GutTest
## El mapa del letrero (data/mapa_mundo.json) tiene que decir la verdad: cada
## ruta abierta es una puerta de verdad en los dos sentidos, y cada salida entre
## zonas que existe en los mapas aparece en el letrero. Si alguien agrega una
## zona o un camino nuevo y no lo pone en el mapa, esta prueba lo avisa.

const DATOS := "res://data/mapa_mundo.json"
const CARPETA := "res://scenes/world/"
## Escenas de esa carpeta que no son zonas del mundo (casa_abuela es un interior).
const NO_SON_ZONAS := ["puerta.tscn", "campo.tscn", "lluvia.tscn", "casa_abuela.tscn"]

var datos: Dictionary


func before_all() -> void:
	datos = JSON.parse_string(FileAccess.get_file_as_string(DATOS))


## Zonas a las que lleva alguna puerta del mapa [param ruta] (sin contar interiores).
func _salidas(ruta: String) -> Array:
	var mapa: Node = load(ruta).instantiate()
	var destinos := []
	for puerta in mapa.find_children("*", "Area2D", true, false):
		var destino = puerta.get("mapa_destino")
		if destino is String and destino.get_base_dir() + "/" == CARPETA and not destino.get_file() in NO_SON_ZONAS:
			destinos.append(destino)
	mapa.free()
	return destinos


func _mapa_de(id: String) -> String:
	for z in datos["zonas"]:
		if z["id"] == id:
			return z["mapa"]
	return ""


func test_cada_zona_abierta_tiene_su_mapa() -> void:
	for z in datos["zonas"]:
		if z.get("cerrada", false):
			continue
		assert_true(ResourceLoader.exists(z["mapa"]), "%s: no existe %s" % [z["id"], z["mapa"]])


func test_no_hay_dos_zonas_en_la_misma_celda() -> void:
	var vistas := {}
	for z in datos["zonas"]:
		var celda := Vector2i(z["celda"][0], z["celda"][1])
		assert_false(vistas.has(celda), "%s y %s en la misma celda" % [z["id"], vistas.get(celda)])
		vistas[celda] = z["id"]


func test_cada_ruta_abierta_es_una_puerta_en_los_dos_sentidos() -> void:
	for r in datos["rutas"]:
		if r.get("cerrada", false):
			continue
		var a := _mapa_de(r["de"])
		var b := _mapa_de(r["a"])
		assert_has(_salidas(a), b, "%s no tiene puerta a %s" % [r["de"], r["a"]])
		assert_has(_salidas(b), a, "%s no tiene puerta a %s" % [r["a"], r["de"]])


func test_no_falta_ninguna_zona_ni_ninguna_ruta() -> void:
	var en_el_letrero := {}
	for r in datos["rutas"]:
		if not r.get("cerrada", false):
			en_el_letrero[[_mapa_de(r["de"]), _mapa_de(r["a"])]] = true
			en_el_letrero[[_mapa_de(r["a"]), _mapa_de(r["de"])]] = true
	var zonas := []
	for z in datos["zonas"]:
		zonas.append(z["mapa"])
	for archivo in ResourceLoader.list_directory(CARPETA):
		if not archivo.ends_with(".tscn") or archivo in NO_SON_ZONAS:
			continue
		var ruta: String = CARPETA + archivo
		assert_has(zonas, ruta, "%s no está en el mapa del letrero" % archivo)
		for destino in _salidas(ruta):
			assert_true(en_el_letrero.has([ruta, destino]), "falta la ruta %s -> %s" % [archivo, destino.get_file()])
