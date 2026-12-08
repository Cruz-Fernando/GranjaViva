class_name Panal
extends Node2D
## Un panal de abejas o un avispero colgado de un árbol. Lo pone EnemigosEnMapa según
## Partida.enemigos (lo que está guardado). Si Diana golpea o tala el árbol, o se
## queda cerca mucho rato, sale el enjambre a perseguirla. El humo del ahumador lo
## deja tranquilo un rato: entonces se puede talar el árbol sin que salgan y el
## panal (no el avispero) da miel.

const HOJAS := {
	EnemigosSim.PANAL: ["res://assets/sprites/enemigos/panal.png", "res://assets/sprites/temporal/panal_temp.png"],
	EnemigosSim.AVISPERO: ["res://assets/sprites/enemigos/avispero.png", "res://assets/sprites/temporal/avispero_temp.png"],
}
## Dónde cuelga, desde el pie del tronco: debajo de la copa, un poco a un lado.
const COLGADO := Vector2(7, -22)

## Dónde cuelga desde el pie de su nodo: COLGADO en un árbol, o bajo el alero de
## una casa (EnemigosData.avisperos_aleros).
var colgado := COLGADO
## "ruta del mapa|nodo del árbol" (la clave en Partida.enemigos).
var clave := ""
var tipo := EnemigosSim.PANAL
var arbol: Node2D
var datos: EnemigosData
## El enjambre que salió (null si está adentro).
var enjambre: Enemigo

var _cerca := 0.0
var _reposo := 0.0
var _tiempo := 0.0
var _sprite: Sprite2D
var _humo: CPUParticles2D


static func crear(p_clave: String, p_tipo: String, p_arbol: Node2D, p_datos: EnemigosData, p_colgado := COLGADO) -> Panal:
	var panal := Panal.new()
	panal.colgado = p_colgado
	panal.clave = p_clave
	panal.tipo = p_tipo
	panal.arbol = p_arbol
	panal.datos = p_datos
	panal.name = "Panal_" + p_arbol.name
	return panal


func _ready() -> void:
	add_to_group(&"panales")
	# Un píxel más abajo que el árbol, para que se dibuje encima de la copa.
	global_position = arbol.global_position + Vector2(0, 1)
	_sprite = Sprite2D.new()
	_sprite.position = colgado - Vector2(0, 1)
	var hojas: Array = HOJAS[tipo]
	for ruta: String in hojas:
		if ResourceLoader.exists(ruta):
			_sprite.texture = load(ruta)
			break
	add_child(_sprite)
	_humo = _crear_humo()
	add_child(_humo)
	EventBus.arbol_golpeado.connect(_al_golpear_arbol)


func _process(delta: float) -> void:
	_tiempo += delta
	if not is_instance_valid(arbol):
		queue_free()
		return
	var calmado := esta_calmado()
	_humo.emitting = calmado
	_sprite.modulate = Color(0.8, 0.8, 0.8) if calmado else Color.WHITE
	_sprite.rotation = 0.0
	if calmado or (enjambre and is_instance_valid(enjambre)):
		return
	if _reposo > 0.0:
		_reposo -= delta
		return
	var jugador := get_tree().get_first_node_in_group(&"jugador") as Node2D
	var cerca := jugador != null and jugador.global_position.distance_to(punto()) <= radio_cerca()
	if cerca:
		_cerca += delta
		# Se oye y se ve que se están poniendo nerviosas.
		_sprite.rotation = sin(_tiempo * 30.0) * 0.06 * clampf(_cerca / segundos_cerca(), 0.2, 1.0)
		if _cerca >= segundos_cerca():
			alborotar()
	else:
		_cerca = maxf(0.0, _cerca - delta)


## Donde está colgado (de ahí sale el enjambre).
func punto() -> Vector2:
	return global_position + colgado


func radio_cerca() -> float:
	return datos.radio_cerca_avispero if tipo == EnemigosSim.AVISPERO else datos.radio_cerca_panal


func segundos_cerca() -> float:
	return datos.segundos_cerca_avispero if tipo == EnemigosSim.AVISPERO else datos.segundos_cerca_panal


func esta_calmado() -> bool:
	return Partida.enemigos.esta_calmado(clave, EnemigosEnMapa.ahora())


## Sale el enjambre a perseguir a Diana (o el que ya salió vuelve a la carga).
func alborotar() -> void:
	_cerca = 0.0
	if enjambre and is_instance_valid(enjambre):
		enjambre.sim.perseguir()
		return
	var bichos := get_parent() as EnemigosEnMapa
	if bichos == null:
		return
	var ficha := datos.avispa if tipo == EnemigosSim.AVISPERO else datos.abeja
	enjambre = bichos.agregar(ficha, punto())
	enjambre.refugio = punto()
	enjambre.sim.perseguir()
	enjambre.se_fue.connect(_al_irse_el_enjambre)
	Sonido.tocar_en(ficha.sonido, punto())
	EventBus.mensaje.emit("¡Se alborotaron las %s! Corra lejos o métase al agua." % ("avispas" if tipo == EnemigosSim.AVISPERO else "abejas"))


## El humo: queda tranquilo hasta [param hasta] (minuto total) y el enjambre se va.
func humo(hasta: int) -> void:
	Partida.enemigos.calmar(clave, hasta)
	_cerca = 0.0
	if enjambre and is_instance_valid(enjambre):
		enjambre.humo()


func _al_irse_el_enjambre(_ahuyentado: bool) -> void:
	enjambre = null
	_reposo = datos.segundos_reposo
	_cerca = 0.0


func _al_golpear_arbol(golpeado: Node2D, talado: bool) -> void:
	if golpeado != arbol:
		return
	if esta_calmado():
		if talado:
			_caer_calmado()
		return
	alborotar()
	if talado:
		Partida.enemigos.quitar(clave)
		queue_free()


## El árbol cayó con el panal dormido por el humo: miel (el avispero no da nada).
func _caer_calmado() -> void:
	Partida.enemigos.quitar(clave)
	if tipo == EnemigosSim.PANAL and datos.miel_por_panal > 0:
		Partida.dar(&"miel", datos.miel_por_panal)
		Efectos.recoger(self, punto())
		EventBus.mensaje.emit("+%d %s: el humo tenía tranquilas a las abejas." % [datos.miel_por_panal, Partida.item(&"miel").nombre])
	else:
		EventBus.mensaje.emit("El avispero cayó sin que salieran las avispas.")
	queue_free()


## Un hilito de humo mientras está calmado.
func _crear_humo() -> CPUParticles2D:
	var humo_nodo := CPUParticles2D.new()
	humo_nodo.position = colgado + Vector2(0, -6)
	humo_nodo.amount = 6
	humo_nodo.lifetime = 1.2
	humo_nodo.emitting = false
	humo_nodo.direction = Vector2.UP
	humo_nodo.spread = 25.0
	humo_nodo.gravity = Vector2(0, -6)
	humo_nodo.initial_velocity_min = 4.0
	humo_nodo.initial_velocity_max = 8.0
	humo_nodo.scale_amount_min = 1.0
	humo_nodo.scale_amount_max = 2.0
	humo_nodo.color = Color(0.85, 0.85, 0.88, 0.7)
	return humo_nodo
