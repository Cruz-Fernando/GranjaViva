class_name MapaFinca
extends Node2D
## La finca de la abuela. Reparte lo que Diana hace sobre una casilla entre las
## obras (talar, picar, quitar maleza, construir) y la tierra (el Campo), y al
## cargar deja el mapa como Diana lo dejó la última vez (lo guarda Partida.finca).
##
## Orden con que se atiende una acción sobre una casilla:
##   1. si hay algo listo para cosechar, se cosecha
##   1b. con la regadera de frente al agua (quebrada o pila), se llena
##   2. si hay un objeto (árbol, piedra, maleza, cerca, portón), se trabaja sobre él
##   3. si lo que hay en la mano se construye, se construye
##   4. si no, la tierra: arar, regar, sembrar

const TERRAIN_SET := 0
const TERRAIN_CERCA := 2
const FILA_CERCA := 7
const MALEZA := Vector2i(2, 6)
const ARBUSTO := Vector2i(3, 1)
const ROCA := Vector2i(7, 0)
const CAMINO_PIEDRA := Vector2i(3, 6)
const GOLPES_PARA_ROCA := 2
const TAMANO_TILE := 16
## Custom data del TileSet que marca el agua (ver es_agua()).
const DATO_AGUA := "agua"
const VECINOS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

@onready var suelo: TileMapLayer = $Suelo
@onready var pisos: TileMapLayer = $Pisos
@onready var objetos: TileMapLayer = $Objetos
@onready var campo: Campo = $Campo
@onready var construido: Node2D = $Construido


func _ready() -> void:
	_restaurar()
	EventBus.accion_en_celda.connect(_al_pedir_accion)


func contiene(celda: Vector2i) -> bool:
	return suelo.get_used_rect().has_point(celda)


## Agua donde se llena la regadera: tiles con el custom data "agua" (la quebrada).
func es_agua(celda: Vector2i) -> bool:
	for capa: TileMapLayer in [suelo, objetos]:
		var datos := capa.get_cell_tile_data(celda)
		if datos and datos.has_custom_data(DATO_AGUA) and datos.get_custom_data(DATO_AGUA):
			return true
	return false


## La regadera se llena en la quebrada o en algo que dé agua (la pila: un nodo
## con da_agua()). El bebedero no cuenta: se llena con ella, no al revés.
func es_fuente_de_agua(celda: Vector2i) -> bool:
	return es_agua(celda) or _nodo_con(celda, &"da_agua") != null


## Pasto o tierra donde se puede trabajar (no agua, no piso de la casa).
func es_suelo_firme(celda: Vector2i) -> bool:
	var datos := suelo.get_cell_tile_data(celda)
	return datos != null and datos.get_custom_data("arable")


## Hay algo sólido (árbol, casa, portón, lindero...) ocupando la casilla. Diana no cuenta.
func hay_obstaculo(celda: Vector2i) -> bool:
	var forma := RectangleShape2D.new()
	forma.size = Vector2(12, 12)
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma
	consulta.transform = Transform2D(0, _centro(celda))
	var jugador := get_tree().get_first_node_in_group("jugador") as CollisionObject2D
	if jugador:
		consulta.exclude = [jugador.get_rid()]
	return not get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()


## Casilla vacía de pasto o tierra: ahí se puede arar o construir.
func casilla_libre(celda: Vector2i) -> bool:
	return contiene(celda) and es_suelo_firme(celda) \
		and objetos.get_cell_source_id(celda) == -1 \
		and pisos.get_cell_source_id(celda) == -1 \
		and not Partida.cultivos.esta_arada(celda) \
		and not hay_obstaculo(celda)


func gastar_energia(item: ItemData) -> bool:
	if Partida.energia.gastar(item.energia_por_uso):
		return true
	EventBus.mensaje.emit("Diana está muy cansada. Mejor ir a dormir.")
	return false


func _al_pedir_accion(celda: Vector2i, accion: StringName) -> void:
	if not contiene(celda):
		return
	if campo.intentar_cosechar(celda):
		return
	if accion == &"interactuar":
		if objetos.get_cell_atlas_coords(celda) == MALEZA:
			_quitar_tile(celda, {&"fibra": 1})
			Efectos.en_celda(self, celda, &"hojas")
			Efectos.agachar(self)
		else:
			campo.mirar_tierra(celda)
		return
	var item := Partida.item_en_mano()
	if item == null:
		return
	if item.herramienta == ItemData.Herramienta.REGADERA and es_fuente_de_agua(celda):
		if Partida.llenar_regadera(item):
			Efectos.en_celda(self, celda, &"llenar")
		return
	if item.tipo == ItemData.Tipo.HERRAMIENTA and _trabajar_objeto(celda, item):
		return
	if item.tipo == ItemData.Tipo.COLOCABLE:
		_construir(celda, item)
		return
	campo.intentar(celda, item)


