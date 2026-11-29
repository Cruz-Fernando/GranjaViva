class_name TerrenoBloqueado
extends StaticBody2D
## Un pedazo de la finca que todavía no es de Diana. Un lindero lo cierra y un
## letrero dice cuánto cuesta; con E junto al letrero se compra con Duraznos.
## Al comprarlo desaparece el lindero y el terreno queda libre para despejar.

## Nombre interno, único en la finca (se guarda en Partida.finca).
@export var id: StringName
@export var nombre := "Terreno"
@export var precio := 1000
## Tamaño en casillas. La posición del nodo es la esquina de arriba a la izquierda.
@export var tamano := Vector2i(8, 8)
## Casilla del letrero, relativa a la esquina.
@export var letrero_en := Vector2i(0, 0)

var _jugador_cerca := false

@onready var _lindero: TileMapLayer = $Lindero
@onready var _forma: CollisionShape2D = $CollisionShape2D
@onready var _letrero: Node2D = $Letrero
@onready var _aviso: Label = $Letrero/Aviso


func _ready() -> void:
	if Partida.finca.esta_desbloqueado(id):
		queue_free()
		return
	var area := Vector2(tamano * 16)
	var rect := RectangleShape2D.new()
	rect.size = area
	_forma.shape = rect
	_forma.position = area / 2
	_dibujar_lindero()
	_letrero.position = Vector2(letrero_en * 16) + Vector2(8, 16)
	_aviso.text = "E: comprar %s (%s)" % [nombre, Partida.formatear_dinero(precio)]
	_aviso.hide()
	var alcance: Area2D = $Letrero/Alcance
	alcance.body_entered.connect(func(c: Node2D) -> void: if c is Jugador: _mostrar_aviso(true))
	alcance.body_exited.connect(func(c: Node2D) -> void: if c is Jugador: _mostrar_aviso(false))


func _unhandled_input(event: InputEvent) -> void:
	if _jugador_cerca and event.is_action_pressed("interactuar"):
		get_viewport().set_input_as_handled()
		comprar()


func comprar() -> void:
	if not Partida.gastar_dinero(precio):
		EventBus.mensaje.emit("Faltan %s para comprar %s." % [Partida.formatear_dinero(precio - Partida.dinero), nombre])
		return
	Partida.finca.desbloquear(id)
	EventBus.mensaje.emit("¡%s ya es parte de la finca!" % nombre)
	queue_free()


func _mostrar_aviso(si: bool) -> void:
	_jugador_cerca = si
	_aviso.visible = si


## Cerca alrededor de todo el terreno, con la misma madera que construye Diana.
func _dibujar_lindero() -> void:
	var borde: Array[Vector2i] = []
	for x in tamano.x:
		borde.append(Vector2i(x, 0))
		borde.append(Vector2i(x, tamano.y - 1))
	for y in range(1, tamano.y - 1):
		borde.append(Vector2i(0, y))
		borde.append(Vector2i(tamano.x - 1, y))
	borde.erase(letrero_en)
	_lindero.set_cells_terrain_connect(borde, 0, MapaFinca.TERRAIN_CERCA)
