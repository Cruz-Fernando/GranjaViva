extends Node
## Reloj del juego: lleva la hora y la fecha, y avisa a los demás sistemas.
##
## Un día va de 6:00 a. m. a medianoche en unos 14 minutos reales. Se puede
## seguir despierto hasta las 2:00 a. m.; a esa hora Diana se queda dormida.
## Cuando el día termina se emite dia_terminado: ahí correrá la simulación
## de animales y cultivos, una sola vez por día y no en cada frame.

## Cada 10 minutos de juego.
signal hora_cambiada(minuto_del_dia: int)
## Justo antes de pasar al día siguiente, con la fecha del día que termina.
signal dia_terminado(fecha: Fecha)
## Al despertar, con la fecha del día nuevo.
signal dia_empezado(fecha: Fecha)
signal temporada_cambiada(temporada: Calendario.Temporada)

## Segundos reales que dura el tramo de 6:00 a. m. a medianoche.
const SEGUNDOS_REALES_POR_DIA := 14.0 * 60.0

var fecha := Fecha.new()
var minuto_del_dia := Calendario.MINUTO_DESPERTAR
## Si es false el reloj no avanza (menús, diálogos, escenas).
var corriendo := true
## true si la última noche se acostó después de medianoche. Lo usará la energía.
var trasnocho := false

var _segundos_por_paso: float
var _acumulado := 0.0


func _ready() -> void:
	var pasos_por_dia := (Calendario.MINUTO_MEDIANOCHE - Calendario.MINUTO_DESPERTAR) / Calendario.PASO_MINUTOS
	_segundos_por_paso = SEGUNDOS_REALES_POR_DIA / pasos_por_dia


func _process(delta: float) -> void:
	if not corriendo:
		return
	_acumulado += delta
	while _acumulado >= _segundos_por_paso:
		_acumulado -= _segundos_por_paso
		avanzar_minutos(Calendario.PASO_MINUTOS)


func avanzar_minutos(minutos: int) -> void:
	minuto_del_dia += minutos
	if minuto_del_dia >= Calendario.MINUTO_LIMITE:
		dormir()
		return
	hora_cambiada.emit(minuto_del_dia)


## Termina el día y despierta al siguiente a las 6:00 a. m.
func dormir() -> void:
	trasnocho = minuto_del_dia > Calendario.MINUTO_MEDIANOCHE
	dia_terminado.emit(fecha)

	var temporada_anterior := fecha.temporada
	fecha = fecha.siguiente()
	minuto_del_dia = Calendario.MINUTO_DESPERTAR
	_acumulado = 0.0

	if fecha.temporada != temporada_anterior:
		temporada_cambiada.emit(fecha.temporada)
	dia_empezado.emit(fecha)
	hora_cambiada.emit(minuto_del_dia)


func hora_texto() -> String:
	return Calendario.formatear_hora(minuto_del_dia)


## Para el guardado.
func guardar() -> Dictionary:
	return {"fecha": fecha.guardar(), "minuto": minuto_del_dia, "trasnocho": trasnocho}


## Deja el reloj en la fecha y la hora guardadas. Solo avisa hora_cambiada:
## no es un día ni una temporada nuevos, así que nada se simula otra vez.
func cargar(datos: Dictionary) -> void:
	fecha = Fecha.desde(datos["fecha"])
	minuto_del_dia = int(datos.get("minuto", Calendario.MINUTO_DESPERTAR))
	trasnocho = bool(datos.get("trasnocho", false))
	_acumulado = 0.0
	hora_cambiada.emit(minuto_del_dia)
