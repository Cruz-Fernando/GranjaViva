class_name Puerta
extends Area2D
## Zona que lleva a otro mapa cuando el jugador la pisa.

## Escena del mapa al que lleva la puerta.
@export_file("*.tscn") var mapa_destino: String
## Nombre del Marker2D, dentro de "Llegadas" del mapa destino, donde aparece el jugador.
@export var punto_llegada: String = ""
## Bandera de la historia que hace falta para pasar (un proyecto de la Junta
## terminado, por ejemplo). Vacía: siempre abierta.
@export var requiere_bandera: String = ""
## Lo que dice el HUD si Diana la pisa y todavía está cerrada.
@export_multiline var aviso_cerrada: String = ""


func _ready() -> void:
	# Al llegar a un mapa, la física todavía cree que Diana está donde estaba en
	# el mapa anterior. Si una puerta nueva cae en esas coordenadas viejas, la
	# devolvería de una vez. Por eso la puerta espera dos cuadros de física.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree():
		body_entered.connect(_al_entrar_cuerpo)


## Se puede pasar: no pide bandera o ya está.
func abierta() -> bool:
	return requiere_bandera == "" or Gente.relaciones.banderas.has(requiere_bandera)


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		if not abierta():
			if aviso_cerrada != "":
				EventBus.mensaje.emit(aviso_cerrada)
			return
		EventBus.cambio_de_mapa_pedido.emit(mapa_destino, punto_llegada)
