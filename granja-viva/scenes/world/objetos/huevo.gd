class_name Huevo
extends Node2D
## Un huevo puesto en el gallinero. Con E al lado va a la mochila si cabe.
## Los pone y los quita el nodo Gallinas (gallinas.gd) según cuántos huevos
## tenga Partida.animales.gallinero.

## true desde que Diana lo recoge: el nodo Gallinas ya no lo cuenta.
var recogido := false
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
	if recogido or _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	recoger()


## Lo pasa a la mochila. Devuelve false si no cabe o si ya no hay huevos.
func recoger() -> bool:
	if not Partida.cabe_o_cae(&"huevo"):
		EventBus.mensaje.emit("La mochila está llena.")
		return false
	recogido = true
	Cercania.salir(self)
	var gallinero := Partida.animales.gallinero
	# Con el nidal los huevos están juntos: se recogen todos (lo que no quepa cae al suelo).
	var cuantos := 1
	if gallinero.tiene(&"nidal"):
		cuantos = gallinero.huevos
		while cuantos > 1 and not Partida.cabe_o_cae(&"huevo", cuantos):
			cuantos -= 1
	var recogidos := gallinero.recoger_huevos(cuantos)
	if recogidos == 0:
		queue_free()
		return false
	Partida.dar(&"huevo", recogidos)
	EventBus.mensaje.emit("+%d %s" % [recogidos, Partida.item(&"huevo").nombre])
	if gallinero.tiene(&"nidal"):
		Efectos.en(self, &"brillo", global_position + Vector2(0, -6))
		Efectos.agachar(self)
		Sonido.tocar(&"recoger_huevos")
	else:
		Efectos.recoger(self, global_position + Vector2(0, -6))
	queue_free()
	return true


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador and not recogido:
		_jugador = cuerpo
		_aviso.show()
		Cercania.entrar(self)


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		_aviso.hide()
		Cercania.salir(self)
