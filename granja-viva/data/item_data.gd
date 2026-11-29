class_name ItemData
extends Resource
## Ficha de un objeto: herramienta, semilla o producto. Un .tres por objeto en data/items/.

enum Tipo { HERRAMIENTA, SEMILLA, PRODUCTO }
enum Herramienta { NINGUNA, AZADON, REGADERA }

@export var id: StringName
@export var nombre: String
@export var tipo: Tipo = Tipo.PRODUCTO
@export var icono: Texture2D
## Precio al vender en la tienda, en Duraznos.
@export var precio_venta: int = 0
## Solo herramientas: cuál es y cuánta energía gasta cada uso.
@export var herramienta: Herramienta = Herramienta.NINGUNA
@export var energia_por_uso: int = 0
## Solo semillas: qué cultivo nace.
@export var cultivo: CultivoData
