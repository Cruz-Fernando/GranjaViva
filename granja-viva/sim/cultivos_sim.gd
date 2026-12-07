class_name CultivosSim
extends RefCounted
## Estado de la tierra de la finca: qué casillas están aradas, regadas y sembradas,
## y la fertilidad de cada una (el suelo vivo, docs/diseno/cultivos/suelo_vivo.md).
##
## La fertilidad va de 0 a 100: cada cosecha la cambia según el cultivo
## (CultivoData.efecto_suelo), repetir cultivo la castiga, el compost la sube y la
## tierra vacía descansa un poco cada noche. La cosecha se multiplica según la
## banda (SueloData). Se recuerda aunque la casilla se desare.
##
## No sabe nada de escenas ni de dibujos. El nodo Campo del mapa lo dibuja y
## Partida le avisa cuando termina el día para que los cultivos crezcan.

## Alguna casilla cambió y hay que volver a dibujarla.
signal cambio(celda: Vector2i)

## Una casilla bajó de normal a cansada (o agotada). Partida pone la bandera
## "tierra_cansada" la primera vez, para que la abuela enseñe a rotar.
signal tierra_cansada(celda: Vector2i)

const FERTILIDAD_MAXIMA := 100


## Una casilla arada de la finca.
class Parcela:
	var mojada := false
	var cultivo: CultivoData = null
	## Días regados que lleva creciendo.
	var dias := 0
	## De 0 a 100 (ver SueloData).
	var fertilidad := 65
	## Lo último que se cosechó aquí (para castigar repetir el mismo cultivo).
	var ultimo_cultivo: StringName = &""


## Los números del suelo vivo. Partida pone los de data/suelo/suelo.tres; los de
## SueloData.new() son los mismos del diseño.
var suelo := SueloData.new()

var _parcelas := {}  # Vector2i -> Parcela
## Lo que se recuerda de las casillas desaradas: Vector2i -> Parcela (sin cultivo).
var _desaradas := {}


func esta_arada(celda: Vector2i) -> bool:
	return _parcelas.has(celda)


func parcela(celda: Vector2i) -> Parcela:
	return _parcelas.get(celda)


func celdas() -> Array:
	return _parcelas.keys()


## Ara la casilla. Si ya se había arado antes, vuelve con la fertilidad que tenía.
func arar(celda: Vector2i) -> bool:
	if esta_arada(celda):
		return false
	var p: Parcela = _desaradas.get(celda)
	if p:
		_desaradas.erase(celda)
	else:
		p = Parcela.new()
		p.fertilidad = suelo.fertilidad_inicial
	_parcelas[celda] = p
	cambio.emit(celda)
	return true


## Devuelve la casilla a pasto (con el pico). Solo si no tiene nada sembrado.
## Su fertilidad se recuerda, para que desarar y volver a arar no la reinicie.
func desarar(celda: Vector2i) -> bool:
	var p := parcela(celda)
	if p == null or p.cultivo != null:
		return false
	_parcelas.erase(celda)
	p.mojada = false
	_desaradas[celda] = p
	cambio.emit(celda)
	return true


## Fertilidad de la casilla, arada o no (la que nunca se aró tiene la inicial).
func fertilidad(celda: Vector2i) -> int:
	var p: Parcela = _parcelas.get(celda, _desaradas.get(celda))
	return p.fertilidad if p else suelo.fertilidad_inicial


func banda(celda: Vector2i) -> SueloData.Banda:
	return suelo.banda(fertilidad(celda))


## Echa abono (el compost) en una casilla arada, con o sin cultivo: sube la
## fertilidad hasta 100. Devuelve false si no está arada o ya está en 100.
func abonar(celda: Vector2i, cuanto: int) -> bool:
	var p := parcela(celda)
	if p == null or cuanto <= 0 or p.fertilidad >= FERTILIDAD_MAXIMA:
		return false
	p.fertilidad = mini(FERTILIDAD_MAXIMA, p.fertilidad + cuanto)
	cambio.emit(celda)
	return true


## Cuánto da la cosecha lista de la casilla según su fertilidad: la cantidad de la
## ficha por el factor de la banda; la parte entera es segura y lo que sobra es
## probabilidad (2 × 1,25 = 2 seguras y 50 % de una más). Nunca menos de 1.
## Se pregunta antes de cosechar(), que es la que cambia la fertilidad.
func cantidad_de_cosecha(celda: Vector2i, azar: RandomNumberGenerator = null) -> int:
	var p := parcela(celda)
	if p == null or p.cultivo == null:
		return 0
	var exacta := p.cultivo.cantidad_cosecha * suelo.factor(p.fertilidad)
	var cantidad := floori(exacta + 0.0001)
	var sobra := exacta - cantidad
	if sobra > 0.0001 and (azar.randf() if azar else randf()) < sobra:
		cantidad += 1
	return maxi(1, cantidad)


func regar(celda: Vector2i) -> bool:
	var p := parcela(celda)
	if p == null or p.mojada:
		return false
	p.mojada = true
	cambio.emit(celda)
	return true


## Si la mata no cabe ahí por estar muy cerca de otra igual (CultivoData.separacion).
func falta_espacio(celda: Vector2i, cultivo: CultivoData) -> bool:
	var radio := cultivo.separacion if cultivo else 0
	for dy in range(-radio, radio + 1):
		for dx in range(-radio, radio + 1):
			if dx == 0 and dy == 0:
				continue
			var vecina := parcela(celda + Vector2i(dx, dy))
			if vecina and vecina.cultivo and vecina.cultivo.id == cultivo.id:
				return true
	return false


