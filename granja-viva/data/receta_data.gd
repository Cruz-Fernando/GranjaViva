class_name RecetaData
extends Resource
## Receta para fabricar algo en la mochila. Una por archivo en data/recetas/.

@export var resultado: StringName
@export var cantidad: int = 1
## Ingredientes: id del objeto -> cuántos se gastan.
@export var ingredientes: Dictionary = {}
