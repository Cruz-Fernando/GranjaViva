extends GutTest
## Revisa que los mapas estén bien conectados: cada puerta o salida lleva a un
## mapa que existe y a un punto de llegada que ese mapa sí tiene.

const MAPAS := [
	"res://scenes/world/finca.tscn",
	"res://scenes/world/casa_abuela.tscn",
	"res://scenes/world/vereda.tscn",
	"res://scenes/world/pueblo.tscn",
	"res://scenes/world/rio.tscn",
	"res://scenes/world/interiores/tienda_aurelio.tscn",
	"res://scenes/world/interiores/panaderia_mogolla.tscn",
	"res://scenes/world/interiores/casa_comunal.tscn",
	"res://scenes/world/interiores/casa_ines.tscn",
	"res://scenes/world/interiores/casa_lucia.tscn",
	"res://scenes/world/interiores/casa_julian.tscn",
	"res://scenes/world/interiores/iglesia.tscn",
	"res://scenes/world/interiores/puesto_salud.tscn",
]


func _puertas(nodo: Node, encontradas: Array[Puerta] = []) -> Array[Puerta]:
	if nodo is Puerta:
		encontradas.append(nodo)
	for hijo in nodo.get_children():
		_puertas(hijo, encontradas)
	return encontradas


func test_cada_mapa_carga_y_tiene_suelo() -> void:
	for ruta in MAPAS:
		var mapa: Node = load(ruta).instantiate()
		assert_not_null(mapa.get_node_or_null("Suelo"), ruta + " sin capa Suelo")
		assert_not_null(mapa.get_node_or_null("Llegadas"), ruta + " sin Llegadas")
		mapa.free()


func test_cada_puerta_lleva_a_una_llegada_que_existe() -> void:
	for ruta in MAPAS:
		var mapa: Node = load(ruta).instantiate()
		for puerta in _puertas(mapa):
			assert_true(ResourceLoader.exists(puerta.mapa_destino),
				"%s: la puerta %s lleva a %s, que no existe" % [ruta, puerta.name, puerta.mapa_destino])
			if not ResourceLoader.exists(puerta.mapa_destino):
				continue
			var destino: Node = load(puerta.mapa_destino).instantiate()
			assert_not_null(destino.get_node_or_null("Llegadas/" + puerta.punto_llegada),
				"%s: %s no tiene la llegada '%s'" % [ruta, puerta.mapa_destino, puerta.punto_llegada])
			destino.free()
		mapa.free()


func test_las_llegadas_no_caen_encima_de_una_salida() -> void:
	# Si Diana aparece dentro de una puerta, la puerta la devuelve de una vez.
	for ruta in MAPAS:
		var mapa: Node2D = load(ruta).instantiate()
		var llegadas := mapa.get_node("Llegadas")
		for puerta in _puertas(mapa):
			var forma := puerta.get_node("CollisionShape2D") as CollisionShape2D
			var caja := (forma.shape as RectangleShape2D).get_rect()
			caja.position += _posicion_en_mapa(puerta, mapa) + forma.position
			for llegada: Marker2D in llegadas.get_children():
				assert_false(caja.grow(4).has_point(llegada.position),
					"%s: la llegada %s cae dentro de %s" % [ruta, llegada.name, puerta.name])
		mapa.free()


func _posicion_en_mapa(nodo: Node2D, mapa: Node2D) -> Vector2:
	var total := Vector2.ZERO
	var actual: Node = nodo
	while actual != mapa:
		if actual is Node2D:
			total += actual.position
		actual = actual.get_parent()
	return total


func test_llegar_a_un_mapa_no_dispara_su_puerta_de_salida() -> void:
	# En la iglesia, Diana entra por (120, 160). La salida del puesto de salud está
	# justo ahí: al cambiar de mapa, la puerta nueva no debe devolverla al pueblo.
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_physics_frames(2)
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/interiores/iglesia.tscn", "Entrada")
	await wait_physics_frames(30)
	EventBus.cambio_de_mapa_pedido.emit("res://scenes/world/interiores/puesto_salud.tscn", "Entrada")
	await wait_physics_frames(30)
	assert_eq(main.get_node("Mundo").get_child(0).name, &"PuestoSalud")
