class_name CultivoData
extends Resource
## Ficha de un cultivo. Cada cultivo es un archivo .tres en data/crops/
## y sus números se ajustan desde el Inspector, sin tocar código.

@export var id: StringName
@export var nombre: String
## Días regados que necesita para estar listo la primera vez.
@export var dias_a_cosecha: int = 10
## 0 si se cosecha una sola vez; si no, días que tarda en volver a estar listo.
@export var rebrota_cada: int = 0
## Producto que se recoge al cosechar (id de un ItemData).
@export var producto: StringName
@export var cantidad_cosecha: int = 1
## Hoja con las etapas de crecimiento: cuadros de 16x32, la última es "lista".
@export var etapas: Texture2D
@export var fila_en_hoja: int = 0
@export var numero_de_etapas: int = 5


## Etapa que se dibuja según los días que lleva creciendo.
## La 0 es la semilla y la última es cuando ya se puede cosechar.
func etapa_para(dias: int) -> int:
	var ultima := numero_de_etapas - 1
	if dias >= dias_a_cosecha:
		return ultima
	return mini(ultima - 1, int(float(dias) * ultima / dias_a_cosecha))
