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
## Hoja con las etapas de crecimiento, una fila por cultivo y la última es "lista".
@export var etapas: Texture2D
@export var fila_en_hoja: int = 0
@export var numero_de_etapas: int = 5
## Tamaño de cada cuadro de la hoja. El pie de la mata va centrado abajo, sobre su
## casilla: una mata de 32x48 (el plátano) se sale 8 px a cada lado.
@export var tamano_cuadro := Vector2i(16, 32)
## Casillas alrededor donde no puede haber otra mata del mismo cultivo (1: las 8
## vecinas). 0: se siembra pegado. Otros cultivos sí pueden ir al lado.
@export var separacion: int = 0
## Cuánto cambia la fertilidad de la casilla en cada cosecha (suelo vivo): el maíz
## y la papa la gastan, el fríjol (leguminosa) la devuelve. Para validar con Diana.
@export_range(-50, 50) var efecto_suelo: int = 0
## Golpes de hacha para tumbar la mata (0: el hacha no le hace nada).
@export var golpes_hacha: int = 0
## Golpes de machete para tumbarla (0: el machete no le hace nada). El plátano se
## tumba de un machetazo, más rápido que con el hacha.
@export var golpes_machete: int = 0
## Lo que devuelve la mata tumbada (id de un ItemData; el colino del plátano).
@export var al_tumbar: StringName = &""


## Golpes que hacen falta para tumbar la mata con esa herramienta
## (ItemData.Herramienta). 0: con esa no se tumba.
func golpes_para_tumbar(herramienta: int) -> int:
	match herramienta:
		ItemData.Herramienta.HACHA:
			return golpes_hacha
		ItemData.Herramienta.MACHETE:
			return golpes_machete
	return 0


## Etapa que se dibuja según los días que lleva creciendo.
## La 0 es la semilla y la última es cuando ya se puede cosechar.
func etapa_para(dias: int) -> int:
	var ultima := numero_de_etapas - 1
	if dias >= dias_a_cosecha:
		return ultima
	return mini(ultima - 1, int(float(dias) * ultima / dias_a_cosecha))
