extends CanvasLayer
## Interfaz fija en pantalla: el reloj con la fecha y el fundido al dormir.

const DURACION_FUNDIDO := 1.2

@onready var _fecha: Label = %Fecha
@onready var _hora: Label = %Hora
@onready var _fundido: ColorRect = %Fundido


func _ready() -> void:
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	TimeManager.dia_empezado.connect(_al_empezar_dia)
	_actualizar()


func _al_cambiar_hora(_minuto: int) -> void:
	_actualizar()


func _al_empezar_dia(_fecha_nueva: Fecha) -> void:
	_actualizar()
	# Amanece: la pantalla empieza en negro y se aclara poco a poco.
	_fundido.color.a = 1.0
	create_tween().tween_property(_fundido, "color:a", 0.0, DURACION_FUNDIDO)


func _actualizar() -> void:
	var fecha := TimeManager.fecha
	_fecha.text = fecha.texto()
	_hora.text = "%s · %s" % [fecha.dia_de_la_semana(), TimeManager.hora_texto()]
