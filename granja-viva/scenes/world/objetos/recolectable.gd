@tool
class_name Recolectable
extends StaticBody2D
## Planta que da algo al cosecharla con E: arbustos de mora y uchuva, árboles
## frutales y plantas silvestres como guascas o hierbabuena.
##
## El sprite es una tira de dos cuadros: el 0 con fruta y el 1 sin fruta.
## Las silvestres desaparecen al recogerlas y vuelven a salir a los días.

## Id del objeto que recoge Diana (el mismo de data/items/).
@export var item_id: StringName
## Nombre de respaldo para el aviso; normalmente se usa el de la ficha del objeto.
@export var nombre_item := ""
@export_range(1, 20) var cantidad_minima := 1
@export_range(1, 20) var cantidad_maxima := 3
## Días que tarda en volver a dar después de cosecharla.
@export_range(1, 28) var dias_para_volver := 3
## Temporadas en que da. Vacío: todo el año. Fuera de temporada se ve sin fruta.
@export var temporadas: Array[Calendario.Temporada] = []
## true para las silvestres: al recogerlas no queda nada hasta que vuelvan a salir.
@export var desaparece := false
## Palabra del aviso al acercarse: "E: cosechar", "E: recoger".
@export var verbo := "cosechar"

## Registro compartido por todas las plantas: sobrevive a los cambios de mapa.
static var registro := RecolectablesSim.new()

var _jugador: Jugador

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	_aviso.hide()
	if Engine.is_editor_hint():
		return
	_aviso.text = "E: " + verbo
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	TimeManager.dia_empezado.connect(func(_fecha: Fecha) -> void: _actualizar())
	_actualizar()


func _exit_tree() -> void:
	Cercania.salir(self)


func esta_lista() -> bool:
	if not RecolectablesSim.da_en(TimeManager.fecha.temporada, temporadas):
		return false
	return registro.esta_lista(_clave(), TimeManager.fecha.dia_total(), dias_para_volver)


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not esta_lista() or not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	_cosechar()


func _cosechar() -> void:
	var cuantos := randi_range(cantidad_minima, cantidad_maxima)
	if not Partida.inventario.cabe(item_id, cuantos):
		EventBus.mensaje.emit("La mochila está llena.")
		return
	registro.cosechar(_clave(), TimeManager.fecha.dia_total())
	_dar_a_diana(cuantos)
	Efectos.recoger(self, global_position + Vector2(0, -8))
	_actualizar()


## Pone lo cosechado en el inventario y avisa en pantalla.
func _dar_a_diana(cuantos: int) -> void:
	Partida.dar(item_id, cuantos)
	var item := Partida.item(item_id)
	EventBus.mensaje.emit("+%d %s" % [cuantos, item.nombre if item else nombre_item])


func _actualizar() -> void:
	var lista := esta_lista()
	_sprite.frame = 0 if lista else 1
	_sprite.visible = lista or not desaparece
	_aviso.visible = lista and _jugador != null
	# Solo compite por la E si tiene algo que dar.
	if lista and _jugador:
		Cercania.entrar(self)
	else:
		Cercania.salir(self)


func _clave() -> String:
	var mapa := owner.scene_file_path if owner else ""
	return "%s:%s" % [mapa, owner.get_path_to(self) if owner else name]


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = cuerpo
		_actualizar()


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		_actualizar()
