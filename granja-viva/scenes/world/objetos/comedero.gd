class_name Comedero
extends StaticBody2D
## Comedero de una instalación (el del gallinero o el pesebre del corral). Con E
## al lado y un alimento en la mano (maíz, concentrado, pasto de corte: lo que tenga
## nutrientes en su ItemData), Diana echa una unidad de la mochila. Sin alimento en
## la mano, E dice cuánto queda.
## Con una mejora en la mano (el comedero de tolva, el nidal), E la pone: ver
## poner_mejora_en_mano(), que usa también el bebedero.
## Lo que hay adentro lo guarda la instalación de Partida.animales, no este nodo.
## Con la tolva puesta cambia de dibujo: comedero_tolva.png, 3 cuadros de 16x32
## (vacío, a medias, lleno).

const TEXTURA_TOLVA := preload("res://assets/sprites/temporal/comedero_tolva.png")
const OFFSET_TOLVA := Vector2(0, -16)

## De qué instalación es (InstalacionData.id): &"gallinero" o &"corral".
@export var instalacion: StringName = &"gallinero"

var _jugador: Jugador
# El dibujo de la escena, para el comedero sin tolva.
var _textura_normal: Texture2D
var _offset_normal: Vector2
var _cuadros_normal: int

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	_textura_normal = _sprite.texture
	_offset_normal = _sprite.offset
	_cuadros_normal = _sprite.hframes
	Partida.animales.cambio.connect(_actualizar)
	_actualizar()


func _exit_tree() -> void:
	Cercania.salir(self)


func _process(_delta: float) -> void:
	if _jugador:
		var alimento := _alimento_en_mano()
		var mejora := mejora_en_mano(&"comedero")
		if mejora:
			_aviso.text = "E: poner %s" % mejora.nombre.to_lower()
		else:
			_aviso.text = ("E: echar %s" % alimento.nombre.to_lower()) if alimento else "E: ver comedero"


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	if poner_mejora_en_mano(sim(), &"comedero"):
		return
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
	if instalacion == &"gallinero":
		Sonido.tocar_en(&"grano", global_position)
	EventBus.mensaje.emit("−1 %s. %s" % [alimento.nombre, estado()])
	return true


## "Comedero: 2,5 de 5 (alcanza para 3 días)".
func estado() -> String:
	var lugar := sim()
	var nombre := "Comedero de tolva" if lugar.tiene(&"comedero_tolva") else "Comedero"
	var texto := "%s: %s de %s" % [nombre, numero(lugar.alimento), numero(lugar.capacidad_comedero())]
	if not lugar.esta_vacio() and lugar.alimento > 0.0:
		var dias := floori(lugar.dias_de_alimento())
		texto += " (no alcanza para un día)" if dias < 1 else " (alcanza para %d %s)" % [dias, "día" if dias == 1 else "días"]
	return texto + "."


func _alimento_en_mano() -> ItemData:
	var item := Partida.item_en_mano()
	return item if item and item.es_alimento() and Partida.inventario.cantidad(item.id) > 0 else null


func _actualizar() -> void:
	var lugar := sim()
	if lugar.tiene(&"comedero_tolva"):
		_sprite.texture = TEXTURA_TOLVA
		_sprite.hframes = 3
		_sprite.offset = OFFSET_TOLVA
		_sprite.frame = cuadro_tolva(lugar.alimento, lugar.capacidad_comedero())
	else:
		_sprite.texture = _textura_normal
		_sprite.hframes = _cuadros_normal
		_sprite.offset = _offset_normal
		_sprite.frame = 1 if lugar.alimento > 0.0 else 0


## Cuadro del comedero de tolva: 0 vacío, 1 con menos de la mitad, 2 con la mitad o más.
static func cuadro_tolva(alimento: float, capacidad: float) -> int:
	if alimento <= 0.0:
		return 0
	return 1 if alimento < capacidad / 2.0 else 2


## El objeto con mejora que Diana tiene en la mano, si se pone en [param donde]
## (&"comedero" o &"bebedero"), o null.
static func mejora_en_mano(donde: StringName) -> ItemData:
	var item := Partida.item_en_mano()
	if item == null or item.mejora == null or Partida.inventario.cantidad(item.id) <= 0:
		return null
	return item if item.mejora.se_pone_en in [&"", donde] else null


## Si Diana tiene en la mano una mejora que va en [param donde], la pone en
## [param lugar] y la gasta de la mochila (o dice por qué no). Devuelve true si
## había una mejora en la mano (E ya quedó atendida).
static func poner_mejora_en_mano(lugar: InstalacionSim, donde: StringName) -> bool:
	var item := mejora_en_mano(donde)
	if item == null:
		return false
	if lugar.tiene(item.mejora.id):
		EventBus.mensaje.emit("Aquí ya hay %s." % item.mejora.nombre.to_lower())
	elif not lugar.acepta_mejora(item.mejora):
		EventBus.mensaje.emit("%s no sirve aquí." % item.nombre)
	elif Partida.inventario.quitar(item.id):
		lugar.poner_mejora(item.mejora)
		EventBus.mensaje.emit("Listo: %s puesto en el %s." % [item.mejora.nombre.to_lower(), lugar.instalacion.nombre.to_lower()])
	return true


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
