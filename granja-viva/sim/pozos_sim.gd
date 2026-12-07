class_name PozosSim
extends RefCounted
## Cuántos peces se han sacado hoy de cada pozo del río. Cada pozo da pocos al día
## (EconomiaData.peces_por_pozo) y en la noche vuelven: así la pesca es un buen
## rato de la semana y no la forma de hacerse rica (docs/diseno/economia.md).
##
## Los pozos son nodos de un mapa y se borran al cambiar de mapa; este registro no,
## así que salir del río y volver no llena el pozo otra vez. La clave de cada pozo es
## "ruta del mapa:ruta del nodo", como en los recolectables.

var _sacados := {}  # clave -> peces sacados hoy


## Peces que todavía da hoy ese pozo, con [param limite] peces por pozo al día.
func quedan(clave: String, limite: int) -> int:
	return maxi(0, limite - int(_sacados.get(clave, 0)))


## Diana sacó un pez de ese pozo.
func sacar(clave: String) -> void:
	_sacados[clave] = int(_sacados.get(clave, 0)) + 1


## La noche: los peces vuelven a todos los pozos.
func nuevo_dia() -> void:
	_sacados.clear()


## Para el guardado: clave -> peces sacados hoy.
func guardar() -> Dictionary:
	return _sacados.duplicate()


func cargar(datos: Dictionary) -> void:
	_sacados.clear()
	for clave in datos:
		_sacados[String(clave)] = int(datos[clave])
