class_name InstalacionData
extends Resource
## Ficha de una instalación para animales: el gallinero y el corral de Lucero.
## Un .tres por instalación en data/instalaciones/. Dice cuántos animales caben
## y cuánto guardan el comedero y el bebedero.
## Todos los números son de juego, para validar con Diana (ver [member notas]).

@export var id: StringName
@export var nombre: String
## Especie que vive aquí (&"gallina", &"vaca").
@export var especie: StringName = &"gallina"
## Qué se le echa al comedero, para el aviso ("maíz o concentrado", "pasto de corte").
@export var alimento_sugerido: String = "maíz o concentrado"
## Qué está pendiente de validar con Diana.
@export_multiline var notas: String = ""
## Animales que caben sin hacinamiento. Para validar con Diana.
@export_range(1, 100) var capacidad: int = 8
## Unidades de alimento que caben en el comedero. Para validar con Diana.
@export_range(1.0, 200.0, 0.5) var capacidad_comedero: float = 5.0
## Unidades de agua que caben en el bebedero (la regadera lo llena). Para validar con Diana.
@export_range(1.0, 500.0, 0.5) var capacidad_bebedero: float = 4.0
## Boñigas que pueden quedar en el suelo sin recoger (sale una por noche que el
## animal comió). 0: no deja boñiga. Para validar con Diana.
@export_range(0, 20) var max_bonigas: int = 0
## Solo con puerta (el gallinero): cuánto baja el bienestar (0 a 1) de cada animal
## la noche después de un día entero encerrado. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var bienestar_baja_encerradas: float = 0.0
