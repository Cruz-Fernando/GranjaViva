extends Node2D
## Escena raíz del juego: tiene el mapa actual y al jugador.
##
## El jugador vive aquí y no dentro de cada mapa, así no se pierde al cambiar
## de mapa (más adelante tampoco se perderán su inventario ni su energía).

## Mapa con el que empieza el juego.
@export_file("*.tscn") var mapa_inicial: String = "res://scenes/world/finca.tscn"
## Punto de llegada del jugador en el mapa inicial.
@export var llegada_inicial: String = "Inicio"

@onready var _mundo: Node2D = $Mundo
@onready var _jugador: Jugador = $Jugador


func _ready() -> void:
	EventBus.cambio_de_mapa_pedido.connect(_al_pedir_cambio_de_mapa)
	# Solo la partida de verdad lee y escribe el guardado; las pruebas que
	# instancian esta escena dentro de otra no lo tocan. Se carga antes del
	# mapa para que la finca se arme como Diana la dejó.
	var cargada := get_tree().current_scene == self and SaveManager.empezar()
	# Los bichos (enjambres, culebras, ratas, zorro) solo en la partida de verdad.
	if get_tree().current_scene == self:
		Partida.activar_enemigos()
	_cargar_mapa(mapa_inicial, llegada_inicial)
	if cargada:
		EventBus.mensaje.emit("Partida cargada: %s" % TimeManager.fecha.texto())


func _al_pedir_cambio_de_mapa(ruta: String, llegada: String) -> void:
	if not ResourceLoader.exists(ruta):
		EventBus.mensaje.emit("Este camino todavía no lleva a ninguna parte.")
		return
	# La señal llega en plena física (el jugador pisó un Area2D) y en ese momento
	# Godot no deja borrar nodos de física. call_deferred lo deja para el final del frame.
	_cargar_mapa.call_deferred(ruta, llegada)


func _cargar_mapa(ruta: String, llegada: String) -> void:
	for mapa_viejo in _mundo.get_children():
		mapa_viejo.queue_free()

	var mapa: Node = load(ruta).instantiate()
	_mundo.add_child(mapa)

	# Los vecinos que según su horario están en este mapa
	var gente := GenteEnMapa.new()
	gente.name = "Gente"
	gente.ruta_mapa = ruta
	mapa.add_child(gente)

	# Los bichos de este mapa (solo con Partida.enemigos_activos)
	var enemigos := EnemigosEnMapa.new()
	enemigos.name = "Enemigos"
	enemigos.ruta_mapa = ruta
	mapa.add_child(enemigos)

	# Lo que no cupo en la mochila y quedó en el suelo de este mapa
	var caidos := CaidosEnMapa.new()
	caidos.name = "Caidos"
	caidos.ruta_mapa = ruta
	mapa.add_child(caidos)

	var punto := mapa.get_node_or_null("Llegadas/" + llegada) as Marker2D
	if punto:
		_jugador.global_position = punto.global_position
	else:
		push_warning("El mapa %s no tiene el punto de llegada '%s'" % [ruta, llegada])

	_ajustar_camara(mapa)
	EventBus.mapa_cargado.emit(ruta)


## Pone los límites de la cámara en los bordes del mapa para que no muestre el vacío.
## Si el mapa cabe entero en pantalla (como el interior de la casa), lo deja centrado y quieto.
func _ajustar_camara(mapa: Node) -> void:
	var camara: Camera2D = _jugador.get_node("Camera2D")
	var suelo := mapa.get_node_or_null("Suelo") as TileMapLayer
	if suelo == null:
		return
	var celdas := suelo.get_used_rect()
	var tile := Vector2(suelo.tile_set.tile_size)
	var area := Rect2(Vector2(celdas.position) * tile, Vector2(celdas.size) * tile)

	var pantalla := get_viewport_rect().size
	if area.size.x < pantalla.x:
		area = area.grow_individual((pantalla.x - area.size.x) / 2, 0, (pantalla.x - area.size.x) / 2, 0)
	if area.size.y < pantalla.y:
		area = area.grow_individual(0, (pantalla.y - area.size.y) / 2, 0, (pantalla.y - area.size.y) / 2)

	camara.limit_left = roundi(area.position.x)
	camara.limit_top = roundi(area.position.y)
	camara.limit_right = roundi(area.end.x)
	camara.limit_bottom = roundi(area.end.y)
