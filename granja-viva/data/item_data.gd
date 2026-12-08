class_name ItemData
extends Resource
## Ficha de un objeto: herramienta, semilla o producto. Un .tres por objeto en data/items/.
## Cualquier objeto con nutrientes (energía, proteína o fibra) sirve de alimento para
## los animales. Un ANIMAL se compra en la tienda pero nunca entra a la mochila:
## llega a su instalación (ver Partida.comprar y EventBus.animal_llega).

## ANIMAL va al final para no cambiar el número de los tipos que ya están en los .tres.
enum Tipo { HERRAMIENTA, SEMILLA, PRODUCTO, COLOCABLE, ANIMAL }
## MACHETE va al final para no cambiar el número de las que ya están en los .tres.
enum Herramienta { NINGUNA, AZADON, REGADERA, HACHA, PICO, MACHETE }
## Cómo se pone en el mundo un objeto colocable.
enum Colocacion { NINGUNA, CERCA, PISO, ESCENA }

@export var id: StringName
@export var nombre: String
@export var tipo: Tipo = Tipo.PRODUCTO
@export var icono: Texture2D
## Lo que dice la tienda y la mochila de este objeto. Vacío: se arma con los datos
## de la ficha (DescripcionItem).
@export_multiline var descripcion: String = ""
## Precio al vender en la tienda, en Duraznos.
@export var precio_venta: int = 0
## Precio normal al comprarlo en la tienda, en Duraznos. 0: la tienda no lo vende.
@export var precio_compra: int = 0
## Solo herramientas: cuál es y cuánta energía gasta cada uso.
@export var herramienta: Herramienta = Herramienta.NINGUNA
@export var energia_por_uso: int = 0
## Solo regaderas: cuántas cargas de agua le caben (1 carga riega una casilla o es
## una unidad de agua del bebedero). 0: nunca se acaba.
@export var capacidad_agua: int = 0
## Solo regaderas: el ícono cuando no le queda agua (vacío: usa el de siempre).
@export var icono_vacia: Texture2D
## Solo semillas: qué cultivo nace.
@export var cultivo: CultivoData
## Solo abonos (el compost): cuánto sube la fertilidad de una casilla arada al
## echarle uno. 0: no es abono.
@export var abono: int = 0
## Cuántas cargas vale una unidad en la compostera (fibra y pasto 1, boñiga 2).
## 0: no se composta. Para validar con Diana.
@export var cargas_compost: int = 0
## Solo colocables: cerca (se une con sus vecinas), piso (camino) o una escena (portón).
@export var colocacion: Colocacion = Colocacion.NINGUNA
@export var escena: PackedScene
## Solo colocables de escena: cuántas casillas ocupa de ancho, hacia la derecha
## de donde se pone (la compostera ocupa 2).
@export_range(1, 4) var ancho: int = 1
## Solo animales: la raza del animal que llega al comprarlo.
@export var raza: RazaData
## Solo mejoras de animales (nidal, tolva, flotador): lo que hace al ponerlo con E en
## el comedero o el bebedero. Se gasta al ponerlo.
@export var mejora: MejoraData
## Bandera de la historia (en Gente.relaciones.banderas) que hace falta para que la
## tienda lo venda. Vacío: siempre. Ejemplo: el cuajo, con "receta_cuajada".
@export var requiere_bandera: String = ""

@export_group("Nutrientes (alimento)")
## Energía de una unidad como alimento (Mcal de energía metabolizable por kg).
## 0 en los tres nutrientes: no es alimento. Valores para validar con Diana.
@export_range(0.0, 10.0, 0.01) var energia: float = 0.0
## Proteína cruda (fracción: 0,09 = 9 %). Para validar con Diana.
@export_range(0.0, 1.0, 0.005) var proteina: float = 0.0
## Fibra (fracción). Para validar con Diana.
@export_range(0.0, 1.0, 0.005) var fibra: float = 0.0


## La tienda lo puede vender con esas banderas de la historia.
func disponible(banderas: Dictionary) -> bool:
	return requiere_bandera == "" or bool(banderas.get(requiere_bandera, false))


## Sirve para llenar un comedero.
func es_alimento() -> bool:
	return energia > 0.0 or proteina > 0.0 or fibra > 0.0