## Usa una herramienta sobre lo que haya en la casilla. Devuelve true si había algo
## (aunque la herramienta no sirviera), para no arar debajo de un árbol o una piedra.
func _trabajar_objeto(celda: Vector2i, item: ItemData) -> bool:
	var golpeable := _golpeable_en(celda)
	if golpeable:
		if golpeable.acepta_golpe(item) and gastar_energia(item):
			golpeable.golpear()
			Efectos.en_celda(self, celda, &"astillas")
		return true

	var es := func(h: ItemData.Herramienta) -> bool: return item.herramienta == h
	var tile := objetos.get_cell_atlas_coords(celda)
	if tile == MALEZA:
		if es.call(ItemData.Herramienta.MACHETE):
			_cortar_maleza(celdas_machete(celda, _frente_de_diana()))
		elif not es.call(ItemData.Herramienta.REGADERA):
			_quitar_tile(celda, {&"fibra": 1})
			Efectos.en_celda(self, celda, &"hojas")
		return true
	if tile == ARBUSTO:
		# El machete lo corta con menos energía que el hacha (su energia_por_uso).
		if (es.call(ItemData.Herramienta.HACHA) or es.call(ItemData.Herramienta.MACHETE)) and gastar_energia(item):
			_quitar_tile(celda, {&"lena": 1, &"fibra": 1})
			Efectos.en_celda(self, celda, &"arbusto")
		return true
	if tile == ROCA:
		if es.call(ItemData.Herramienta.PICO) and gastar_energia(item):
			Efectos.en_celda(self, celda, &"piedra")
			if Partida.finca.golpear(FincaSim.clave_celda(celda), GOLPES_PARA_ROCA):
				_quitar_tile(celda, {&"piedra": 2})
		return true
	if _es_cerca(tile):
		if es.call(ItemData.Herramienta.HACHA) and gastar_energia(item):
			_quitar_tile(celda, {&"cerca": 1})
			Efectos.en_celda(self, celda, &"astillas")
		return true
	if tile != Vector2i(-1, -1):
		return true  # pared, agua u otro objeto fijo

	if pisos.get_cell_atlas_coords(celda) == CAMINO_PIEDRA:
		if es.call(ItemData.Herramienta.PICO) and gastar_energia(item):
			pisos.erase_cell(celda)
			Partida.finca.retirar(celda)
			Efectos.en_celda(self, celda, &"polvo")
			_recompensa({&"camino_piedra": 1})
		return true
	if es.call(ItemData.Herramienta.PICO) and Partida.cultivos.esta_arada(celda):
		if Partida.cultivos.parcela(celda).cultivo == null and gastar_energia(item):
			Partida.cultivos.desarar(celda)
			Efectos.en_celda(self, celda, &"tierra")
		return true
	return false


## Las casillas que alcanza un machetazo: la de enfrente y las dos de los lados
## (de través a donde mira Diana). Así la maleza se limpia de a tres.
static func celdas_machete(celda: Vector2i, frente: Vector2i) -> Array[Vector2i]:
	var lado := Vector2i(absi(frente.y), absi(frente.x))
	return [celda, celda - lado, celda + lado]


## Un machetazo a la maleza: corta la de todas esas casillas (sin gastar energía,
## como arrancarla) y da una fibra por cada una.
func _cortar_maleza(celdas: Array[Vector2i]) -> void:
	var cortadas := 0
	for c in celdas:
		if contiene(c) and objetos.get_cell_atlas_coords(c) == MALEZA:
			_borrar_tile(c)
			Efectos.en_celda(self, c, &"hojas")
			cortadas += 1
	if cortadas > 0:
		_recompensa({&"fibra": cortadas})


func _frente_de_diana() -> Vector2i:
	var jugador := get_tree().get_first_node_in_group("jugador") as Jugador
	return jugador.frente() if jugador else Vector2i.DOWN


## Deja una cerca de madera en la casilla como si Diana la hubiera construido
## (así se guarda y se vuelve a poner al cargar). La usan los tramos del corral.
func poner_cerca(celda: Vector2i) -> void:
	if Partida.finca.colocar(celda, &"cerca"):
		_poner(celda, Partida.item(&"cerca"))


func _construir(celda: Vector2i, item: ItemData) -> void:
	# Lo que ocupa varias casillas (la compostera) las necesita todas libres, hacia la derecha.
	for x in item.ancho:
		if not casilla_libre(celda + Vector2i(x, 0)):
			if x > 0:
				EventBus.mensaje.emit("No cabe: necesita %d casillas libres de ancho." % item.ancho)
			return
	if not Partida.inventario.quitar(item.id):
		EventBus.mensaje.emit("No quedan: se fabrican en la mochila (I).")
		return
	Partida.finca.colocar(celda, item.id)
	_poner(celda, item)


