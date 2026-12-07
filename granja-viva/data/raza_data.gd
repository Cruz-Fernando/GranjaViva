class_name RazaData
extends Resource
## Ficha de una raza: la plantilla con que nace o llega cada animal. Un .tres por
## raza en data/breeds/ (gallina_criolla.tres; blanco_orejinegro.tres para Lucero,
## la vaca de leche). AnimalSim, GallineroSim y CorralSim leen estos números cada noche.
##
## La producción del día sigue la fórmula del diseño (docs/diseno.md, "Sistema de
## zootecnia"): Producción = Potencial × Nutrición × Salud × Bienestar, con cada
## factor de 0 a 1. Lo demás (cuánto come, cuánto baja la salud sin agua...) son
## valores de juego que NO salen de una fuente: todos están "para validar con Diana".
## La lista de lo pendiente va en [member notas] para que se vea en el Inspector.

@export var id: StringName
## Especie: &"gallina" o &"vaca". Dice en qué instalación vive y qué escena la dibuja.
@export var especie: StringName = &"gallina"
@export var nombre: String
## Nombres para los animales que llegan sin nombre. Se reparten sin repetir.
@export var nombres: PackedStringArray = []
## Qué está pendiente de validar con Diana y de dónde salió cada número.
@export_multiline var notas: String = ""

@export_group("Producción")
## Id del objeto que da (huevo; leche para la vaca). Si tiene calidad, el objeto que
## llega a la mochila es "<producto>_<calidad>" (leche_buena).
@export var producto: StringName = &"huevo"
## Potencial genético: lo que produce en un día perfecto (nutrición, salud y bienestar en 1).
## Menos de 1 se lee como probabilidad (0,6 = 60 % de poner un huevo); la parte entera
## son unidades seguras (6,5 litros = 6 seguros y 50 % de uno más). Para validar con Diana.
@export_range(0.0, 50.0, 0.01) var potencial: float = 0.6
## Edad desde la que produce. Los animales comprados llegan con esta edad.
## Para validar con Diana.
@export_range(0, 2000) var edad_produccion_dias: int = 150
## Calidad del producto (docs/diseno.md: corriente, buena, excelente). Sale del cuidado:
## nutrición × salud × bienestar del animal la noche que produjo. Desde este valor es
## "buena". Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var umbral_calidad_buena: float = 0.6
## Desde este valor de nutrición × salud × bienestar es "excelente". Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var umbral_calidad_excelente: float = 0.85

@export_group("Nutrición")
## Unidades de alimento (un objeto de la mochila) que come al día. Para validar con Diana.
@export_range(0.0, 50.0, 0.01) var consumo_diario: float = 0.12
## Unidades de agua que toma al día. Para validar con Diana.
@export_range(0.0, 100.0, 0.01) var agua_diaria: float = 0.25
## Energía que necesita en la ración (mismas unidades que ItemData.energia).
## 0: no la exige. Para validar con Diana.
@export_range(0.0, 10.0, 0.01) var energia_requerida: float = 0.0
## Proteína que necesita en la ración (fracción, 0,16 = 16 %). Con menos, la postura cae.
## 0: no la exige. Para validar con Diana.
@export_range(0.0, 1.0, 0.005) var proteina_requerida: float = 0.0
## Fibra que necesita en la ración (fracción). 0: no la exige (las gallinas).
## Para validar con Diana.
@export_range(0.0, 1.0, 0.005) var fibra_requerida: float = 0.0
## Qué tanto se acerca la nutrición a la ración de cada día (1: de una vez; 0,5: la mitad
## del camino). Hace que la condición del animal cambie despacio. Para validar con Diana.
@export_range(0.05, 1.0, 0.05) var ajuste_nutricion: float = 0.5
## Debajo de esta nutrición el animal está desnutrido y su salud baja. Para validar con Diana.
@export_range(0.0, 1.0, 0.05) var nutricion_minima: float = 0.5

