class_name PuertaGallinero
extends Node2D
## La puertica del gallinero de la abuela (encima del hueco del dibujo del
## gallinero). Con E se abre o se cierra: Partida.cambiar_puerta_gallinero().
## Cerrada de noche el zorro no entra; abierta, las gallinas salen a picotear al
## frente (lo dibuja el nodo Gallinas). Si se queda cerrada todo el día, baja el
## bienestar de las gallinas (GallineroSim, InstalacionData.bienestar_baja_encerradas).
## El estado se guarda con el gallinero, no aquí.
##
## puerta_gallinero.png: 2 cuadros de 20x13 (abierta, cerrada), de
## herramientas/arte_objetos.py. El nodo va como hijo del Gallinero, en la base
## de la puerta; el cuadro se corre para quedar justo encima del hueco.

const CUADRO_ABIERTA := 0
const CUADRO_CERRADA := 1
## Solo responde si Diana la mira de frente (hacia arriba): así E junto a una
## gallina o un huevo del frente del gallinero no cierra la puerta sin querer.
## Si no la mira, cede el turno en Cercania con esta distancia de más.
const SIN_MIRARLA := 1000.0

var _jugador: Jugador

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _alcance: Area2D = $Alcance


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	Partida.animales.gallinero.cambio.connect(_actualizar)
	_actualizar()


func _exit_tree() -> void:
	Cercania.salir(self)


func _process(_delta: float) -> void:
	if _jugador:
		set_meta(Cercania.EXTRA, 0.0 if la_mira(_jugador) else SIN_MIRARLA)


## Diana mira hacia la puerta (hacia arriba).
static func la_mira(jugador: Jugador) -> bool:
	return jugador.frente() == Vector2i.UP


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar") or not la_mira(_jugador):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	var cerrada := Partida.cambiar_puerta_gallinero()
	Sonido.tocar_en(&"puerta", global_position)
	EventBus.mensaje.emit(texto_al_cambiar(cerrada, TimeManager.minuto_del_dia >= Partida.datos_enemigos.minuto_noche))


## Lo que dice el HUD al abrirla o cerrarla.
static func texto_al_cambiar(cerrada: bool, de_noche: bool) -> String:
	if cerrada:
		return "Cerró el gallinero. El zorro no entra." if de_noche else "Cerró el gallinero: las gallinas se quedan adentro."
	return "Abrió el gallinero." if de_noche else "Abrió el gallinero: las gallinas salen a picotear."


func _actualizar() -> void:
	_sprite.frame = CUADRO_CERRADA if Partida.animales.gallinero.puerta_cerrada else CUADRO_ABIERTA


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = cuerpo
		Cercania.entrar(self)


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		Cercania.salir(self)
