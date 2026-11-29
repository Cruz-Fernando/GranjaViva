class_name LuzDelDia
extends CanvasModulate
## Tiñe el mundo según la hora: amanecer cálido, mediodía claro, atardecer
## naranja y noche azul. La interfaz no se tiñe porque va en otra capa.

## Hora (en minutos del día) y color en ese momento. Entre dos horas se mezcla.
const COLORES := [
	[6 * 60, Color(1.0, 0.84, 0.72)],
	[8 * 60, Color(1.0, 1.0, 1.0)],
	[16 * 60, Color(1.0, 1.0, 1.0)],
	[18 * 60, Color(1.0, 0.8, 0.62)],
	[19 * 60 + 30, Color(0.62, 0.6, 0.84)],
	[21 * 60, Color(0.42, 0.44, 0.72)],
	[26 * 60, Color(0.36, 0.38, 0.66)],
]


func _ready() -> void:
	color = color_para(TimeManager.minuto_del_dia)
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)


func _al_cambiar_hora(minuto: int) -> void:
	create_tween().tween_property(self, "color", color_para(minuto), 1.0)


static func color_para(minuto: int) -> Color:
	if minuto <= COLORES[0][0]:
		return COLORES[0][1]
	for i in range(1, COLORES.size()):
		var hasta: int = COLORES[i][0]
		if minuto <= hasta:
			var desde: int = COLORES[i - 1][0]
			var mezcla := float(minuto - desde) / float(hasta - desde)
			return (COLORES[i - 1][1] as Color).lerp(COLORES[i][1], mezcla)
	return COLORES[-1][1]
