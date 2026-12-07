extends StaticBody2D
## Bebedero de una instalación (el gallinero o el corral). Se llena con la regadera:
## usándola de frente (C o clic, como al regar) o con E teniéndola en la mano.
## Gasta la energía de un uso de la regadera. Sin la regadera, E dice cuánta agua queda.
## Con el kit de flotador en la mano, E lo pone (Comedero.poner_mejora_en_mano) y desde
## esa noche el bebedero se llena solo.
## El agua la guarda la instalación de Partida.animales, no este nodo.

## De qué instalación es (InstalacionData.id): &"gallinero" o &"corral".
@export var instalacion: StringName = &"gallinero"

var _jugador: Jugador

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	Partida.animales.cambio.connect(_actualizar)
	_actualizar()


func _exit_tree() -> void:
	Cercania.salir(self)


func _process(_delta: float) -> void:
	if _jugador:
		var mejora := Comedero.mejora_en_mano(&"bebedero")
		if mejora:
			_aviso.text = "E: poner %s" % mejora.nombre.to_lower()
		else:
			_aviso.text = "E: llenar bebedero" if _regadera_en_mano() else "E: ver bebedero"


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	if Comedero.poner_mejora_en_mano(sim(), &"bebedero"):
		return
	var regadera := _regadera_en_mano()
	if regadera == null:
		EventBus.mensaje.emit(estado() + (" Con el flotador siempre está lleno." if sim().bebedero_automatico() else " Se llena con la regadera."))
	elif acepta_golpe(regadera):
		if Partida.energia.gastar(regadera.energia_por_uso):
			golpear()
		else:
			EventBus.mensaje.emit("Diana está muy cansada. Mejor ir a dormir.")
	else:
		EventBus.mensaje.emit("El bebedero ya está lleno.")


## Lo usa MapaFinca al usar una herramienta de frente: solo sirve la regadera y
## solo si le falta agua (así no gasta energía en balde).
func acepta_golpe(item: ItemData) -> bool:
	return item.herramienta == ItemData.Herramienta.REGADERA and not sim().bebedero_lleno()


## Llena el bebedero (MapaFinca ya cobró la energía).
func golpear() -> void:
	if sim().llenar_bebedero():
		EventBus.mensaje.emit("Agua fresca en el bebedero.")


func estado() -> String:
	var lugar := sim()
	return "Bebedero: %s de %s de agua." % [Comedero.numero(lugar.agua), Comedero.numero(lugar.instalacion.capacidad_bebedero)]


## La instalación cuyo bebedero es este.
func sim() -> InstalacionSim:
	return Partida.animales.instalacion(instalacion)


func _regadera_en_mano() -> ItemData:
	var item := Partida.item_en_mano()
	return item if item and item.herramienta == ItemData.Herramienta.REGADERA else null


func _actualizar() -> void:
	_sprite.frame = 1 if sim().agua > 0.0 else 0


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
