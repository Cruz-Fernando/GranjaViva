class_name MejoraData
extends Resource
## Ficha de una mejora de una instalación de animales: el nidal, el comedero de tolva
## y el kit de flotador. Un .tres por mejora en data/mejoras/, con el nombre del id
## (nidal.tres). El objeto que la trae (ItemData.mejora) se compra o se fabrica, va a
## la mochila y se pone con E en el comedero o el bebedero; se gasta al ponerlo.
## En la Fase 1 no se quita. La instalación guarda los ids (InstalacionSim.mejoras).
##
## Las fichas de diseño están en docs/diseno/mejoras/. Todos los números son de
## juego, para validar con Diana (ver [member notas]).

const CARPETA := "res://data/mejoras/"

@export var id: StringName
@export var nombre: String
## Dónde se puede poner: &"gallinero", &"corral" o vacío si sirve en las dos.
@export var instalacion: StringName = &""
## En qué se pone con E: &"comedero", &"bebedero" o vacío si en cualquiera de los dos
## de la instalación (el nidal va "dentro del gallinero").
@export var se_pone_en: StringName = &""
## Qué está pendiente de validar con Diana.
@export_multiline var notas: String = ""

@export_group("Efectos")
## Unidades de alimento que le suma al comedero (la tolva: 5 → 20). Para validar con Diana.
@export_range(0.0, 200.0, 0.5) var capacidad_comedero_extra: float = 0.0
## Cada noche, antes de que los animales beban, el bebedero se llena solo (el flotador).
@export var llena_bebedero: bool = false
## Noches que aguantan los huevos sin recoger antes de dañarse (0: no cambia; sin
## nidal es 1). Para validar con Diana.
@export_range(0, 7) var noches_huevos: int = 0
## Bienestar extra cada noche que el animal esté bien cuidado (anidar). Para validar con Diana.
@export_range(0.0, 1.0, 0.005) var bienestar_extra: float = 0.0


## La ficha de una mejora por su id, o null si no existe.
static func por_id(id_mejora: StringName) -> MejoraData:
	var ruta := CARPETA + String(id_mejora) + ".tres"
	return load(ruta) if ResourceLoader.exists(ruta) else null


## Sirve en esa instalación (&"gallinero", &"corral").
func sirve_en(id_instalacion: StringName) -> bool:
	return instalacion == &"" or instalacion == id_instalacion
