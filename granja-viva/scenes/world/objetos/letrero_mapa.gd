class_name LetreroMapa
extends StaticBody2D
## Letrero con el mapa de la vereda pintado. Junto a él, E abre el mapa completo
## del juego con las zonas y las rutas entre ellas (scenes/ui/mapa_mundo.gd).
## La escena la arma herramientas/generar_mapas.py.

var _jugador: Jugador

@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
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
	# El dueño de la instancia es la raíz del mapa donde está puesto el letrero.
	EventBus.mapa_pedido.emit(owner.scene_file_path if owner else "")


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
