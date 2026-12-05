class_name Gallina
extends CharacterBody2D
## Una gallina del gallinero. Camina un poco, se queda quieta y picotea dentro de
## su [member zona]. De noche se echa a dormir donde esté. Con E al lado, dice su
## nombre y cómo está (síntomas, no barras).
##
## No guarda nada: su ficha es un AnimalSim de Partida.animales.gallinero.
## La crea y la quita el nodo Gallinas (gallinas.gd) del mapa.

enum Estado { QUIETA, CAMINA, PICOTEA, DUERME }

const VELOCIDAD := 14.0
## Cuadros por segundo al caminar.
const PASOS_POR_SEGUNDO := 8.0
## Columnas de gallinas.png (ver POSES_GALLINA en arte_temporal.py).
const CUADRO_QUIETA := 0
const CAMINAR: Array[int] = [1, 0, 3, 0]
## Un picotazo: baja la cabeza, pica, la sube. Cada cuadro dura 1/PASOS_POR_SEGUNDO.
const PICOTAZO: Array[int] = [4, 2, 2, 4]
const CUADRO_DORMIDA := 5
## A esta hora (minutos del día) se echan a dormir; al amanecer (6:00) se levantan.
const HORA_DE_DORMIR := 18 * 60 + 30
## Cada cuánto cacarea sola, en segundos (entre uno y otro valor).
const CACAREO_CADA := Vector2(15.0, 45.0)
## Píxeles que se le suman a su distancia en Cercania: si hay un huevo o el
## comedero al alcance, E los atiende a ellos antes que a la gallina que pasa.
const CEDER_TURNO := 20.0

## Id de su ficha (AnimalSim.id).
var id: String = ""
## Rectángulo, en coordenadas del mundo, donde puede caminar.
var zona := Rect2()

var _estado := Estado.QUIETA
var _tiempo_estado := 0.0
var _tiempo_cuadro := 0.0
var _destino := Vector2.ZERO
var _variante := 0
var _pausa_picotazo := 0.4
## Segundos para el próximo cacareo suelto (solo de día).
var _cacareo := 0.0
var _jugador: Jugador = null
var _azar := RandomNumberGenerator.new()

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	set_meta(Cercania.EXTRA, CEDER_TURNO)
	_azar.randomize()
	# Cada gallina tiene siempre el mismo color (colorada, negra o blanca).
	_variante = posmod(hash(id), _sprite.vframes)
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	_cambiar_estado(Estado.QUIETA)
	_cacareo = _azar.randf_range(5.0, CACAREO_CADA.y)
	actualizar()


func _exit_tree() -> void:
	Cercania.salir(self)


func ficha() -> AnimalSim:
	return Partida.animales.gallinero.buscar(id)


## Vuelve a leer la ficha: nombre en el aviso y color apagado si está enferma.
func actualizar() -> void:
	var animal := ficha()
	if animal == null:
		return
	_aviso.text = "E: %s" % animal.nombre
	modulate = Color(0.75, 0.75, 0.7) if animal.enfermo else Color.WHITE


## Lo que se muestra al interactuar (lo dice la ficha en palabras).
func descripcion() -> String:
	var animal := ficha()
	if animal == null:
		return ""
	return animal.descripcion(Partida.animales.gallinero.raza_de(animal))


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	EventBus.mensaje.emit(descripcion())
	Sonido.tocar_en(&"cacareo", global_position)


func _physics_process(delta: float) -> void:
	_tiempo_estado -= delta
	_tiempo_cuadro += delta
	var de_noche := TimeManager.minuto_del_dia >= HORA_DE_DORMIR
	if de_noche != (_estado == Estado.DUERME):
		_cambiar_estado(Estado.DUERME if de_noche else Estado.QUIETA)
	_cacareo -= delta
	if _cacareo <= 0.0:
		_cacareo = _azar.randf_range(CACAREO_CADA.x, CACAREO_CADA.y)
		if not de_noche:
			Sonido.tocar_en(&"cacareo", global_position)
	match _estado:
		Estado.CAMINA:
			var hacia := _destino - global_position
			if hacia.length() < 1.5 or _tiempo_estado <= 0.0:
				_cambiar_estado(Estado.PICOTEA if _azar.randf() < 0.5 else Estado.QUIETA)
			else:
				velocity = hacia.normalized() * VELOCIDAD
				move_and_slide()
				_sprite.flip_h = hacia.x < 0
				_sprite.frame = _cuadro(CAMINAR[int(_tiempo_cuadro * PASOS_POR_SEGUNDO) % CAMINAR.size()])
		Estado.PICOTEA:
			_sprite.frame = _cuadro(_cuadro_picoteando())
			if _tiempo_estado <= 0.0:
				_cambiar_estado(Estado.CAMINA)
		Estado.DUERME:
			_sprite.frame = _cuadro(CUADRO_DORMIDA)
		Estado.QUIETA:
			_sprite.frame = _cuadro(CUADRO_QUIETA)
			if _tiempo_estado <= 0.0:
				_cambiar_estado(Estado.CAMINA if _azar.randf() < 0.7 else Estado.PICOTEA)
	# Que nunca se salga del corralito, aunque la empujen.
	if zona.has_area():
		global_position = global_position.clamp(zona.position, zona.end)


func _cambiar_estado(estado: Estado) -> void:
	_estado = estado
	_tiempo_cuadro = 0.0
	match estado:
		Estado.CAMINA:
			_tiempo_estado = 4.0
			_destino = _punto_en_zona()
		Estado.PICOTEA:
			_tiempo_estado = _azar.randf_range(1.0, 2.5)
			_pausa_picotazo = _azar.randf_range(0.2, 0.6)
		Estado.QUIETA:
			_tiempo_estado = _azar.randf_range(1.0, 3.0)
			# A veces se voltea a mirar para el otro lado
			if _azar.randf() < 0.3:
				_sprite.flip_h = not _sprite.flip_h
		Estado.DUERME:
			_tiempo_estado = INF


## Picotea a ratos: un picotazo y una pausa (que cambia un poco cada vez).
func _cuadro_picoteando() -> int:
	var dura_picotazo := PICOTAZO.size() / PASOS_POR_SEGUNDO
	var ciclo := dura_picotazo + _pausa_picotazo
	var en_ciclo := fmod(_tiempo_cuadro, ciclo)
	if en_ciclo >= dura_picotazo:
		return CUADRO_QUIETA
	return PICOTAZO[int(en_ciclo * PASOS_POR_SEGUNDO)]


func _punto_en_zona() -> Vector2:
	if not zona.has_area():
		return global_position
	return Vector2(
		roundf(_azar.randf_range(zona.position.x, zona.end.x)),
		roundf(_azar.randf_range(zona.position.y, zona.end.y)))


func _cuadro(columna: int) -> int:
	return _variante * _sprite.hframes + columna


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = cuerpo
		_aviso.show()
		Cercania.entrar(self)


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		_aviso.hide()
		Cercania.salir(self)
