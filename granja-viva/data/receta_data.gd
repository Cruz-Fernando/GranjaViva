class_name RecetaData
extends Resource
## Receta para fabricar algo en la mochila. Una por archivo en data/recetas/.
## Si [member requiere_bandera] no está vacía, la receta se aprende: la mochila solo la
## muestra cuando esa bandera de la historia está puesta (Gente.relaciones.banderas).

@export var resultado: StringName
@export var cantidad: int = 1
## Ingredientes: id del objeto -> cuántos se gastan.
@export var ingredientes: Dictionary = {}
## Bandera de la historia que hace falta para verla. Vacío: siempre se ve.
## Ejemplos: "primera_gallina" (el nidal), "receta_cuajada" (la enseña Ruperta).
@export var requiere_bandera: String = ""
## Sonido al fabricarla (de res://assets/audio/). Vacío: el de siempre.
@export var sonido: StringName = &""


## Se puede usar con esas banderas de la historia.
func disponible(banderas: Dictionary) -> bool:
	return requiere_bandera == "" or bool(banderas.get(requiere_bandera, false))
