class_name VidaData
extends Resource
## Números de la vida de Diana: los corazones, cuánto tarda en curarse sola y lo
## que pasa cuando se desmaya. Un solo .tres en data/vida/ (vida.tres) que carga
## Partida. Las reglas están en docs/diseno/vida_y_enemigos.md.

## De dónde sale cada número y qué falta validar.
@export_multiline var notas: String = ""

@export_group("Corazones")
## Corazones con los que empieza cada día. Decidido por el usuario el 07/12/2026: 5.
@export_range(1, 20) var corazones: int = 5
## Segundos en que ningún golpe le hace daño después de recibir uno, para que un
## enjambre no le quite todos los corazones de una vez.
@export_range(0.0, 5.0, 0.05) var segundos_invulnerable: float = 0.8

@export_group("Curación")
## Segundos sin recibir golpes hasta que se cura el primer corazón (decidido: 15).
@export_range(0.0, 120.0, 0.1) var segundos_primera_cura: float = 15.0
## Después del primero, se cura uno cada tantos segundos mientras no la golpeen (decidido: 1,3).
@export_range(0.1, 30.0, 0.1) var segundos_entre_curas: float = 1.3

@export_group("Golpe")
## Píxeles que retrocede Diana al recibir un golpe (alejándose de quien la golpeó).
@export_range(0.0, 48.0, 1.0) var retroceso: float = 10.0
## Lo que dura el retroceso, en segundos. Mientras tanto no camina.
@export_range(0.0, 0.3, 0.01) var segundos_retroceso: float = 0.12

@export_group("Desmayo")
## Con 0 corazones se desmaya: despierta en la cama de la abuela a la mañana
## siguiente con esta parte de la energía (decidido: la mitad).
@export_range(0.0, 1.0, 0.05) var fraccion_energia_desmayo: float = 0.5
## Lo que cobra la Dra. Camila por atenderla (decidido: 50 Dz). Si Diana no tiene
## tanto, paga lo que tenga; nunca queda debiendo.
@export_range(0, 1000) var cobro_desmayo: int = 50
## Ánimo "preocupada" que le queda a la abuela Inés el día después del desmayo
## (de 0 a 3; cada noche baja según su perdón). Lo leen sus diálogos.
@export_range(0.0, 3.0, 0.1) var animo_ines_desmayo: float = 1.0
## Segundos que se ve a Diana desmayada antes de pasar a la mañana siguiente.
@export_range(0.0, 5.0, 0.1) var segundos_desmayo: float = 1.2
