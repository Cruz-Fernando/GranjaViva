class_name Boniga
extends Node2D
## Una boñiga en el suelo del corral. Con E al lado va a la mochila si cabe (para
## la compostera). Las pone y las quita el nodo Bonigas (bonigas.gd) según cuántas
## tenga Partida.animales.corral.

## true desde que Diana la recoge: el nodo Bonigas ya no la cuenta.
var recogida := false
var _jugador: Jugador

@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)


func _exit_tree() -> void:
	Cercania.salir(self)


func _unhandled_input(event: InputEvent) -> void:
	if recogida or _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	recoger()


## La pasa a la mochila. Devuelve false si no cabe o si ya no hay boñigas.
func recoger() -> bool:
	if not Partida.inventario.cabe(&"boniga"):
		EventBus.mensaje.emit("La mochila está llena.")
		return false
	recogida = true
	Cercania.salir(self)
	if not Partida.animales.corral.recoger_boniga():
		queue_free()
		return false
	Partida.dar(&"boniga")
	Sonido.tocar(&"recoger_boniga")
	EventBus.mensaje.emit("+1 %s" % Partida.item(&"boniga").nombre)
	Partida.anotar_receta_compostera()
	Efectos.agachar(self)
	queue_free()
	return true


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador and not recogida:
		_jugador = cuerpo
		_aviso.show()
		Cercania.entrar(self)


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		_aviso.hide()
		Cercania.salir(self)
