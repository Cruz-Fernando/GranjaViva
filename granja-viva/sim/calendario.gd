class_name Calendario
extends RefCounted
## Reglas del calendario de GranjaViva: solo constantes y cálculos, sin nodos.
##
## El año sigue el clima bimodal de los Andes: dos veranos y dos temporadas de lluvia.
## Las pruebas de tests/test_calendario.gd revisan estas reglas.

enum Temporada { VERANO_GRANDE, PRIMERAS_LLUVIAS, VERANILLO, SEGUNDAS_LLUVIAS }

const NOMBRES_TEMPORADA: Array[String] = ["Verano grande", "Primeras lluvias", "Veranillo", "Segundas lluvias"]
## Los ids de cada temporada en los datos (diálogos, radio, clima).
const IDS_TEMPORADA: Array[String] = ["verano_grande", "primeras_lluvias", "veranillo", "segundas_lluvias"]
const DIAS_SEMANA: Array[String] = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]

const DIAS_POR_TEMPORADA := 28
const TEMPORADAS_POR_AÑO := 4

## Minutos contados desde las 0:00 del día. Pasada la medianoche siguen subiendo
## (1:00 a. m. es 25 * 60) para que la noche no "vuelva a empezar".
const MINUTO_DESPERTAR := 6 * 60
const MINUTO_MEDIANOCHE := 24 * 60
## A las 2:00 a. m. Diana se queda dormida donde esté.
const MINUTO_LIMITE := 26 * 60
## El reloj avanza de 10 en 10 minutos.
const PASO_MINUTOS := 10


## Convierte minutos del día a texto, como "9:10 a. m." o "12:00 a. m.".
static func formatear_hora(minuto_del_dia: int) -> String:
	var hora := (minuto_del_dia / 60) % 24
	var minuto := minuto_del_dia % 60
	var sufijo := "a. m." if hora < 12 else "p. m."
	var hora_12 := hora % 12
	if hora_12 == 0:
		hora_12 = 12
	return "%d:%02d %s" % [hora_12, minuto, sufijo]


static func nombre_temporada(temporada: Temporada) -> String:
	return NOMBRES_TEMPORADA[temporada]


## "primeras_lluvias": el id que usan los datos.
static func id_temporada(temporada: Temporada) -> String:
	return IDS_TEMPORADA[temporada]
