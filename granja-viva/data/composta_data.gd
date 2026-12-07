class_name CompostaData
extends Resource
## Los números de la compostera (docs/diseno/instalaciones/compostera.md). Lo que
## vale cada material está en su ficha (ItemData.cargas_compost). El compostaje real
## tarda de 2 a 3 meses; aquí va comprimido. Todo para validar con Diana.

## Cargas de material que le caben.
@export_range(1, 100) var capacidad: int = 10
## Puntos que necesita para estar listo. Cada noche suma 1, o 2 si se volteó hace poco.
@export_range(1, 100) var puntos_para_madurar: int = 14
## Cuántos días cuenta una volteada (el día que se voltea y los siguientes).
@export_range(1, 14) var dias_que_dura_volteo: int = 3
## Cargas que hacen falta para 1 compost.
@export_range(1, 10) var cargas_por_compost: int = 2
@export_multiline var notas: String = "Valores de juego, para validar con Diana."
