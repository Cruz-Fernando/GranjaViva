class_name EncargosData
extends Resource
## Las reglas generales de los encargos de los vecinos: cuántos puede tener Diana
## a la vez y cada cuánto llegan pedidos nuevos. Un solo .tres
## (data/encargos/encargos.tres) que carga el autoload Metas. Lo de cada encargo
## (qué pide, plazo, pago) va en su EncargoData, en data/encargos/pedidos/.

## De dónde sale cada número y qué falta validar.
@export_multiline var notas: String = ""

## Encargos aceptados que puede tener Diana a la vez.
@export_range(1, 10) var maximo_activos: int = 3
## Pedidos publicados (en el tablero de la tienda y en la radio) que esperan a que
## Diana los acepte. No llegan más mientras haya estos.
@export_range(1, 10) var maximo_ofrecidos: int = 2
## Probabilidad de que llegue un pedido nuevo cada mañana (si cabe).
@export_range(0.0, 1.0, 0.01) var probabilidad_pedido: float = 0.7
## Días que un pedido sigue publicado sin que nadie lo acepte.
@export_range(1, 28) var dias_publicado: int = 3
## Días que espera un vecino para volver a pedir lo mismo después de que se
## cumplió, venció o Diana le dijo que no.
@export_range(0, 56) var dias_para_repetir: int = 5

@export_group("Feria de fin de temporada")
## El último día de cada temporada hay feria: Diana le lleva a Don Efraín
## [member feria_cantidad] de un mismo producto de su finca y la Junta se los
## compra a [member feria_premio] veces el precio de la tienda (primer puesto).
## Se gana una vez por feria.
@export_range(1, 99) var feria_cantidad: int = 5
@export_range(1.0, 3.0, 0.05) var feria_premio: float = 1.5
## Cariño que sube con Don Efraín al ganar.
@export var feria_carino: int = 3
## Los productos que se pueden llevar (id de data/items/). Si lleva varios, se
## lleva el que más vale.
@export var feria_productos: Array[StringName] = []
