class_name ClimaData
extends Resource
## Qué tan probable es cada clima en cada temporada. Un solo .tres en data/clima/
## (clima.tres) que lee ClimaSim cada mañana para elegir el clima de pasado mañana.
##
## El año sigue el régimen bimodal de los Andes (docs/diseno.md, "El año: dos lluvias
## y dos veranos"): veranos secos y temporadas de lluvia. Los números son de juego,
## NO salen de una fuente: todos están "para validar con Diana" (ver [member notas]).

## Qué está pendiente de validar con Diana y de dónde salió cada número.
@export_multiline var notas: String = ""
## Por temporada (verano_grande, primeras_lluvias, veranillo, segundas_lluvias), el peso
## de cada clima: {"sol": 70, "nublado": 20, "lluvia": 10}. No tienen que sumar 100:
## cuentan en proporción. Para validar con Diana.
@export var probabilidades: Dictionary = {}


## El peso de [param clima] en esa temporada (0 si no está).
func peso(temporada: String, clima: String) -> float:
	return maxf(0.0, float(probabilidades.get(temporada, {}).get(clima, 0.0)))