@export_group("Salud")
## Si la salud baja de aquí, el animal enferma. Para validar con Diana.
@export_range(0.0, 1.0, 0.05) var umbral_enfermedad: float = 0.4
## Días seguidos de cuidado (comida, agua y buena nutrición) para curarse. Para validar con Diana.
@export_range(1, 30) var dias_para_recuperarse: int = 3
## Cuánto sube la salud cada día bien cuidado. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var salud_sube_con_cuidado: float = 0.1
## Cuánto baja la salud un día sin comer. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var salud_baja_sin_comida: float = 0.15
## Cuánto baja la salud un día sin agua. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var salud_baja_sin_agua: float = 0.2
## Cuánto baja la salud cada día desnutrido. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var salud_baja_desnutricion: float = 0.05

@export_group("Bienestar")
## Cuánto sube el bienestar cada día sin hambre, sin sed y sin enfermedad. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var bienestar_sube_con_cuidado: float = 0.1
## Cuánto baja el bienestar un día con hambre. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var bienestar_baja_sin_comida: float = 0.2
## Cuánto baja el bienestar un día con sed. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var bienestar_baja_sin_agua: float = 0.25
## Cuánto baja el bienestar cada día enfermo. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var bienestar_baja_enfermo: float = 0.1

@export_group("Ordeño")
## Solo animales de leche. Cada noche que la leche del día se queda sin ordeñar
## (docs/historia.md, labores: "riesgo de mastitis si no se ordeña"), la salud baja
## esto. 0: no se ordeña (las gallinas). Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var salud_baja_sin_ordeno: float = 0.0
## Probabilidad de mastitis por cada noche seguida sin ordeñar: con 0,2 es 20 % la
## primera noche, 40 % la segunda... Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var riesgo_mastitis_por_dia: float = 0.0

@export_group("Reproducción")
## Días que dura la gestación. 0: la raza no gesta en el juego (las gallinas).
## El diseño dice que una vaca gesta en una temporada de juego (28 días).
@export_range(0, 400) var dias_gestacion: int = 0
## Nombres para las crías que nacen en la finca, en orden (la primera de Lucero es
## Aurora, docs/historia.md). Si se acaban, se usan los de [member nombres].
@export var nombres_crias: PackedStringArray = []
## Días que la cría solo toma leche de la madre: no come del pesebre ni bebe del
## bebedero. Para validar con Diana.
@export_range(0, 400) var dias_lactancia: int = 0
## Litros de la leche de la madre que se toma la cría cada noche mientras lacta:
## esos no quedan para ordeñar. Para validar con Diana.
@export_range(0, 20) var leche_para_cria: int = 0
## Cuánto baja la salud de una cría que no tomó calostro su primer día (el diseño:
## "crías que necesitan calostro el primer día"). Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var salud_baja_sin_calostro: float = 0.0
## Cuánto baja su bienestar ese día. Para validar con Diana.
@export_range(0.0, 1.0, 0.01) var bienestar_baja_sin_calostro: float = 0.0


## La calidad de lo que produce según qué tan bien está (nutrición × salud × bienestar):
## &"corriente", &"buena" o &"excelente".
func calidad(indice: float) -> StringName:
	if indice >= umbral_calidad_excelente:
		return &"excelente"
	if indice >= umbral_calidad_buena:
		return &"buena"
	return &"corriente"


## Qué tan bien le sirve una ración, de 0 a 1: el nutriente que más falte manda.
## Si la raza no exige un nutriente, ese no cuenta. Sin exigencias, cualquier ración sirve.
func factor_racion(energia: float, proteina: float, fibra: float) -> float:
	var factor := 1.0
	if energia_requerida > 0.0:
		factor = minf(factor, energia / energia_requerida)
	if proteina_requerida > 0.0:
		factor = minf(factor, proteina / proteina_requerida)
	if fibra_requerida > 0.0:
		factor = minf(factor, fibra / fibra_requerida)
	return clampf(factor, 0.0, 1.0)
