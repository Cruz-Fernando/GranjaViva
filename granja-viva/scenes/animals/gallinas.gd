extends Node2D
## Las gallinas y los huevos del gallinero en el mapa. Dibuja lo que guarda
## Partida.animales.gallinero: una escena Gallina por ficha y un Huevo por cada
## huevo por recoger. Se redibuja con la señal Partida.animales.cambio.
## También cambia el aviso del gallinero: ya no dice "vacío" si hay gallinas.
## Con el nidal puesto se ve el nidal (nidal.png, 2 cuadros de 32x16: vacío y con
## huevos) sobre los nidos, y los huevos quedan adentro: no se dibujan sueltos,
## pero siguen ahí para recogerlos con E.
## Con la puerta del gallinero cerrada (GallineroSim.puerta_cerrada) las gallinas
## están adentro y no se dibujan; al abrirla salen por la rampa a picotear.

const ESCENA_GALLINA := preload("res://scenes/animals/gallina.tscn")
const ESCENA_HUEVO := preload("res://scenes/world/objetos/huevo.tscn")
const TEXTURA_NIDAL := preload("res://assets/sprites/temporal/nidal.png")
## Hasta qué hora de la mañana cacarea la gallina que puso en el nidal (minuto del día).
const CACAREO_HASTA := 10 * 60

## Último día (Fecha.dia_total) en que cacareó, para que sea una vez al día
## aunque Diana entre y salga de la finca.
static var _dia_cacareo := -1

## Corralito donde caminan las gallinas, relativo a este nodo.
@export var zona := Rect2(-8, 8, 36, 36)
## Dónde quedan los huevos (los nidos), relativo a este nodo. Si hay más huevos
## que nidos, los siguientes se corren un poco.
@export var nidos := PackedVector2Array([Vector2(-8, 10), Vector2(0, 11), Vector2(8, 10), Vector2(16, 11)])
## Por dónde salen las gallinas que acaban de llegar (la rampa del gallinero).
@export var puerta := Vector2(-11, 8)
## El gallinero (edificio) cuyo aviso dice si está vacío.
@export var gallinero: Node2D
## Dónde va el nidal, relativo a este nodo: el centro de su base (cubre los nidos).
@export var posicion_nidal := Vector2(4, 13)

var _nidal: Sprite2D


func _ready() -> void:
	_nidal = Sprite2D.new()
	_nidal.name = "Nidal"
	_nidal.texture = TEXTURA_NIDAL
	_nidal.hframes = 2
	_nidal.offset = Vector2(0, -TEXTURA_NIDAL.get_height() / 2.0)
	_nidal.position = posicion_nidal
	_nidal.visible = false
	add_child(_nidal)
	Partida.animales.cambio.connect(_actualizar)
	TimeManager.dia_empezado.connect(_cacarear_si_toca.unbind(1))
	_actualizar(true)
	_cacarear_si_toca.call_deferred()


## En la mañana, la gallina que puso en el nidal lo anuncia (una vez al día).
static func toca_cacareo(gallinero: GallineroSim, hoy: int, minuto_del_dia: int, ultimo_dia: int) -> bool:
	return gallinero.tiene(&"nidal") and gallinero.huevos > 0 and minuto_del_dia < CACAREO_HASTA and ultimo_dia != hoy


func _cacarear_si_toca() -> void:
	var hoy := TimeManager.fecha.dia_total()
	if not is_inside_tree() or not toca_cacareo(Partida.animales.gallinero, hoy, TimeManager.minuto_del_dia, _dia_cacareo):
		return
	_dia_cacareo = hoy
	var lista := gallinas().values()
	var donde: Vector2 = lista.pick_random().global_position if not lista.is_empty() else _nidal.global_position
	Sonido.tocar_en(&"cacareo_huevo", donde)


