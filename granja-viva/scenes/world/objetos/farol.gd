class_name Farol
extends StaticBody2D
## Farol de la calle: se prende al atardecer y se apaga con la mañana.
## La luz es un PointLight2D, que suma brillo encima del tinte azul de la noche.

const PRENDE := 18 * 60 + 30
const APAGA := 6 * 60 + 30

@onready var _luz: PointLight2D = $Luz


func _ready() -> void:
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	_al_cambiar_hora(TimeManager.minuto_del_dia)


static func prendido(minuto: int) -> bool:
	return minuto >= PRENDE or minuto < APAGA


func _al_cambiar_hora(minuto: int) -> void:
	_luz.enabled = prendido(minuto)