func sembrar(celda: Vector2i, cultivo: CultivoData) -> bool:
	var p := parcela(celda)
	if p == null or p.cultivo != null or falta_espacio(celda, cultivo):
		return false
	# Monocultivo: repetir lo que se acaba de cosechar gasta el suelo (no en los perennes).
	if cultivo.rebrota_cada == 0 and cultivo.id == p.ultimo_cultivo:
		_cambiar_fertilidad(celda, p, -suelo.castigo_por_repetir)
	p.cultivo = cultivo
	p.dias = 0
	cambio.emit(celda)
	return true


func esta_lista(celda: Vector2i) -> bool:
	var p := parcela(celda)
	return p != null and p.cultivo != null and p.dias >= p.cultivo.dias_a_cosecha


## Cosecha si está lista y devuelve el cultivo cosechado (o null).
## Los que rebrotan se quedan sembrados y vuelven a crecer. La fertilidad cambia
## según el cultivo (cuánto da: cantidad_de_cosecha(), antes de llamar esta).
func cosechar(celda: Vector2i) -> CultivoData:
	if not esta_lista(celda):
		return null
	var p := parcela(celda)
	var cosechado := p.cultivo
	_cambiar_fertilidad(celda, p, cosechado.efecto_suelo)
	p.ultimo_cultivo = cosechado.id
	if cosechado.rebrota_cada > 0:
		p.dias = cosechado.dias_a_cosecha - cosechado.rebrota_cada
	else:
		p.cultivo = null
		p.dias = 0
	cambio.emit(celda)
	return cosechado


## Tumba la mata con el hacha (ya recibió sus golpes) y devuelve el cultivo que
## había (o null). La casilla queda arada y vacía.
func tumbar(celda: Vector2i) -> CultivoData:
	var p := parcela(celda)
	if p == null or p.cultivo == null:
		return null
	var tumbado := p.cultivo
	p.cultivo = null
	p.dias = 0
	cambio.emit(celda)
	return tumbado


## Pasa la noche: crece lo que se regó (o lo que mojó la lluvia), la tierra se
## seca y la vacía (arada o desarada) descansa un poco.
func nuevo_dia(llovio := false) -> void:
	for celda in _parcelas:
		var p: Parcela = _parcelas[celda]
		if p.cultivo != null and (p.mojada or llovio):
			p.dias += 1
		if p.cultivo == null:
			_descansar(p)
		p.mojada = llovio
		cambio.emit(celda)
	for celda in _desaradas:
		_descansar(_desaradas[celda])


## Suma (o resta) fertilidad entre 0 y 100 y avisa si la tierra se cansó.
func _cambiar_fertilidad(celda: Vector2i, p: Parcela, cambio_fertilidad: int) -> void:
	var antes := suelo.banda(p.fertilidad)
	p.fertilidad = clampi(p.fertilidad + cambio_fertilidad, 0, FERTILIDAD_MAXIMA)
	if antes >= SueloData.Banda.NORMAL and suelo.banda(p.fertilidad) <= SueloData.Banda.CANSADA:
		tierra_cansada.emit(celda)


func _descansar(p: Parcela) -> void:
	if p.fertilidad < suelo.descanso_hasta:
		p.fertilidad = mini(suelo.descanso_hasta, p.fertilidad + suelo.descanso_por_noche)


## Para el guardado: una entrada por casilla arada. El cultivo va por su id.
## Las desaradas que se recuerdan van con "arada": false (solo su fertilidad).
func guardar() -> Array:
	var datos := []
	for celda: Vector2i in _parcelas:
		var p: Parcela = _parcelas[celda]
		datos.append({
			"x": celda.x, "y": celda.y, "mojada": p.mojada,
			"cultivo": String(p.cultivo.id) if p.cultivo else "", "dias": p.dias,
			"fertilidad": p.fertilidad, "ultimo": String(p.ultimo_cultivo),
		})
	for celda: Vector2i in _desaradas:
		var p: Parcela = _desaradas[celda]
		datos.append({
			"x": celda.x, "y": celda.y, "arada": false,
			"fertilidad": p.fertilidad, "ultimo": String(p.ultimo_cultivo),
		})
	return datos


## [param buscar_cultivo] recibe un id y devuelve su CultivoData (o null si ya no existe).
func cargar(datos: Array, buscar_cultivo: Callable) -> void:
	var antes := _parcelas.keys()
	_parcelas.clear()
	_desaradas.clear()
	for d: Dictionary in datos:
		var p := Parcela.new()
		# Las partidas de antes del suelo vivo no traen fertilidad: la inicial.
		p.fertilidad = clampi(int(d.get("fertilidad", suelo.fertilidad_inicial)), 0, FERTILIDAD_MAXIMA)
		p.ultimo_cultivo = StringName(d.get("ultimo", ""))
		var celda := Vector2i(int(d["x"]), int(d["y"]))
		if not bool(d.get("arada", true)):
			_desaradas[celda] = p
			continue
		p.mojada = bool(d["mojada"])
		p.dias = int(d["dias"])
		if String(d["cultivo"]) != "":
			p.cultivo = buscar_cultivo.call(StringName(d["cultivo"]))
		_parcelas[celda] = p
	for celda in antes + _parcelas.keys():
		cambio.emit(celda)
