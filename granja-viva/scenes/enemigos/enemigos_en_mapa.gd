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

## Las ratas y el zorro de esta noche que están en el mapa.
var _ratas: Array[Enemigo] = []
var _zorro: Enemigo


func _ready() -> void:
	y_sort_enabled = true
	if not Partida.enemigos_activos:
		return
	EventBus.accion_en_celda.connect(_al_pedir_accion)
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	TimeManager.dia_empezado.connect(_al_amanecer)
	_poner_panales()
	# Las colisiones del mapa están listas después del primer cuadro de física.
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_poner_culebras()
	_revisar_noche()


## El momento de ahora en "minutos totales" (para la calma del humo).
static func ahora() -> int:
	return EnemigosSim.minuto_total(TimeManager.fecha.dia_total(), TimeManager.minuto_del_dia)


func datos() -> EnemigosData:
	return Partida.datos_enemigos


func panales() -> Array[Panal]:
	var lista: Array[Panal] = []
	for hijo in get_children():
		if hijo is Panal and not hijo.is_queued_for_deletion():
			lista.append(hijo)
	return lista


## Cuelga los panales y avisperos guardados de los árboles (y de los aleros de las
## casas) de este mapa.
func _poner_panales() -> void:
	var mapa := get_parent()
	var lugares := Partida.enemigos.en_mapa(ruta_mapa)
	for nodo: String in lugares:
		var arbol := mapa.get_node_or_null(nodo) as Node2D
		if arbol == null or arbol.is_queued_for_deletion():
			continue
		var colgado := datos().colgado_en(ruta_mapa, nodo, Panal.COLGADO)
		add_child(Panal.crear(EnemigosSim.clave(ruta_mapa, nodo), lugares[nodo], arbol, datos(), colgado))


## En cada zona de pasto alto puede haber una culebra hoy (la misma todo el día,
## salvo que Diana la espante).
func _poner_culebras() -> void:
	var zonas: Array = datos().zonas_culebra.get(ruta_mapa, [])
	for i in zonas.size():
		var c := EnemigosSim.clave(ruta_mapa, "culebra%d" % i)
		if Partida.enemigos.espantados_hoy.has(c):
			continue
		var azar := RandomNumberGenerator.new()
		azar.seed = hash(c) + TimeManager.fecha.dia_total() * 7919
		if azar.randf() >= datos().probabilidad_culebra:
			continue
		var culebra := agregar(datos().culebra, _punto_libre(zonas[i], azar))
		culebra.se_fue.connect(func(ahuyentada: bool) -> void:
			if ahuyentada:
				Partida.enemigos.espantados_hoy[c] = true)


## Un punto de la zona sin agua ni nada sólido encima.
func _punto_libre(zona: Rect2, azar: RandomNumberGenerator) -> Vector2:
	var espacio := get_world_2d().direct_space_state
	for intento in 12:
		var punto := (zona.position + Vector2(azar.randf() * zona.size.x, azar.randf() * zona.size.y)).round()
		var consulta := PhysicsPointQueryParameters2D.new()
		consulta.position = punto + Vector2(0, -3)
		if espacio.intersect_point(consulta, 1).is_empty() and not hay_agua_cerca(self, punto):
			return punto
	return zona.get_center().round()


func _al_cambiar_hora(_minuto: int) -> void:
	_revisar_noche()


## De noche, si Partida sorteó ratas o zorro y nadie los ha ahuyentado, aparecen en
## el gallinero (solo en su mapa).
func _revisar_noche() -> void:
	if ruta_mapa != datos().mapa_gallinero or TimeManager.minuto_del_dia < datos().minuto_noche:
		return
	var mapa := get_parent()
	if Partida.enemigos.hay_ratas() and _ratas.is_empty():
		var comedero := mapa.get_node_or_null(datos().nodo_comedero) as Node2D
		if comedero:
			for i in datos().ratas_por_noche:
				var rata := agregar(datos().rata, comedero.global_position + Vector2(-10 + 14 * i, 6 + 4 * (i % 2)))
				_ratas.append(rata)
				rata.se_fue.connect(_al_irse_rata.bind(rata))
	if Partida.enemigos.hay_zorro() and _zorro == null:
		var puerta := mapa.get_node_or_null(datos().nodo_puerta_gallinero) as Node2D
		if puerta:
			_zorro = agregar(datos().zorro, puerta.global_position + Vector2(-24, 20))
			_zorro.se_fue.connect(_al_irse_zorro)


func _al_irse_rata(ahuyentada: bool, rata: Enemigo) -> void:
	_ratas.erase(rata)
	if ahuyentada and _ratas.is_empty() and Partida.enemigos.hay_ratas():
		Partida.enemigos.ratas_ahuyentadas = true
		EventBus.mensaje.emit("Las ratas se fueron del gallinero. Esta noche no vuelven.")


func _al_irse_zorro(ahuyentado: bool) -> void:
	_zorro = null
	if ahuyentado and Partida.enemigos.hay_zorro():
		Partida.enemigos.zorro_ahuyentado = true
		EventBus.mensaje.emit("El zorro se fue al monte. Las gallinas pueden dormir tranquilas.")


