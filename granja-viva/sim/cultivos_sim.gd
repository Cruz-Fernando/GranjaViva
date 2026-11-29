class_name CultivosSim
extends RefCounted
## Estado de la tierra de la finca: qué casillas están aradas, regadas y sembradas.
##
## No sabe nada de escenas ni de dibujos. El nodo Campo del mapa lo dibuja y
## Partida le avisa cuando termina el día para que los cultivos crezcan.

## Alguna casilla cambió y hay que volver a dibujarla.
signal cambio(celda: Vector2i)


## Una casilla arada de la finca.
class Parcela:
	var mojada := false
	var cultivo: CultivoData = null
	## Días regados que lleva creciendo.
	var dias := 0


var _parcelas := {}  # Vector2i -> Parcela


func esta_arada(celda: Vector2i) -> bool:
	return _parcelas.has(celda)


func parcela(celda: Vector2i) -> Parcela:
	return _parcelas.get(celda)


func celdas() -> Array:
	return _parcelas.keys()


func arar(celda: Vector2i) -> bool:
	if esta_arada(celda):
		return false
	_parcelas[celda] = Parcela.new()
	cambio.emit(celda)
	return true


## Devuelve la casilla a pasto (con el pico). Solo si no tiene nada sembrado.
func desarar(celda: Vector2i) -> bool:
	var p := parcela(celda)
	if p == null or p.cultivo != null:
		return false
	_parcelas.erase(celda)
	cambio.emit(celda)
	return true


func regar(celda: Vector2i) -> bool:
	var p := parcela(celda)
	if p == null or p.mojada:
		return false
	p.mojada = true
	cambio.emit(celda)
	return true


func sembrar(celda: Vector2i, cultivo: CultivoData) -> bool:
	var p := parcela(celda)
	if p == null or p.cultivo != null:
		return false
	p.cultivo = cultivo
	p.dias = 0
	cambio.emit(celda)
	return true


func esta_lista(celda: Vector2i) -> bool:
	var p := parcela(celda)
	return p != null and p.cultivo != null and p.dias >= p.cultivo.dias_a_cosecha


## Cosecha si está lista y devuelve el cultivo cosechado (o null).
## Los que rebrotan se quedan sembrados y vuelven a crecer.
func cosechar(celda: Vector2i) -> CultivoData:
	if not esta_lista(celda):
		return null
	var p := parcela(celda)
	var cosechado := p.cultivo
	if cosechado.rebrota_cada > 0:
		p.dias = cosechado.dias_a_cosecha - cosechado.rebrota_cada
	else:
		p.cultivo = null
		p.dias = 0
	cambio.emit(celda)
	return cosechado


## Pasa la noche: crece lo que se regó (o lo que mojó la lluvia) y la tierra se seca.
func nuevo_dia(llovio := false) -> void:
	for celda in _parcelas:
		var p: Parcela = _parcelas[celda]
		if p.cultivo != null and (p.mojada or llovio):
			p.dias += 1
		p.mojada = llovio
		cambio.emit(celda)
