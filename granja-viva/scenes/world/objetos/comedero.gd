class_name Comedero
extends StaticBody2D
## Comedero de una instalación (el del gallinero o el pesebre del corral). Con E
## al lado y un alimento en la mano (maíz, concentrado, pasto de corte: lo que tenga
## nutrientes en su ItemData), Diana echa una unidad de la mochila. Sin alimento en
## la mano, E dice cuánto queda.
## Lo que hay adentro lo guarda la instalación de Partida.animales, no este nodo.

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
		var alimento := _alimento_en_mano()
		_aviso.text = ("E: echar %s" % alimento.nombre.to_lower()) if alimento else "E: ver comedero"


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	var alimento := _alimento_en_mano()
	if alimento:
		echar(alimento)
	else:
		EventBus.mensaje.emit(estado() + " Échele %s con el alimento en la mano." % sim().instalacion.alimento_sugerido)


## La instalación cuyo comedero es este.
func sim() -> InstalacionSim:
	return Partida.animales.instalacion(instalacion)


## Echa una unidad del alimento: la gasta de la mochila solo si entró al comedero.
func echar(alimento: ItemData) -> bool:
	var lugar := sim()
	if lugar.espacio_comedero() < 1.0:
		EventBus.mensaje.emit("El comedero está lleno.")
		return false
	if not Partida.inventario.quitar(alimento.id):
		return false
	lugar.echar_alimento(alimento)
	EventBus.mensaje.emit("−1 %s. %s" % [alimento.nombre, estado()])
	return true


## "Comedero: 2,5 de 5 (alcanza para 3 días)".
func estado() -> String:
	var lugar := sim()
	var texto := "Comedero: %s de %s" % [numero(lugar.alimento), numero(lugar.instalacion.capacidad_comedero)]
	if not lugar.esta_vacio() and lugar.alimento > 0.0:
		var dias := floori(lugar.dias_de_alimento())
		texto += " (no alcanza para un día)" if dias < 1 else " (alcanza para %d %s)" % [dias, "día" if dias == 1 else "días"]
	return texto + "."


func _alimento_en_mano() -> ItemData:
	var item := Partida.item_en_mano()
	return item if item and item.es_alimento() and Partida.inventario.cantidad(item.id) > 0 else null


func _actualizar() -> void:
	_sprite.frame = 1 if sim().alimento > 0.0 else 0


## Con una cifra decimal y coma, como se escribe en Colombia: "2,5"; "5" si es entero.
static func numero(valor: float) -> String:
	if is_equal_approx(valor, roundf(valor)):
		return str(roundi(valor))
	return ("%.1f" % valor).replace(".", ",")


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
