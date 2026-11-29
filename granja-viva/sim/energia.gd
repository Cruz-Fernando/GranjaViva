class_name Energia
extends RefCounted
## Energía de Diana. Trabajar la gasta y dormir la recupera.
## Sin energía no se castiga: solo no se pueden usar herramientas hasta dormir.

signal cambio(actual: int, maximo: int)

## Si se acostó después de medianoche despierta con esta fracción de la energía.
const FRACCION_TRASNOCHO := 0.7

var maximo: int
var actual: int


func _init(p_maximo := 100) -> void:
	maximo = p_maximo
	actual = p_maximo


## Gasta energía si alcanza. Devuelve false si no alcanza y no gasta nada.
func gastar(cantidad: int) -> bool:
	if cantidad > actual:
		return false
	actual -= cantidad
	cambio.emit(actual, maximo)
	return true


func recuperar_al_dormir(trasnocho: bool) -> void:
	actual = roundi(maximo * FRACCION_TRASNOCHO) if trasnocho else maximo
	cambio.emit(actual, maximo)
