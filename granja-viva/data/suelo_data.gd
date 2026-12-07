class_name SueloData
extends Resource
## Los números del suelo vivo (docs/diseno/cultivos/suelo_vivo.md): la fertilidad
## de 0 a 100 de cada casilla, sus cuatro bandas y cuánto se recupera sola.
## Lo que gasta o devuelve cada cultivo está en su ficha (CultivoData.efecto_suelo)
## y lo que sube el compost en la suya (ItemData.abono).
## Todos son valores de juego para validar con Diana (y con alguien de agronomía).

## Bandas de fertilidad, de la peor a la mejor.
enum Banda { AGOTADA, CANSADA, NORMAL, RICA }

## Fertilidad de una casilla que se ara por primera vez (tierra que descansó años).
@export_range(0, 100) var fertilidad_inicial: int = 65
## Lo que se recupera cada noche una casilla arada y vacía (o desarada)...
@export_range(0, 20) var descanso_por_noche: int = 1
## ...hasta este tope: descansando no llega a rica.
@export_range(0, 100) var descanso_hasta: int = 65
## Lo que se pierde al sembrar lo mismo que se cosechó la última vez en la casilla
## (monocultivo: plagas y enfermedades del suelo). No aplica a los que rebrotan.
@export_range(0, 50) var castigo_por_repetir: int = 10
## Desde qué fertilidad empieza cada banda: cansada, normal y rica (agotada es lo de abajo).
@export_range(0, 100) var desde_cansada: int = 20
@export_range(0, 100) var desde_normal: int = 45
@export_range(0, 100) var desde_rica: int = 75
## Cuánto se multiplica la cosecha en cada banda: agotada, cansada, normal y rica.
@export var factor_cosecha: PackedFloat32Array = PackedFloat32Array([0.5, 0.75, 1.0, 1.25])
@export_multiline var notas: String = "Todos los números son de juego, para validar con Diana."


func banda(fertilidad: int) -> Banda:
	if fertilidad >= desde_rica:
		return Banda.RICA
	if fertilidad >= desde_normal:
		return Banda.NORMAL
	if fertilidad >= desde_cansada:
		return Banda.CANSADA
	return Banda.AGOTADA


func factor(fertilidad: int) -> float:
	return factor_cosecha[banda(fertilidad)]


## Lo que dice Diana al mirar la tierra.
static func texto(b: Banda) -> String:
	match b:
		Banda.RICA:
			return "Tierra rica."
		Banda.NORMAL:
			return "Tierra buena."
		Banda.CANSADA:
			return "Tierra cansada: le vendría bien fríjol o compost."
	return "Tierra agotada: necesita fríjol o compost para volver a dar."
