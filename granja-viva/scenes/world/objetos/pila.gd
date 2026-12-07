class_name Pila
extends StaticBody2D
## La pila de la abuela (docs/diseno/instalaciones/pila.md): el tanque de cemento
## del patio, con agua de la quebrada. Llena la regadera gratis y hasta el tope:
## con E teniéndola en la mano, o usándola de frente (C o clic), que lo atiende
## MapaFinca porque la pila tiene da_agua(). En la Fase 1 el agua no se acaba.
## Ocupa 2x2 casillas y solo choca en la fila de abajo; el origen es el centro
## del borde de abajo.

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


func _process(_delta: float) -> void:
	if _jugador:
		_aviso.text = "E: llenar la regadera" if _regadera_en_mano() else "La pila de la abuela"


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	var regadera := _regadera_en_mano()
	if regadera:
		Partida.llenar_regadera(regadera)
	else:
		EventBus.mensaje.emit("La pila de la abuela. Todavía le llega agua.")


## Aquí se llena la regadera (lo pregunta MapaFinca al usarla de frente).
func da_agua() -> bool:
	return true


func _regadera_en_mano() -> ItemData:
	var item := Partida.item_en_mano()
	return item if item and item.herramienta == ItemData.Herramienta.REGADERA else null


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = cuerpo
		_aviso.show()
		Cercania.entrar(self)


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		_aviso.hide()
		Cercania.salir(self)
