class_name Enemigo
extends CharacterBody2D
## Un bicho en el mapa: abeja (un enjambre), avispa, culebra, rata o zorro. Las
## decisiones las toma EnemigoSim (sim/enemigo_sim.gd); esta escena le cuenta dónde
## está Diana, lo mueve, lo dibuja y le pega a Diana cuando la alcanza.
##
## Se crea con Enemigo.crear(datos, posicion). Los pone EnemigosEnMapa (los panales,
## las culebras, las ratas y el zorro); nadie más tiene que conocerlos.

## Ya se fue (huyó y desapareció). [param ahuyentado]: Diana lo espantó (golpe o humo).
signal se_fue(ahuyentado: bool)

const ESCENA := "res://scenes/enemigos/enemigo.tscn"
## Hacia dónde mira, para la culebra (solo se alerta si Diana llega de frente).
const ANGULO_DE_FRENTE := 0.8  # coseno: unos 37° a cada lado

var datos: EnemigoData
var sim: EnemigoSim
## Donde apareció: ronda alrededor de aquí.
var origen := Vector2.ZERO
## Si tiene, huye hacia allá (el enjambre vuelve a su panal); si no, lejos de Diana.
var refugio := Vector2.INF
## Hacia dónde mira (lo cambia al moverse).
var mirando := Vector2.RIGHT
## Lo espantó Diana (y no se fue solo porque ella se alejó).
var ahuyentado := false

var _sprites: Array[Sprite2D] = []
var _tiempo := 0.0
var _destino_ronda := Vector2.ZERO
var _espera_ronda := 0.0
var _espera_sonido := 0.0
var _azar := RandomNumberGenerator.new()


## Crea un bicho listo para agregar al mapa.
static func crear(p_datos: EnemigoData, posicion: Vector2) -> Enemigo:
	var nuevo: Enemigo = load(ESCENA).instantiate()
	nuevo.datos = p_datos
	nuevo.position = posicion
	nuevo.origen = posicion
	return nuevo


func _ready() -> void:
	add_to_group(&"enemigos")
	sim = EnemigoSim.new(datos)
	_azar.randomize()
	_destino_ronda = origen
	collision_layer = 0
	collision_mask = 0 if datos.vuela else 1
	var jugador := _jugador()
	if jugador:
		add_collision_exception_with(jugador)
	_armar_sprites()
	EventBus.diana_desmayada.connect(func() -> void: sim.huir())


func _physics_process(delta: float) -> void:
	_tiempo += delta
	var jugador := _jugador()
	var diana := jugador.global_position if jugador else global_position + Vector2(9999, 0)
	var distancia := global_position.distance_to(diana)
	var hacia_diana := (diana - global_position).normalized()
	var de_frente := hacia_diana.dot(mirando) >= ANGULO_DE_FRENTE
	var estado := sim.actualizar(delta, distancia, _diana_en_agua(diana), de_frente, Partida.vida.desmayo)

	match estado:
		EnemigoSim.Estado.QUIETO:
			velocity = _velocidad_ronda(delta)
		EnemigoSim.Estado.PERSIGUE:
			velocity = hacia_diana * datos.velocidad
			_sonar(delta)
		EnemigoSim.Estado.HUYE:
			var lejos := -hacia_diana if refugio == Vector2.INF else (refugio - global_position).normalized()
			velocity = lejos * datos.velocidad_huida
			_desvanecer()
		EnemigoSim.Estado.SE_FUE:
			se_fue.emit(ahuyentado)
			queue_free()
			return
	_mover(delta)

	if jugador and sim.puede_morder(distancia):
		sim.morder()
		if Partida.golpear_a_diana(global_position, datos.danio, datos.id):
			Sonido.tocar_en(datos.sonido_mordisco, global_position)
	_animar()


## Diana le pegó con [param item]. Devuelve true si la herramienta le sirve (aunque
## todavía no huya); entonces se sacude y suena.
func golpear(item: ItemData) -> bool:
	if item == null or not sim.recibir_golpe(item.herramienta):
		return false
	if sim.estado == EnemigoSim.Estado.HUYE:
		ahuyentado = true
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.6, 1.6, 1.6), 0.05)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)
	Sonido.tocar_en(datos.sonido if datos.sonido != &"" else &"golpe", global_position)
	return true


