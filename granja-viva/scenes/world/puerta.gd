class_name Puerta
extends Area2D
## Zona que lleva a otro mapa cuando el jugador la pisa.

## Escena del mapa al que lleva la puerta.
@export_file("*.tscn") var mapa_destino: String
## Nombre del Marker2D, dentro de "Llegadas" del mapa destino, donde aparece el jugador.
@export var punto_llegada: String = ""


func _ready() -> void:
	# Al llegar a un mapa, la física todavía cree que Diana está donde estaba en
	# el mapa anterior. Si una puerta nueva cae en esas coordenadas viejas, la
	# devolvería de una vez. Por eso la puerta espera dos cuadros de física.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree():
		body_entered.connect(_al_entrar_cuerpo)


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		EventBus.cambio_de_mapa_pedido.emit(mapa_destino, punto_llegada)
