class_name Fecha
extends RefCounted
## Un día del calendario: día de la temporada, temporada y año.
##
## Es un valor: siguiente() devuelve una fecha nueva y no cambia la actual.

## Día dentro de la temporada, de 1 a 28.
var dia: int
var temporada: Calendario.Temporada
## Año de juego, empieza en 1.
var año: int


func _init(p_dia := 1, p_temporada := Calendario.Temporada.VERANO_GRANDE, p_año := 1) -> void:
	dia = p_dia
	temporada = p_temporada
	año = p_año


## Fecha del día siguiente: pasa de temporada después del día 28 y de año después de Segundas lluvias.
func siguiente() -> Fecha:
	var nueva := Fecha.new(dia + 1, temporada, año)
	if nueva.dia > Calendario.DIAS_POR_TEMPORADA:
		nueva.dia = 1
		nueva.temporada = ((temporada + 1) % Calendario.TEMPORADAS_POR_AÑO) as Calendario.Temporada
		if nueva.temporada == Calendario.Temporada.VERANO_GRANDE:
			nueva.año += 1
	return nueva


## Días contados desde el primer día del juego (el día 1 del año 1 es el 1).
func dia_total() -> int:
	var dias_por_año := Calendario.DIAS_POR_TEMPORADA * Calendario.TEMPORADAS_POR_AÑO
	return (año - 1) * dias_por_año + temporada * Calendario.DIAS_POR_TEMPORADA + dia


## El juego empieza un lunes. Como cada temporada tiene 4 semanas justas,
## el día 1 de todas las temporadas también es lunes.
func dia_de_la_semana() -> String:
	return Calendario.DIAS_SEMANA[(dia_total() - 1) % 7]


## "Verano grande · Día 5"
func texto() -> String:
	return "%s · Día %d" % [Calendario.nombre_temporada(temporada), dia]


func es_igual(otra: Fecha) -> bool:
	return dia == otra.dia and temporada == otra.temporada and año == otra.año


## Para el guardado.
func guardar() -> Dictionary:
	return {"dia": dia, "temporada": temporada, "año": año}


static func desde(datos: Dictionary) -> Fecha:
	return Fecha.new(int(datos["dia"]), int(datos["temporada"]) as Calendario.Temporada, int(datos["año"]))
