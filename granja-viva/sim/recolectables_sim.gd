class_name RecolectablesSim
extends RefCounted
## Recuerda qué día se cosechó cada planta del mundo (arbustos, frutales, silvestres)
## para saber cuándo vuelve a dar.
##
## Las plantas son nodos de un mapa y se borran al cambiar de mapa; este registro
## no, así que al volver la mora sigue sin fruta hasta que pasen sus días.
## La clave de cada planta es "ruta del mapa:ruta del nodo".

var _cosechada_el := {}


func cosechar(clave: String, dia: int) -> void:
	_cosechada_el[clave] = dia


func esta_lista(clave: String, dia: int, dias_para_volver: int) -> bool:
	if not _cosechada_el.has(clave):
		return true
	return dia - _cosechada_el[clave] >= dias_para_volver


## true si la planta da en esa temporada. Sin temporadas, da todo el año.
static func da_en(temporada: Calendario.Temporada, temporadas: Array) -> bool:
	return temporadas.is_empty() or temporada in temporadas


## Para el SaveManager: el estado como diccionario simple.
func guardar() -> Dictionary:
	return _cosechada_el.duplicate()


func cargar(datos: Dictionary) -> void:
	_cosechada_el = datos.duplicate()
