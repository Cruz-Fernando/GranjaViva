class_name Campo
extends Node2D
## La tierra de cultivo de la finca. Dibuja lo que guarda Partida.cultivos y,
## cuando MapaFinca se lo pide, ara, riega, siembra, cosecha o desara.
## También muestra el cursor sobre la casilla que Diana tiene enfrente.

# Tiles de la capa Labranza (atlas de la finca, fuente 0): la tierra arada de
# siempre para la fertilidad normal y los de la fila 6 para la rica y la cansada.
const ARADA := Vector2i(5, 0)
const MOJADA := Vector2i(6, 0)
const RICA := Vector2i(4, 6)
const RICA_MOJADA := Vector2i(5, 6)
const CANSADA := Vector2i(6, 6)
const CANSADA_MOJADA := Vector2i(7, 6)
const TAMANO_TILE := 16

var _plantas := {}  # Vector2i -> Sprite2D

@onready var _mapa: MapaFinca = get_parent()
@onready var _labranza: TileMapLayer = $Labranza
@onready var _nodo_plantas: Node2D = $Plantas
@onready var _cursor: Sprite2D = $Cursor


## El tile de una casilla arada según su banda de fertilidad (suelo vivo) y si
## está regada. La agotada se ve como la cansada.
static func tile_de(banda: SueloData.Banda, mojada: bool) -> Vector2i:
	match banda:
		SueloData.Banda.RICA:
			return RICA_MOJADA if mojada else RICA
		SueloData.Banda.CANSADA, SueloData.Banda.AGOTADA:
			return CANSADA_MOJADA if mojada else CANSADA
	return MOJADA if mojada else ARADA


func _ready() -> void:
	# El indicador de acción del HUD dice qué hace C en la casilla marcada.
	_cursor.add_to_group(IndicadorAccion.GRUPO_CURSOR)
	Partida.cultivos.cambio.connect(_dibujar_celda)
	for celda in Partida.cultivos.celdas():
		_dibujar_celda(celda)


func _process(_delta: float) -> void:
	_cursor.visible = false
	var jugador := get_tree().get_first_node_in_group("jugador") as Jugador
	var item := Partida.item_en_mano()
	if jugador == null or item == null or (item.tipo == ItemData.Tipo.PRODUCTO and item.abono <= 0):
		return
	var celda := jugador.celda_objetivo()
	if _mapa.contiene(celda):
		_cursor.position = Vector2(celda * TAMANO_TILE)
		_cursor.visible = true


## Si hay algo listo en la casilla lo cosecha y devuelve true. Cuánto da depende
## de la fertilidad de la casilla (suelo vivo).
func intentar_cosechar(celda: Vector2i) -> bool:
	if not Partida.cultivos.esta_lista(celda):
		return false
	var listo := Partida.cultivos.parcela(celda).cultivo
	var cantidad := Partida.cultivos.cantidad_de_cosecha(celda)
	if not Partida.cabe_o_cae(listo.producto, cantidad):
		EventBus.mensaje.emit("La mochila está llena.")
		return true
	var cultivo := Partida.cultivos.cosechar(celda)
	Partida.dar(cultivo.producto, cantidad)
	Efectos.recoger(self, to_global(Vector2(celda * TAMANO_TILE) + Vector2(8, 6)))
	EventBus.mensaje.emit("+%d %s" % [cantidad, Partida.item(cultivo.producto).nombre])
	return true


## Lo que dice Diana al mirar (E) una casilla arada sin nada sembrado. Devuelve
## false si no es una casilla así.
func mirar_tierra(celda: Vector2i) -> bool:
	var parcela := Partida.cultivos.parcela(celda)
	if parcela == null or parcela.cultivo != null:
		return false
	EventBus.mensaje.emit(SueloData.texto(Partida.cultivos.banda(celda)))
	return true


