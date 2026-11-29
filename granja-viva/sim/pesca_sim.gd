class_name PescaSim
extends RefCounted
## Las reglas de una pesca: Diana lanza, espera el pique y jala a tiempo.
##
## No sabe nada de escenas ni de teclas: el PuntoPesca le pasa el tiempo con
## avanzar() y le avisa cuando Diana jala. Así se puede probar sin abrir el juego.

enum Estado { ESPERANDO, PICANDO, ATRAPADO, ESCAPADO }

## Segundos que puede tardar en picar.
const ESPERA_MINIMA := 1.5
const ESPERA_MAXIMA := 4.5
## Segundos que dura el pique: si Diana no jala en ese tiempo, el pez se va.
const VENTANA_MINIMA := 0.45
const VENTANA_MAXIMA := 0.9

var estado := Estado.ESPERANDO
## El pez que está por picar.
var pez: StringName

var _espera: float
var _ventana: float
var _tiempo := 0.0


## [param peces] es {id del pez: peso}; un pez con peso 3 sale tres veces más que uno con 1.
func _init(peces: Dictionary, azar: RandomNumberGenerator) -> void:
	pez = _elegir_pez(peces, azar)
	_espera = azar.randf_range(ESPERA_MINIMA, ESPERA_MAXIMA)
	_ventana = azar.randf_range(VENTANA_MINIMA, VENTANA_MAXIMA)


func avanzar(segundos: float) -> void:
	_tiempo += segundos
	if estado == Estado.ESPERANDO and _tiempo >= _espera:
		estado = Estado.PICANDO
		_tiempo = 0.0
	elif estado == Estado.PICANDO and _tiempo >= _ventana:
		estado = Estado.ESCAPADO


## Diana jala la caña. Si el pez está picando lo atrapa; si no, lo espanta.
func jalar() -> void:
	if estado == Estado.PICANDO:
		estado = Estado.ATRAPADO
	elif estado == Estado.ESPERANDO:
		estado = Estado.ESCAPADO


func termino() -> bool:
	return estado == Estado.ATRAPADO or estado == Estado.ESCAPADO


static func _elegir_pez(peces: Dictionary, azar: RandomNumberGenerator) -> StringName:
	var total := 0
	for id in peces:
		total += peces[id]
	var tiro := azar.randi_range(1, total)
	for id in peces:
		tiro -= peces[id]
		if tiro <= 0:
			return id
	return peces.keys()[0]
