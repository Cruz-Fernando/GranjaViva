class_name PuntoPesca
extends Area2D
## Pozo de trucha en el río. Parada en la orilla, Diana lanza con E, espera
## el pique (el aviso cambia a "¡Pica!") y jala con E a tiempo.
##
## Las reglas están en PescaSim; este nodo solo pasa el tiempo, lee la tecla
## y muestra qué pasa.

## Peces de este pozo y qué tan seguido salen: {id: peso}.
@export var peces := {&"trucha": 3, &"capitan": 1}
## Nombres para el aviso al atrapar.
@export var nombres := {&"trucha": "Trucha", &"capitan": "Capitán"}
## Cuando exista la misión de Julián, la caña será un objeto que hay que tener.
@export var requiere_cana := false

var _jugador: Jugador
var _pesca: PescaSim
var _azar := RandomNumberGenerator.new()

@onready var _aviso: Label = $Aviso
@onready var _ondas: Sprite2D = $Ondas
@onready var _animacion: Timer = $Animacion


func _ready() -> void:
	_aviso.hide()
	_azar.randomize()
	body_entered.connect(_al_entrar_cuerpo)
	body_exited.connect(_al_salir_cuerpo)
	_animacion.timeout.connect(func() -> void: _ondas.frame = 1 - _ondas.frame)


func _exit_tree() -> void:
	Cercania.salir(self)
	_soltar_jugador()


func _process(delta: float) -> void:
	if _pesca == null:
		return
	_pesca.avanzar(delta)
	if _pesca.estado == PescaSim.Estado.PICANDO:
		_aviso.text = "¡Pica! E"
		_ondas.scale = Vector2(1.5, 1.5)
	elif _pesca.termino():
		_terminar()


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if _pesca:
		get_viewport().set_input_as_handled()
		_pesca.jalar()
		_terminar()
	elif Cercania.es_el_mas_cercano(self, _jugador):
		get_viewport().set_input_as_handled()
		_lanzar()


func _lanzar() -> void:
	if requiere_cana and not _tiene_cana():
		_avisar("Necesitas una caña de pesca")
		return
	_pesca = PescaSim.new(peces, _azar)
	_aviso.text = "..."
	# Diana se queda quieta mientras pesca.
	_jugador.set_physics_process(false)


func _terminar() -> void:
	if _pesca.estado == PescaSim.Estado.ATRAPADO:
		_dar_a_diana(_pesca.pez)
	else:
		_avisar("Se escapó")
	_pesca = null
	_ondas.scale = Vector2.ONE
	_aviso.text = "E: pescar"
	_soltar_jugador()


func _soltar_jugador() -> void:
	if is_instance_valid(_jugador):
		_jugador.set_physics_process(true)


## Igual que en Recolectable: Partida y "mensaje" se buscan por nombre
## mientras llega el trabajo de la Fase 1.
func _dar_a_diana(pez: StringName) -> void:
	var partida := get_node_or_null("/root/Partida")
	if partida and "inventario" in partida:
		partida.inventario.agregar(pez, 1)
	_avisar("+1 " + nombres.get(pez, String(pez)))


func _tiene_cana() -> bool:
	var partida := get_node_or_null("/root/Partida")
	return partida != null and partida.inventario.cantidad(&"cana_pesca") > 0


func _avisar(texto: String) -> void:
	if EventBus.has_signal("mensaje"):
		EventBus.emit_signal("mensaje", texto)
	else:
		print(texto)


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = cuerpo
		Cercania.entrar(self)
		_aviso.text = "E: pescar"
		_aviso.show()


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador and _pesca == null:
		_jugador = null
		Cercania.salir(self)
		_aviso.hide()