## Gallinas que hay en el mapa, por id.
func gallinas() -> Dictionary:
	var por_id := {}
	for hijo in get_children():
		if hijo is Gallina and not hijo.is_queued_for_deletion():
			por_id[hijo.id] = hijo
	return por_id


## Huevos del mapa que todavía no se han recogido.
func huevos() -> Array[Huevo]:
	var lista: Array[Huevo] = []
	for hijo in get_children():
		if hijo is Huevo and not hijo.recogido and not hijo.is_queued_for_deletion():
			lista.append(hijo)
	return lista


func _actualizar(al_cargar := false) -> void:
	var sim := Partida.animales.gallinero
	var zona_mundo := Rect2(global_position + zona.position, zona.size)

	# Gallinas: quita las que ya no están (o las que se entraron porque se cerró
	# la puerta) y pone las que llegaron o salen.
	var en_mapa := gallinas()
	for id: String in en_mapa:
		if sim.buscar(id) == null or sim.puerta_cerrada:
			en_mapa[id].queue_free()
		else:
			en_mapa[id].actualizar()
	for animal in sim.gallinas:
		if en_mapa.has(animal.id) or sim.puerta_cerrada:
			continue
		var gallina: Gallina = ESCENA_GALLINA.instantiate()
		gallina.id = animal.id
		gallina.zona = zona_mundo
		# Al cargar el mapa ya andan por ahí; las que llegan salen por la rampa.
		gallina.position = _punto_al_azar() if al_cargar else puerta
		add_child(gallina)

	# Huevos: tantos como diga el gallinero.
	var puestos := huevos()
	while puestos.size() > sim.huevos:
		puestos.pop_back().queue_free()
	while puestos.size() < sim.huevos:
		var huevo: Huevo = ESCENA_HUEVO.instantiate()
		huevo.position = _nido_libre(puestos)
		add_child(huevo)
		puestos.append(huevo)

	# Con el nidal los huevos se ven en el nidal y no sueltos.
	var con_nidal := sim.tiene(&"nidal")
	_nidal.visible = con_nidal
	_nidal.frame = 1 if sim.huevos > 0 else 0
	for huevo in puestos:
		huevo.get_node("Sprite2D").visible = not con_nidal

	_actualizar_aviso()


func _actualizar_aviso() -> void:
	var aviso := gallinero.get_node_or_null("Aviso") if gallinero else null
	if aviso == null:
		return
	var sim := Partida.animales.gallinero
	var texto := ""
	if sim.esta_vacio():
		texto = "Gallinero de la abuela. Está vacío: Don Aurelio vende gallinas criollas"
	else:
		var cuantas := sim.gallinas.size()
		texto = "Gallinero de la abuela: %d %s" % [cuantas, "gallina" if cuantas == 1 else "gallinas"]
		if sim.huevos_perdidos > 0:
			texto += ". Anoche se dañaron %d %s sin recoger" % [sim.huevos_perdidos, "huevo" if sim.huevos_perdidos == 1 else "huevos"]
	texto += ". " + texto_puerta(sim.puerta_cerrada)
	aviso.texto = texto


## Lo que dice el aviso del gallinero sobre la puerta.
static func texto_puerta(cerrada: bool) -> String:
	return "Puerta cerrada (E: abrir)" if cerrada else "Puerta abierta (E: cerrar)"


## El primer nido sin huevo; si todos tienen, uno corrido al lado.
func _nido_libre(puestos: Array[Huevo]) -> Vector2:
	var ocupados := {}
	for huevo in puestos:
		ocupados[huevo.position] = true
	for i in puestos.size() + 1:
		var vuelta := floori(float(i) / nidos.size())
		var punto := nidos[i % nidos.size()] + Vector2(3, 3) * vuelta
		if not ocupados.has(punto):
			return punto
	return nidos[0]


func _punto_al_azar() -> Vector2:
	return Vector2(
		roundf(randf_range(zona.position.x, zona.end.x)),
		roundf(randf_range(zona.position.y, zona.end.y)))
