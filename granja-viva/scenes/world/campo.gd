class_name Campo
extends Node2D
## La tierra de cultivo de la finca. Dibuja lo que guarda Partida.cultivos y
## convierte las acciones de Diana sobre una casilla en arar, regar, sembrar o cosechar.

const ARADA := Vector2i(5, 0)
const MOJADA := Vector2i(6, 0)
const TAMANO_TILE := 16

## Zona donde se puede arar, en casillas (columna, fila, ancho, alto).
@export var area_cultivable := Rect2i(20, 4, 11, 5)

var _plantas := {}  # Vector2i -> Sprite2D

@onready var _labranza: TileMapLayer = $Labranza
@onready var _nodo_plantas: Node2D = $Plantas
@onready var _cursor: Sprite2D = $Cursor


func _ready() -> void:
	Partida.cultivos.cambio.connect(_dibujar_celda)
	EventBus.accion_en_celda.connect(_al_pedir_accion)
	for celda in Partida.cultivos.celdas():
		_dibujar_celda(celda)


func _process(_delta: float) -> void:
	_cursor.visible = false
	var jugador := get_tree().get_first_node_in_group("jugador") as Jugador
	var item := Partida.item_en_mano()
	if jugador == null or item == null:
		return
	var celda := jugador.celda_objetivo()
	if area_cultivable.has_point(celda):
		_cursor.position = Vector2(celda * TAMANO_TILE)
		_cursor.visible = true


func _al_pedir_accion(celda: Vector2i, accion: StringName) -> void:
	if not area_cultivable.has_point(celda):
		return
	var tierra := Partida.cultivos

	# Lo que está listo se cosecha con cualquier acción, sin importar qué haya en la mano.
	if tierra.esta_lista(celda):
		var cultivo := tierra.cosechar(celda)
		Partida.inventario.agregar(cultivo.producto, cultivo.cantidad_cosecha)
		EventBus.mensaje.emit("+%d %s" % [cultivo.cantidad_cosecha, Partida.item(cultivo.producto).nombre])
		return

	if accion != &"usar":
		return
	var item := Partida.item_en_mano()
	if item == null:
		return
	match item.tipo:
		ItemData.Tipo.HERRAMIENTA:
			_usar_herramienta(item, celda)
		ItemData.Tipo.SEMILLA:
			var parcela := tierra.parcela(celda)
			if parcela and parcela.cultivo == null and Partida.inventario.quitar(item.id):
				tierra.sembrar(celda, item.cultivo)


func _usar_herramienta(item: ItemData, celda: Vector2i) -> void:
	var tierra := Partida.cultivos
	match item.herramienta:
		ItemData.Herramienta.AZADON:
			if not tierra.esta_arada(celda) and _gastar_energia(item):
				tierra.arar(celda)
		ItemData.Herramienta.REGADERA:
			var parcela := tierra.parcela(celda)
			if parcela and not parcela.mojada and _gastar_energia(item):
				tierra.regar(celda)


func _gastar_energia(item: ItemData) -> bool:
	if Partida.energia.gastar(item.energia_por_uso):
		return true
	EventBus.mensaje.emit("Diana está muy cansada. Mejor ir a dormir.")
	return false


func _dibujar_celda(celda: Vector2i) -> void:
	var parcela := Partida.cultivos.parcela(celda)
	if parcela == null:
		_labranza.erase_cell(celda)
	else:
		_labranza.set_cell(celda, 0, MOJADA if parcela.mojada else ARADA)

	var sprite: Sprite2D = _plantas.get(celda)
	if parcela == null or parcela.cultivo == null:
		if sprite:
			sprite.queue_free()
			_plantas.erase(celda)
		return
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.centered = false
		sprite.region_enabled = true
		sprite.offset = Vector2(-8, -30)
		sprite.position = Vector2(celda * TAMANO_TILE) + Vector2(8, 15)
		_nodo_plantas.add_child(sprite)
		_plantas[celda] = sprite
	var etapa := parcela.cultivo.etapa_para(parcela.dias)
	sprite.texture = parcela.cultivo.etapas
	sprite.region_rect = Rect2(etapa * 16, parcela.cultivo.fila_en_hoja * 32, 16, 32)
