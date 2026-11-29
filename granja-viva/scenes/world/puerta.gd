class_name Puerta
extends Area2D
## Zona que lleva a otro mapa cuando el jugador la pisa.

## Escena del mapa al que lleva la puerta.
@export_file("*.tscn") var mapa_destino: String
## Nombre del Marker2D, dentro de "Llegadas" del mapa destino, donde aparece el jugador.
@export var punto_llegada: String = ""


func _ready() -> void:
	body_entered.connect(_al_entrar_cuerpo)


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		EventBus.cambio_de_mapa_pedido.emit(mapa_destino, punto_llegada)
