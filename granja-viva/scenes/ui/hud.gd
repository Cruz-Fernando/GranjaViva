extends CanvasLayer
## Interfaz fija en pantalla: reloj, energía, corazones (CorazonesHud), barra de objetos, mensajes y el fundido al dormir.

const DURACION_FUNDIDO := 1.2
const DURACION_MENSAJE := 2.5

var _tween_mensaje: Tween

@onready var _fecha: Label = %Fecha
@onready var _hora: Label = %Hora
@onready var _fundido: ColorRect = %Fundido
@onready var _energia: ProgressBar = %Energia
@onready var _mensaje: Label = %Mensaje
@onready var _dinero: Label = %Dinero


func _ready() -> void:
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	TimeManager.dia_empezado.connect(_al_empezar_dia)
	Partida.energia.cambio.connect(_al_cambiar_energia)
	Partida.ranura_cambiada.connect(_al_cambiar_ranura)
	EventBus.mensaje.connect(mostrar_mensaje)
	Partida.dinero_cambiado.connect(_al_cambiar_dinero)
	_al_cambiar_dinero(Partida.dinero)
	_actualizar_reloj()
	_al_cambiar_energia(Partida.energia.actual, Partida.energia.maximo)
	_mensaje.modulate.a = 0.0
	# Los corazones de Diana, arriba a la izquierda (debajo de las ventanas).
	var corazones := CorazonesHud.new()
	corazones.name = "Corazones"
	add_child(corazones)
	move_child(corazones, 0)


func mostrar_mensaje(texto: String) -> void:
	_mensaje.text = texto
	if _tween_mensaje:
		_tween_mensaje.kill()
	_mensaje.modulate.a = 1.0
	_tween_mensaje = create_tween()
	_tween_mensaje.tween_interval(DURACION_MENSAJE)
	_tween_mensaje.tween_property(_mensaje, "modulate:a", 0.0, 0.5)


func _al_cambiar_hora(_minuto: int) -> void:
	_actualizar_reloj()


func _al_empezar_dia(_fecha_nueva: Fecha) -> void:
	_actualizar_reloj()
	# Amanece: la pantalla empieza en negro y se aclara poco a poco.
	_fundido.color.a = 1.0
	create_tween().tween_property(_fundido, "color:a", 0.0, DURACION_FUNDIDO)


func _al_cambiar_energia(actual: int, maximo: int) -> void:
	_energia.max_value = maximo
	_energia.value = actual


func _al_cambiar_dinero(dinero: int) -> void:
	_dinero.text = Partida.formatear_dinero(dinero)


func _al_cambiar_ranura(_indice: int) -> void:
	var item := Partida.item_en_mano()
	if item:
		mostrar_mensaje(item.nombre)


func _actualizar_reloj() -> void:
	var fecha := TimeManager.fecha
	_fecha.text = fecha.texto()
	_hora.text = "%s · %s" % [fecha.dia_de_la_semana(), TimeManager.hora_texto()]
