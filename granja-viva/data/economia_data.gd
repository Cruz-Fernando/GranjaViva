class_name EconomiaData
extends Resource
## Números de la economía que no son de un objeto: cuánto paga el cajón de envío
## y los límites de la pesca. Un solo .tres en data/economia/ (economia.tres) que
## carga Partida. Las cuentas están en docs/diseno/economia.md.
##
## El orden de precios del juego: cajón (80 %) < tienda de Aurelio (90 a 110 %,
## según el cariño; ver TiendaSim) < encargos < mercado y cooperativa (Fase 2 y 3).

## De dónde sale cada número y qué falta validar.
@export_multiline var notas: String = ""

@export_group("Cajón de envío")
## Parte del precio de venta que paga el cajón: la chiva de Yeison lo recoge en la
## madrugada y cobra el flete. Decidido por el usuario el 05/12/2026: 0,8.
@export_range(0.0, 1.0, 0.01) var pago_cajon: float = 0.8
