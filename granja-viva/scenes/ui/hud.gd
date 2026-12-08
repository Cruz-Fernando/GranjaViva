extends CanvasLayer
## Interfaz fija en pantalla y lo que la ordena (ver "Interfaz" en docs/arte/GUIA_ESTILO.md):
## arriba a la izquierda el panel Estado (corazones y energía), arriba a la derecha el
## Reloj (fecha y clima, hora, plata) y debajo de él el espacio libre para los
## objetivos; abajo al centro la barra y encima los avisos en fila; el indicador de
## acción (IndicadorAccion) sobre lo que Diana tiene cerca; abajo a la izquierda la
## ayuda de teclas (AyudaTeclas). También el fundido al dormir.

const DURACION_FUNDIDO := 1.2
## Lo que tarda en desvanecerse el último aviso de la fila.
const DESVANECER_MENSAJE := 0.5

## Los avisos que llegan juntos se ven uno tras otro (ver ColaMensajes).
var cola := ColaMensajes.new()

@onready var _fecha: Label = %Fecha
@onready var _hora: Label = %Hora
@onready var _fundido: ColorRect = %Fundido
@onready var _energia: ProgressBar = %Energia
@onready var _texto_energia: Label = %TextoEnergia
@onready var _dia: Label = %Dia
@onready var _hueco_corazones: Control = %HuecoCorazones
@onready var _mensaje: Label = %Mensaje
@onready var _dinero: Label = %Dinero


func _ready() -> void:
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)
	TimeManager.dia_empezado.connect(_al_empezar_dia)
	Partida.energia.cambio.connect(_al_cambiar_energia)
	Partida.ranura_cambiada.connect(_al_cambiar_ranura)
	EventBus.mensaje.connect(mostrar_mensaje)
	EventBus.mensaje_importante.connect(mostrar_mensaje.bind(true))
	Partida.dinero_cambiado.connect(_al_cambiar_dinero)
	_al_cambiar_dinero(Partida.dinero)
	_actualizar_reloj()
	_al_cambiar_energia(Partida.energia.actual, Partida.energia.maximo)
	_mensaje.modulate.a = 0.0
	# El botón de la mochila de la barra abre la mochila como la tecla I.
	$Barra.mochila_pedida.connect(_abrir_mochila)
	# Los corazones de Diana, dentro del panel Estado (debajo de las ventanas).
	var corazones := CorazonesHud.new()
	corazones.name = "Corazones"
	add_child(corazones)
	move_child(corazones, $Estado.get_index() + 1)
	MetasHud.agregar_a(self)
	EventBus.vida_cambio.connect(_acomodar_corazones.unbind(2))
	_acomodar_corazones.call_deferred()


## Los corazones van sobre el hueco que les deja el panel Estado.
func _acomodar_corazones() -> void:
	var corazones: Control = $Corazones
	_hueco_corazones.custom_minimum_size = corazones.size
	await get_tree().process_frame
	corazones.position = _hueco_corazones.get_global_rect().position


func _abrir_mochila() -> void:
	if not get_tree().paused:
		$Mochila.alternar()


## Pone un aviso en la fila. [param importante]: no se descarta y dura completo.
## [param de_paso]: lo reemplaza el siguiente que llegue (el nombre de lo que hay en la mano).
func mostrar_mensaje(texto: String, importante := false, de_paso := false) -> void:
	cola.agregar(texto, importante, de_paso)
	_dibujar_mensaje()


## El último aviso que llegó (el que se verá de último). Para las pruebas.
func ultimo_mensaje() -> String:
	if not cola.pendientes.is_empty():
		return String(cola.pendientes.back()["texto"])
	return cola.texto_actual()


## El aviso de ahora y los que esperan, en orden. Para las pruebas.
func textos_en_fila() -> PackedStringArray:
	var textos: PackedStringArray = []
	if cola.hay_aviso():
		textos.append(cola.texto_actual())
	for p in cola.pendientes:
		textos.append(String(p["texto"]))
	return textos


func _process(delta: float) -> void:
	if cola.hay_aviso():
		cola.avanzar(delta)
		_dibujar_mensaje()


## El aviso de la fila en el Label; el último se desvanece al final.
func _dibujar_mensaje() -> void:
	_mensaje.text = cola.texto_actual()
	if not cola.hay_aviso():
		_mensaje.modulate.a = 0.0
	elif cola.pendientes.is_empty():
		_mensaje.modulate.a = clampf(cola.restante() / DESVANECER_MENSAJE, 0.0, 1.0)
	else:
		_mensaje.modulate.a = 1.0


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
	_texto_energia.text = str(actual)


func _al_cambiar_dinero(dinero: int) -> void:
	_dinero.text = Partida.formatear_dinero(dinero)


func _al_cambiar_ranura(_indice: int) -> void:
	var item := Partida.item_en_mano()
	if item:
		mostrar_mensaje(item.nombre, false, true)


func _actualizar_reloj() -> void:
	var fecha := TimeManager.fecha
	_fecha.text = fecha.texto()
	_hora.text = TimeManager.hora_texto()
	_dia.text = fecha.dia_de_la_semana()