## El humo del ahumador. Devuelve true si lo espantó.
func humo() -> bool:
	if sim.humo():
		ahuyentado = true
		return true
	return false


## Distancia de este bicho a un punto (para saber si un golpe lo alcanza).
func alcanza(punto: Vector2, radio: float) -> bool:
	return global_position.distance_to(punto) <= radio


func _jugador() -> Node2D:
	return get_tree().get_first_node_in_group(&"jugador") as Node2D


func _mover(delta: float) -> void:
	if velocity.length() > 1.0:
		mirando = velocity.normalized()
	if datos.vuela:
		position += velocity * delta
	else:
		move_and_slide()


## Cuando está tranquilo se pasea despacio alrededor de donde apareció.
func _velocidad_ronda(delta: float) -> Vector2:
	if datos.velocidad_ronda <= 0.0 or datos.radio_ronda <= 0.0:
		return Vector2.ZERO
	_espera_ronda -= delta
	if _espera_ronda <= 0.0 or global_position.distance_to(_destino_ronda) < 2.0:
		_espera_ronda = _azar.randf_range(1.5, 4.0)
		var angulo := _azar.randf() * TAU
		_destino_ronda = origen + Vector2.from_angle(angulo) * _azar.randf() * datos.radio_ronda
	if global_position.distance_to(_destino_ronda) < 2.0:
		return Vector2.ZERO
	return (_destino_ronda - global_position).normalized() * datos.velocidad_ronda


func _sonar(delta: float) -> void:
	if datos.sonido == &"":
		return
	_espera_sonido -= delta
	if _espera_sonido <= 0.0:
		_espera_sonido = datos.segundos_entre_sonidos
		Sonido.tocar_en(datos.sonido, global_position)


## Se va desvaneciendo en el último medio segundo de la huida.
func _desvanecer() -> void:
	var falta := datos.segundos_huida - sim.segundos_huyendo()
	modulate.a = clampf(falta / 0.5, 0.0, 1.0)


func _diana_en_agua(diana: Vector2) -> bool:
	if not datos.se_va_con_agua:
		return false
	return EnemigosEnMapa.hay_agua_cerca(get_parent(), diana)


## La hoja del artista si existe; si no, la temporal. Un enjambre son varias
## abejas: un Sprite2D por cada una.
func _armar_sprites() -> void:
	var ruta := datos.sprite if datos.sprite != "" and ResourceLoader.exists(datos.sprite) else datos.sprite_temporal
	var textura: Texture2D = load(ruta) if ruta != "" and ResourceLoader.exists(ruta) else null
	var base: Sprite2D = $Sprite2D
	_sprites = [base]
	for i in datos.cuantos - 1:
		var otra := base.duplicate() as Sprite2D
		add_child(otra)
		_sprites.append(otra)
	for sprite in _sprites:
		sprite.texture = textura
		sprite.hframes = datos.cuadros
		if textura:
			var alto := textura.get_height()
			sprite.offset = Vector2(0, -alto / 2.0) if not datos.vuela else Vector2(0, -10)


func _animar() -> void:
	var caminando := velocity.length() > 1.0
	var cuadros := datos.cuadros_caminar if caminando or datos.vuela else maxi(1, datos.cuadros - datos.cuadros_caminar)
	var primero := 0 if caminando or datos.vuela else datos.cuadros_caminar
	if primero >= datos.cuadros:
		primero = 0
	for i in _sprites.size():
		var sprite := _sprites[i]
		sprite.frame = primero + (int(_tiempo * datos.cuadros_por_segundo) + i) % maxi(1, cuadros)
		sprite.flip_h = mirando.x < 0.0
		if _sprites.size() > 1:
			# Las abejas del enjambre revolotean alrededor del centro.
			var fase := float(i) * 2.1
			sprite.position = Vector2(sin(_tiempo * 5.0 + fase) * 6.0, cos(_tiempo * 4.0 + fase * 1.3) * 4.0).round()
