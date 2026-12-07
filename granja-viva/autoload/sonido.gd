extends Node
## Efectos de sonido cortos. Los .wav salen de herramientas/sonidos.py.
##
## Uso: Sonido.tocar(&"azadon")              en cualquier parte, se oye igual
##      Sonido.tocar_en(&"cacareo", posicion) se oye más pasito si está lejos de Diana
##
## Cada vez el tono cambia un poquito para que no canse. Si un sonido no existe o
## no se pudo cargar, no pasa nada. Sin ventana (--headless, las pruebas) todo se
## hace igual menos sonar: el audio de mentiras de Godot nunca suelta lo que toca
## y al salir avisaría que quedaron recursos en uso.
## Además escucha unas señales globales: la plata que entra o sale (monedas),
## el cambio de mapa (puerta) y el fin del día (dormir).
##
## Música: Sonido.poner_musica(&"finca_dia") / Sonido.quitar_musica(). Sola,
## suena la del día al aire libre y se apaga despacio bajo techo (escucha
## EventBus.mapa_cargado). Las piezas salen de herramientas/musica.py y van en
## bucle (el bucle está en su .import).

const CARPETA := "res://assets/audio/"
## Cuántos sonidos pueden sonar a la vez.
const VOCES := 8
const VOCES_EN_EL_MUNDO := 6
## El tono varía al azar entre 1 - VARIACION y 1 + VARIACION.
const VARIACION_TONO := 0.06
## Ajuste de volumen por sonido, en dB (los que se repiten mucho, más bajito).
const VOLUMEN := {
	&"pasos": -16.0,
	&"dialogo": -14.0,
	&"regar": -6.0,
	&"cacareo": -6.0,
	&"mugido": -4.0,
	&"dormir": -4.0,
}
## El mismo sonido no se repite antes de esto (segundos): evita que se amontone.
const SEPARACION_MINIMA := 0.04
## Más allá de esta distancia (px) los sonidos del mundo ya no se oyen.
const DISTANCIA_MAXIMA := 260.0
## Al arrancar se carga la partida y cambia la plata: eso no suena.
const SILENCIO_AL_ARRANCAR_MS := 800
const CARPETA_MUSICA := "res://assets/audio/musica/"
## La música va por debajo de los efectos.
const VOLUMEN_MUSICA := -14.0
const MUSICA_APAGADA := -40.0
## Segundos que tarda la música en entrar o en irse.
const FUNDIDO := 1.5
const MUSICA_DEL_DIA := &"finca_dia"

var _sonidos := {}  # StringName -> AudioStream (o null si no se pudo cargar)
var _voces: Array[AudioStreamPlayer] = []
var _voces_mundo: Array[AudioStreamPlayer2D] = []
var _siguiente := 0
var _siguiente_mundo := 0
var _ultima_vez := {}  # StringName -> segundos
var _azar := RandomNumberGenerator.new()
var _dinero := 0
var _mudo := false
var _musica: AudioStreamPlayer
var _musica_actual := &""
var _fundido: Tween


func _ready() -> void:
	# Que suene también con el juego en pausa (mochila, tienda).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mudo = DisplayServer.get_name() == "headless"
	_azar.randomize()
	for i in VOCES:
		var voz := AudioStreamPlayer.new()
		add_child(voz)
		_voces.append(voz)
	for i in VOCES_EN_EL_MUNDO:
		var voz := AudioStreamPlayer2D.new()
		voz.max_distance = DISTANCIA_MAXIMA
		add_child(voz)
		_voces_mundo.append(voz)
	_musica = AudioStreamPlayer.new()
	_musica.volume_db = MUSICA_APAGADA
	add_child(_musica)
	EventBus.mapa_cargado.connect(_al_cargar_mapa)
	_dinero = Partida.dinero
	Partida.dinero_cambiado.connect(_al_cambiar_dinero)
	EventBus.cambio_de_mapa_pedido.connect(func(_ruta: String, _llegada: String) -> void: tocar(&"puerta"))
	TimeManager.dia_terminado.connect(func(_fecha: Fecha) -> void: tocar(&"dormir"))


## Al cerrar el juego se callan todos y sueltan los sonidos (si no, Godot avisa
## que quedaron recursos en uso).
func _exit_tree() -> void:
	for voz in _voces:
		voz.stop()
		voz.stream = null
	for voz in _voces_mundo:
		voz.stop()
		voz.stream = null
	_musica.stop()
	_musica.stream = null
	_sonidos.clear()


## Toca un sonido (el nombre del .wav sin extensión).
func tocar(nombre: StringName) -> void:
	var stream := _preparar(nombre)
	if stream == null:
		return
	var voz := _voces[_siguiente]
	_siguiente = (_siguiente + 1) % _voces.size()
	_sonar(voz, nombre, stream)


## Toca un sonido que sale de un punto del mundo: más pasito lejos de Diana.
func tocar_en(nombre: StringName, donde: Vector2) -> void:
	var stream := _preparar(nombre)
	if stream == null:
		return
	var voz := _voces_mundo[_siguiente_mundo]
	_siguiente_mundo = (_siguiente_mundo + 1) % _voces_mundo.size()
	voz.global_position = donde
	_sonar(voz, nombre, stream)


## El stream listo para sonar, o null si no hay o si sonó hace muy poco.
func _preparar(nombre: StringName) -> AudioStream:
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - float(_ultima_vez.get(nombre, -1.0)) < SEPARACION_MINIMA:
		return null
	if not _sonidos.has(nombre):
		var ruta := CARPETA + String(nombre) + ".wav"
		_sonidos[nombre] = load(ruta) if ResourceLoader.exists(ruta) else null
	if _sonidos[nombre] == null:
		return null
	_ultima_vez[nombre] = ahora
	return _sonidos[nombre]


func _sonar(voz: Node, nombre: StringName, stream: AudioStream) -> void:
	voz.stream = stream
	voz.volume_db = VOLUMEN.get(nombre, 0.0)
	voz.pitch_scale = 1.0 + _azar.randf_range(-VARIACION_TONO, VARIACION_TONO)
	if not _mudo:
		voz.play()


func _al_cambiar_dinero(dinero: int) -> void:
	var cambio := dinero != _dinero
	_dinero = dinero
	if cambio and Time.get_ticks_msec() > SILENCIO_AL_ARRANCAR_MS:
		tocar(&"monedas")


## Pone una pieza de música en bucle (el nombre del .wav de assets/audio/musica/),
## entrando despacio. Si ya está sonando, la deja seguir.
func poner_musica(nombre: StringName) -> void:
	if _mudo or (nombre == _musica_actual and _musica.playing):
		return
	var ruta := CARPETA_MUSICA + String(nombre) + ".wav"
	if not ResourceLoader.exists(ruta):
		return
	_musica_actual = nombre
	_musica.stream = load(ruta)
	_musica.volume_db = MUSICA_APAGADA
	_musica.play()
	_fundir_a(VOLUMEN_MUSICA, false)


## Apaga la música despacio.
func quitar_musica() -> void:
	if not _musica.playing:
		return
	_musica_actual = &""
	_fundir_a(MUSICA_APAGADA, true)


func _fundir_a(volumen: float, parar: bool) -> void:
	if _fundido:
		_fundido.kill()
	_fundido = create_tween()
	_fundido.tween_property(_musica, "volume_db", volumen, FUNDIDO)
	if parar:
		_fundido.tween_callback(_musica.stop)


func _al_cargar_mapa(ruta: String) -> void:
	if Lluvia.es_al_aire_libre(ruta):
		poner_musica(MUSICA_DEL_DIA)
	else:
		quitar_musica()
