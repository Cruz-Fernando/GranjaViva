class_name Horarios
extends RefCounted
## Dónde está cada personaje a cada hora, según data/personajes/horarios.json.

var lugares := {}
var _personajes := {}

const DIAS := {"Lunes": "lunes", "Martes": "martes", "Miércoles": "miercoles", "Jueves": "jueves",
	"Viernes": "viernes", "Sábado": "sabado", "Domingo": "domingo"}


func cargar(ruta: String) -> void:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if datos is Dictionary:
		lugares = datos.get("lugares", {})
		_personajes = datos.get("personajes", {})


## "Miércoles" -> "miercoles", como lo escriben los horarios y los diálogos.
static func dia_clave(dia_de_la_semana: String) -> String:
	return DIAS.get(dia_de_la_semana, dia_de_la_semana.to_lower())


## Id del lugar donde está a esa hora, o "" si no se ve (en su casa, de viaje...).
func lugar_de(id: StringName, dia: String, hora: float, banderas: Dictionary = {}) -> String:
	var horario: Dictionary = _personajes.get(String(id), {})
	if horario.is_empty():
		return ""
	if horario.has("requiere_bandera") and not banderas.has(horario["requiere_bandera"]):
		return ""
	var lista: Array = horario.get(dia, horario.get("semana", []))
	var lugar: Variant = null
	for tramo: Array in lista:
		if hora >= float(tramo[0]):
			lugar = tramo[1]
	return lugar if lugar is String else ""


func ubicacion(lugar: String) -> Dictionary:
	return lugares.get(lugar, {})
