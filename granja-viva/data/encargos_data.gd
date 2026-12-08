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