## Ara, riega o siembra según lo que Diana tenga en la mano. Devuelve true si hizo algo.
func intentar(celda: Vector2i, item: ItemData) -> bool:
	var tierra := Partida.cultivos
	var parcela := tierra.parcela(celda)
	match item.tipo:
		ItemData.Tipo.HERRAMIENTA:
			match item.herramienta:
				ItemData.Herramienta.AZADON:
					if _mapa.casilla_libre(celda) and _mapa.gastar_energia(item):
						return _con_jugo(tierra.arar(celda), celda, &"tierra")
				ItemData.Herramienta.HACHA, ItemData.Herramienta.MACHETE:
					var golpes := parcela.cultivo.golpes_para_tumbar(item.herramienta) if parcela and parcela.cultivo else 0
					if golpes > 0 and _mapa.gastar_energia(item):
						_golpear_mata(celda, golpes)
						return true
				ItemData.Herramienta.REGADERA:
					if parcela == null or parcela.mojada:
						return false
					# Primero el agua: con la regadera vacía no se cobra la energía.
					if Partida.regaderas.esta_vacia(item):
						Partida.gastar_agua(item)  # no gasta nada: avisa que está vacía
						return false
					if _mapa.gastar_energia(item) and Partida.gastar_agua(item):
						return _con_jugo(tierra.regar(celda), celda, &"gotas")
		ItemData.Tipo.PRODUCTO:
			# El compost: sube la fertilidad de la casilla arada, sin gastar energía.
			if item.abono > 0 and parcela:
				if tierra.abonar(celda, item.abono):
					Partida.inventario.quitar(item.id)
					Sonido.tocar(&"echar_compost")
					return _con_jugo(true, celda, &"compost")
				EventBus.mensaje.emit("Esta tierra ya está rica: no le cabe más compost.")
		ItemData.Tipo.SEMILLA:
			if parcela and parcela.cultivo == null:
				if tierra.falta_espacio(celda, item.cultivo):
					EventBus.mensaje.emit("El %s necesita su espacio." % item.cultivo.nombre.to_lower())
					return false
				if Partida.inventario.quitar(item.id):
					return _con_jugo(tierra.sembrar(celda, item.cultivo), celda, &"terrones")
				EventBus.mensaje.emit("Ya no quedan %s." % item.nombre.to_lower())
	return false


## Un hachazo o un machetazo a la mata (el plátano): con [param golpes] cae (los de
## su ficha para esa herramienta), la casilla queda arada y vacía y devuelve su
## hijo (el colino) para sembrarlo en otro lado.
func _golpear_mata(celda: Vector2i, golpes: int) -> void:
	var cultivo := Partida.cultivos.parcela(celda).cultivo
	Efectos.en_celda(self, celda, &"hojas")
	Sonido.tocar(&"machete")
	_saltito(celda)
	if not Partida.finca.golpear("mata:%d,%d" % [celda.x, celda.y], golpes):
		return
	Partida.cultivos.tumbar(celda)
	if cultivo.al_tumbar != &"":
		Partida.dar(cultivo.al_tumbar)
		EventBus.mensaje.emit("+1 %s" % Partida.item(cultivo.al_tumbar).nombre)


## Si se hizo algo, suelta las partículas en la casilla (solo adorno).
func _con_jugo(hecho: bool, celda: Vector2i, efecto: StringName) -> bool:
	if hecho:
		Efectos.en_celda(self, celda, efecto)
		_saltito(celda)
	return hecho


## La mata recién sembrada o regada se encoge y se estira un instante.
func _saltito(celda: Vector2i) -> void:
	var sprite: Sprite2D = _plantas.get(celda)
	if sprite == null:
		return
	sprite.scale = Vector2(1.15, 0.75)
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "scale", Vector2(0.92, 1.1), 0.08)
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.1)


func _dibujar_celda(celda: Vector2i) -> void:
	var parcela := Partida.cultivos.parcela(celda)
	if parcela == null:
		_labranza.erase_cell(celda)
	else:
		_labranza.set_cell(celda, 0, tile_de(Partida.cultivos.banda(celda), parcela.mojada))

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
		sprite.position = Vector2(celda * TAMANO_TILE) + Vector2(8, 15)
		_nodo_plantas.add_child(sprite)
		_plantas[celda] = sprite
	# El pie de la mata centrado en la casilla y apoyado abajo, sea del tamaño que sea.
	var cuadro := parcela.cultivo.tamano_cuadro
	sprite.offset = Vector2(-cuadro.x / 2.0, -(cuadro.y - 2.0))
	var etapa := parcela.cultivo.etapa_para(parcela.dias)
	sprite.texture = parcela.cultivo.etapas
	sprite.region_rect = Rect2(etapa * cuadro.x, parcela.cultivo.fila_en_hoja * cuadro.y, cuadro.x, cuadro.y)
