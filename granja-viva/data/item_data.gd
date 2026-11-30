class_name ItemData
extends Resource
## Ficha de un objeto: herramienta, semilla o producto. Un .tres por objeto en data/items/.

enum Tipo { HERRAMIENTA, SEMILLA, PRODUCTO, COLOCABLE }
enum Herramienta { NINGUNA, AZADON, REGADERA, HACHA, PICO }
## Cómo se pone en el mundo un objeto colocable.
enum Colocacion { NINGUNA, CERCA, PISO, ESCENA }

@export var id: StringName
@export var nombre: String
@export var tipo: Tipo = Tipo.PRODUCTO
@export var icono: Texture2D
## Precio al vender en la tienda, en Duraznos.
@export var precio_venta: int = 0
## Precio normal al comprarlo en la tienda, en Duraznos. 0: la tienda no lo vende.
@export var precio_compra: int = 0
## Solo herramientas: cuál es y cuánta energía gasta cada uso.
@export var herramienta: Herramienta = Herramienta.NINGUNA
@export var energia_por_uso: int = 0
## Solo semillas: qué cultivo nace.
@export var cultivo: CultivoData
## Solo colocables: cerca (se une con sus vecinas), piso (camino) o una escena (portón).
@export var colocacion: Colocacion = Colocacion.NINGUNA
@export var escena: PackedScene
