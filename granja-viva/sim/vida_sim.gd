class_name VidaSim
extends RefCounted
## Los corazones de Diana. Cada golpe de un enemigo quita uno; después de un golpe
## hay un momento corto en que nada le hace daño (así un enjambre no la deja sin
## corazones de una vez). Se curan solos: tras un rato sin golpes vuelve el primero
## y después uno cada poco, mientras no la golpeen otra vez. Con 0 se desmaya.
##
## No es un nodo: el que lo tiene (Partida) llama avanzar(delta) en cada cuadro.
## Los números están en VidaData (data/vida/vida.tres).

## Cambiaron los corazones (golpe, cura o día nuevo).
signal cambio(actual: int, maximo: int)
## Un golpe le quitó corazones.
signal golpeada(actual: int)
## Se le acabaron los corazones.
signal desmayada

var datos: VidaData
var maximo: int
var actual: int
## true desde que llega a 0 corazones hasta que se llena otra vez (al despertar).
var desmayo := false

## Segundos que le quedan a la invulnerabilidad del último golpe.
var _invulnerable := 0.0
## Segundos que faltan para curar el siguiente corazón.
var _espera := 0.0
## Corazones curados desde el último golpe: el primero tarda más que los demás.
var _curados := 0


func _init(p_datos: VidaData = null) -> void:
	datos = p_datos if p_datos else VidaData.new()
	maximo = datos.corazones
	actual = maximo


## Le quita [param danio] corazones. Devuelve false si no le hizo nada: está en el
## momento invulnerable de un golpe anterior o ya está desmayada.
func recibir_golpe(danio := 1) -> bool:
	if desmayo or danio <= 0 or es_invulnerable():
		return false
	actual = maxi(0, actual - danio)
	_invulnerable = datos.segundos_invulnerable
	_espera = datos.segundos_primera_cura
	_curados = 0
	cambio.emit(actual, maximo)
	golpeada.emit(actual)
	if actual == 0:
		desmayo = true
		desmayada.emit()
	return true


## Pasa el tiempo: baja la invulnerabilidad y cura si toca.
func avanzar(delta: float) -> void:
	_invulnerable = maxf(0.0, _invulnerable - delta)
	if desmayo or actual >= maximo:
		return
	_espera -= delta
	var curo := false
	while _espera <= 0.0 and actual < maximo:
		actual += 1
		_curados += 1
		_espera += datos.segundos_entre_curas
		curo = true
	if curo:
		cambio.emit(actual, maximo)


## Vuelve a tener todos los corazones (al despertar, después de dormir o desmayarse).
func llenar() -> void:
	actual = maximo
	desmayo = false
	_invulnerable = 0.0
	_espera = 0.0
	_curados = 0
	cambio.emit(actual, maximo)


func es_invulnerable() -> bool:
	return _invulnerable > 0.0


func esta_llena() -> bool:
	return actual >= maximo


## Segundos que faltan para que se cure el siguiente corazón (0 si está llena o desmayada).
func falta_para_curar() -> float:
	if desmayo or esta_llena():
		return 0.0
	return maxf(0.0, _espera)


## El corazón que sigue ya se está curando: para el dibujo "curándose" del HUD.
## Pasa durante toda la racha después del primero y en el último segundo antes de él.
func curandose() -> bool:
	if desmayo or esta_llena():
		return false
	return _curados > 0 or _espera <= 1.0
