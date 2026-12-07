extends StaticBody2D
## Bebedero de una instalación (el gallinero o el corral). Se llena con la regadera:
## usándola de frente (C o clic, como al regar) o con E teniéndola en la mano.
## Gasta la energía de un uso de la regadera y las cargas de agua que le falten al
## bebedero, hasta las que tenga la regadera. Sin la regadera, E dice cuánta agua queda.
## El bebedero no sirve para llenar la regadera: eso es en la quebrada o en la pila.
## Con el kit de flotador en la mano, E lo pone (Comedero.poner_mejora_en_mano) y desde
## esa noche el bebedero se llena solo.
## El agua la guarda la instalación de Partida.animales, no este nodo.
## Con el flotador cambia de dibujo: bebedero_flotador.png, del mismo tamaño
## (cuadro 0 con poca agua, 1 lleno o con la mitad o más).

const TEXTURA_FLOTADOR := preload("res://assets/sprites/temporal/bebedero_flotador.png")
## Hasta qué hora de la mañana suena el chorrito del flotador al acercarse.
const CHORRITO_HASTA := 10 * 60

## Instalación -> último día en que sonó el chorrito (una vez al día por bebedero).
static var _dia_chorrito := {}

## De qué instalación es (InstalacionData.id): &"gallinero" o &"corral".
@export var instalacion: StringName = &"gallinero"

var _jugador: Jugador
var _textura_normal: Texture2D

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	_textura_normal = _sprite.texture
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
	elif sim().bebedero_lleno():
		EventBus.mensaje.emit("El bebedero ya está lleno.")
	elif acepta_golpe(regadera):
		if Partida.energia.gastar(regadera.energia_por_uso):
			golpear()
		else:
			EventBus.mensaje.emit("Diana está muy cansada. Mejor ir a dormir.")


## Lo usa MapaFinca al usar una herramienta de frente: solo sirve la regadera,
## solo si le falta agua al bebedero y si la regadera tiene (así no gasta energía
## en balde). Con la regadera vacía avisa dónde llenarla.
func acepta_golpe(item: ItemData) -> bool:
	if item.herramienta != ItemData.Herramienta.REGADERA or sim().bebedero_lleno():
		return false
	if Partida.regaderas.esta_vacia(item):
		Partida.gastar_agua(item)  # no gasta: solo avisa
		return false
	return true


## Echa el agua de la regadera que tiene en la mano (MapaFinca ya cobró la energía).
func golpear() -> void:
	var regadera := _regadera_en_mano()
	if regadera == null:
		return
	var usadas := sim().llenar_bebedero(Partida.regaderas.disponibles(regadera))
	if usadas <= 0:
		return
	Partida.gastar_agua(regadera, usadas)
	if sim().bebedero_lleno():
		EventBus.mensaje.emit("Agua fresca en el bebedero.")
	else:
		EventBus.mensaje.emit("Se acabó el agua de la regadera. " + estado())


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
	var lugar := sim()
	if lugar.bebedero_automatico():
		_sprite.texture = TEXTURA_FLOTADOR
		_sprite.frame = 1 if lugar.agua >= lugar.instalacion.capacidad_bebedero / 2.0 else 0
	else:
		_sprite.texture = _textura_normal
		_sprite.frame = 1 if lugar.agua > 0.0 else 0


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = cuerpo
		_aviso.show()
		Cercania.entrar(self)
		_chorrito_si_toca()


## En la mañana, si el flotador llenó el bebedero, al acercarse Diana se oye el
## chorrito (una vez al día).
func _chorrito_si_toca() -> void:
	var lugar := sim()
	var hoy := TimeManager.fecha.dia_total()
	if not lugar.bebedero_automatico() or TimeManager.minuto_del_dia >= CHORRITO_HASTA or _dia_chorrito.get(instalacion, -1) == hoy:
		return
	_dia_chorrito[instalacion] = hoy
	Sonido.tocar_en(&"chorrito", global_position)


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		_aviso.hide()
		Cercania.salir(self)