## Al amanecer las ratas y el zorro se van (sin contar como ahuyentados).
func _al_amanecer(_fecha: Fecha) -> void:
	for bicho in enemigos():
		if bicho.datos == datos().rata or bicho.datos == datos().zorro:
			bicho.sim.huir()


## Pone un bicho en este mapa.
func agregar(ficha: EnemigoData, posicion: Vector2) -> Enemigo:
	var bicho := Enemigo.crear(ficha, posicion)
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
	if accion == &"interactuar":
		var en_mano := Partida.item_en_mano()
		if en_mano and en_mano.id == datos().id_ahumador:
			_sacar_miel()
		return
	if accion != &"usar":
		return
	var item := Partida.item_en_mano()
	if item == null or item.tipo != ItemData.Tipo.HERRAMIENTA:
		return
	if item.id == datos().id_ahumador:
		_usar_ahumador(item)
		return
	var centro := Vector2(celda * 16) + Vector2(8, 8)
	for bicho in enemigos():
		if bicho.alcanza(centro, ALCANCE_GOLPE) and bicho.golpear(item) and bicho.ahuyentado:
			EventBus.mensaje.emit("%s salió corriendo." % bicho.datos.nombre)


## Diana echa humo: calma los panales y avisperos cercanos y espanta a los enjambres.
func _usar_ahumador(item: ItemData) -> void:
	var jugador := get_tree().get_first_node_in_group(&"jugador") as Jugador
	if jugador == null:
		return
	if not Partida.energia.gastar(item.energia_por_uso):
		EventBus.mensaje.emit("Diana está muy cansada. Mejor ir a dormir.")
		return
	var donde := jugador.global_position + Vector2(jugador.frente()) * 10.0 + Vector2(0, -8)
	_echar_humo(donde)
	Sonido.tocar(&"humo")
	var radio := datos().radio_humo
	var hasta := ahora() + datos().minutos_calmado
	var calmados: Array[String] = []
	for panal in panales():
		if panal.punto().distance_to(jugador.global_position) <= radio + 24.0:
			panal.humo(hasta)
			calmados.append(panal.tipo)
	var espantados := 0
	for bicho in enemigos():
		if bicho.alcanza(jugador.global_position, radio * 1.5) and bicho.humo():
			espantados += 1
	if calmados.has(EnemigosSim.PANAL):
		EventBus.mensaje.emit("El humo calmó a las abejas: ya se puede talar el árbol sin que salgan.")
	elif calmados.has(EnemigosSim.AVISPERO):
		EventBus.mensaje.emit("El humo calmó a las avispas por un rato.")
	elif espantados > 0:
		EventBus.mensaje.emit("El humo espantó al enjambre.")
	else:
		EventBus.mensaje.emit("Sale humo, pero aquí no hay panales.")


## E con el ahumador en la mano junto a un panal: si está calmado con humo, saca
## miel sin talar el árbol (EnemigosData.miel_sin_talar, una vez cada dias_entre_miel).
func _sacar_miel() -> void:
	var jugador := get_tree().get_first_node_in_group(&"jugador") as Jugador
	if jugador == null:
		return
	var cercano: Panal = null
	var distancia := datos().radio_humo + 8.0
	for panal in panales():
		var d := panal.punto().distance_to(jugador.global_position)
		if d <= distancia:
			cercano = panal
			distancia = d
	if cercano == null:
		return
	if cercano.tipo != EnemigosSim.PANAL:
		EventBus.mensaje.emit("Las avispas no dan miel.")
		return
	if not cercano.esta_calmado():
		EventBus.mensaje.emit("Primero hay que echarles humo (C con el ahumador).")
		return
	var hoy := TimeManager.fecha.dia_total()
	var faltan := Partida.enemigos.dias_para_miel(cercano.clave, hoy, datos())
	if faltan > 0:
		EventBus.mensaje.emit("Este panal ya dio miel. Hay que dejarlo %d %s más." % [faltan, "día" if faltan == 1 else "días"])
		return
	if not Partida.inventario.cabe(&"miel", datos().miel_sin_talar):
		EventBus.mensaje.emit("La mochila está llena.")
		return
	var frascos := Partida.enemigos.sacar_miel(cercano.clave, hoy, datos())
	Partida.dar(&"miel", frascos)
	Sonido.tocar(&"cosechar")
	Efectos.en(self, &"brillo", cercano.punto())
	EventBus.mensaje.emit("+%d %s. El panal queda vivo para otra cosecha." % [frascos, Partida.item(&"miel").nombre])


## Una nubecita de humo (CPUParticles2D sin textura, se borra sola).
func _echar_humo(donde: Vector2) -> void:
	var nube := CPUParticles2D.new()
	nube.one_shot = true
	nube.amount = 12
	nube.lifetime = 0.7
	nube.explosiveness = 0.6
	nube.direction = Vector2.UP
	nube.spread = 60.0
	nube.gravity = Vector2(0, -10)
	nube.initial_velocity_min = 8.0
	nube.initial_velocity_max = 20.0
	nube.scale_amount_min = 1.0
	nube.scale_amount_max = 2.0
	nube.color = Color(0.86, 0.86, 0.9, 0.8)
	nube.global_position = donde
	add_child(nube)
	nube.emitting = true
	nube.finished.connect(nube.queue_free)