## Pone en el mapa algo construido (al construirlo o al volver a cargar la finca).
func _poner(celda: Vector2i, item: ItemData) -> void:
	match item.colocacion:
		ItemData.Colocacion.CERCA:
			objetos.set_cell(celda, 0, Vector2i(0, FILA_CERCA))
			_pintar_cerca(celda)
			_actualizar_cercas_vecinas(celda)
		ItemData.Colocacion.PISO:
			pisos.set_cell(celda, 0, CAMINO_PIEDRA)
		ItemData.Colocacion.ESCENA:
			var nodo: Node2D = item.escena.instantiate()
			nodo.position = Vector2(celda * TAMANO_TILE) + Vector2(8 * item.ancho, 16)
			nodo.set("celda", celda)
			construido.add_child(nodo)


## Quita un objeto hecho de tiles y lo recuerda: si lo construyó Diana se borra de
## lo construido; si venía con el mapa se anota como quitado.
func _quitar_tile(celda: Vector2i, recompensa: Dictionary) -> void:
	_borrar_tile(celda)
	_recompensa(recompensa)


## Quita el objeto de la casilla y lo anota en Partida.finca (sin dar nada).
func _borrar_tile(celda: Vector2i) -> void:
	var era_cerca := _es_cerca(objetos.get_cell_atlas_coords(celda))
	objetos.erase_cell(celda)
	if era_cerca:
		_actualizar_cercas_vecinas(celda)
	if Partida.finca.retirar(celda) == &"":
		Partida.finca.quitar(FincaSim.clave_celda(celda))


func _recompensa(objetos_ganados: Dictionary) -> void:
	var partes: PackedStringArray = []
	for id in objetos_ganados:
		Partida.dar(id, objetos_ganados[id])
		partes.append("+%d %s" % [objetos_ganados[id], Partida.item(id).nombre])
	EventBus.mensaje.emit("  ".join(partes))


func _es_cerca(tile: Vector2i) -> bool:
	return tile.y == FILA_CERCA or tile.y == FILA_CERCA + 1


## Al poner o quitar una cerca, las vecinas se redibujan para unirse o soltarse.
func _actualizar_cercas_vecinas(celda: Vector2i) -> void:
	for paso in VECINOS:
		var vecina := celda + paso
		if _es_cerca(objetos.get_cell_atlas_coords(vecina)):
			_pintar_cerca(vecina)


## Elige el dibujo de la cerca según qué vecinas también son cerca. Los bits
## (arriba=1, derecha=2, abajo=4, izquierda=8) dicen la posición en el atlas.
func _pintar_cerca(celda: Vector2i) -> void:
	var mascara := 0
	for i in VECINOS.size():
		if _es_cerca(objetos.get_cell_atlas_coords(celda + VECINOS[i])):
			mascara |= 1 << i
	objetos.set_cell(celda, 0, Vector2i(mascara & 7, FILA_CERCA + (mascara >> 3)))


## Árbol, portón u otro nodo que tenga acepta_golpe() y golpear().
func _golpeable_en(celda: Vector2i) -> Node:
	return _nodo_con(celda, &"acepta_golpe")


## El primer cuerpo de la casilla que tenga el método [param metodo].
func _nodo_con(celda: Vector2i, metodo: StringName) -> Node:
	var forma := RectangleShape2D.new()
	forma.size = Vector2(14, 14)
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma
	consulta.transform = Transform2D(0, _centro(celda))
	for choque in get_world_2d().direct_space_state.intersect_shape(consulta, 8):
		var nodo: Object = choque.collider
		if nodo and nodo.has_method(metodo):
			return nodo
	return null


func _centro(celda: Vector2i) -> Vector2:
	return Vector2(celda * TAMANO_TILE) + Vector2(8, 8)


## Deja el mapa como Diana lo dejó: quita lo talado y lo despejado, y pone lo construido.
func _restaurar() -> void:
	var cercas_quitadas: Array[Vector2i] = []
	for clave: String in Partida.finca.quitados():
		if clave.begins_with("arbol:"):
			var arbol := get_node_or_null("Arboles/" + clave.trim_prefix("arbol:"))
			if arbol:
				arbol.free()
		elif clave.begins_with("celda:"):
			var partes := clave.trim_prefix("celda:").split(",")
			var celda := Vector2i(int(partes[0]), int(partes[1]))
			if _es_cerca(objetos.get_cell_atlas_coords(celda)):
				cercas_quitadas.append(celda)
			objetos.erase_cell(celda)
	for celda in cercas_quitadas:
		_actualizar_cercas_vecinas(celda)
	var construidos := Partida.finca.colocados()
	for celda: Vector2i in construidos:
		_poner(celda, Partida.item(construidos[celda]))
