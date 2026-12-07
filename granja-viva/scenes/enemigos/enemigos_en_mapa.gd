class_name EnemigosEnMapa
extends Node2D
## Pone en un mapa los bichos que tocan ahí y atiende los golpes de Diana contra
## ellos. Main agrega uno a cada mapa que carga (como GenteEnMapa).
##
## Solo hace algo con Partida.enemigos_activos: así las pruebas que juegan solas
## no se topan con enjambres ni ratas.

## Radio (px) alrededor de la casilla de enfrente en que un golpe alcanza a un bicho.
const ALCANCE_GOLPE := 14.0
## Custom data del TileSet que marca el agua (igual que MapaFinca.DATO_AGUA).
const DATO_AGUA := "agua"
const VECINAS: Array[Vector2i] = [Vector2i.ZERO, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## Escena del mapa donde está.
var ruta_mapa := ""


func _ready() -> void:
	y_sort_enabled = true
	if not Partida.enemigos_activos:
		return
	EventBus.accion_en_celda.connect(_al_pedir_accion)


## Pone un bicho en este mapa.
func agregar(datos: EnemigoData, posicion: Vector2) -> Enemigo:
	var bicho := Enemigo.crear(datos, posicion)
	add_child(bicho)
	return bicho


func enemigos() -> Array[Enemigo]:
	var lista: Array[Enemigo] = []
	for hijo in get_children():
		if hijo is Enemigo and not hijo.is_queued_for_deletion():
			lista.append(hijo)
	return lista


## Diana está en el agua o pegada a la orilla: su casilla o una vecina tiene el
## custom data "agua" en alguna capa del mapa. El agua no se puede pisar (tiene
## colisión), así que basta con llegar a la orilla. [param nodo] es el mapa o
## cualquier cosa dentro de él.
static func hay_agua_cerca(nodo: Node, posicion: Vector2) -> bool:
	var mapa := nodo
	while mapa and not _tiene_capas(mapa):
		mapa = mapa.get_parent()
	if mapa == null:
		return false
	for capa in mapa.get_children():
		if not capa is TileMapLayer or capa.tile_set == null:
			continue
		var tiles: TileMapLayer = capa
		if tiles.tile_set.get_custom_data_layer_by_name(DATO_AGUA) == -1:
			continue
		var celda := tiles.local_to_map(tiles.to_local(posicion + Jugador.PIES))
		for paso in VECINAS:
			var datos := tiles.get_cell_tile_data(celda + paso)
			if datos and datos.get_custom_data(DATO_AGUA):
				return true
	return false


static func _tiene_capas(nodo: Node) -> bool:
	for hijo in nodo.get_children():
		if hijo is TileMapLayer:
			return true
	return false


## Diana usa lo que tiene en la mano: si es una herramienta y hay un bicho en la
## casilla de enfrente, le pega.
func _al_pedir_accion(celda: Vector2i, accion: StringName) -> void:
	if accion != &"usar":
		return
	var item := Partida.item_en_mano()
	if item == null or item.tipo != ItemData.Tipo.HERRAMIENTA:
		return
	var centro := Vector2(celda * 16) + Vector2(8, 8)
	for bicho in enemigos():
		if bicho.alcanza(centro, ALCANCE_GOLPE) and bicho.golpear(item) and bicho.ahuyentado:
			EventBus.mensaje.emit("%s salió corriendo." % bicho.datos.nombre)
