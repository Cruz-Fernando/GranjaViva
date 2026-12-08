class_name TableroAnuncios
extends Node2D
## Un tablero de corcho para leer con E: el de encargos en la tienda de Don
## Aurelio (lo que piden los vecinos) o el de la Junta en la casa comunal (los
## proyectos de la vereda). Emite EventBus.tablero_pedido y la ventana
## VentanaTablero (scenes/ui/ventana_tablero.gd) lo muestra.
## El dibujo es un tablero de pie (tablero_junta.png) con un cuerpo pequeño en las patas.

## &"encargos" o &"junta".
@export var tipo: StringName = &"encargos"
## En la casa comunal el corcho de la pared ya está dibujado: ahí no se ve el de
## pie ni choca, solo pone el alcance y el aviso.
@export var mostrar_sprite := true

var _jugador: Jugador

@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	$Sprite2D.visible = mostrar_sprite
	if not mostrar_sprite:
		$Cuerpo.queue_free()
		# Sin el tablero de pie el aviso va más abajo, sobre el corcho de la pared.
		_aviso.offset_top += 24
		_aviso.offset_bottom += 24
	_aviso.text = "E: leer el tablero de la Junta" if tipo == &"junta" else "E: leer el tablero de encargos"
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)


func _exit_tree() -> void:
	Cercania.salir(self)


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	EventBus.tablero_pedido.emit(tipo)


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = cuerpo
		Cercania.entrar(self)
		_aviso.show()


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		Cercania.salir(self)
		_aviso.hide()
