class_name TramoCerca
extends StaticBody2D
## Un tramo caído de la cerca del corral viejo (misión "Arreglar el corral").
## Con E al lado y cercas de madera en la mano, Diana lo repara: gasta los
## materiales de CercaCorral.MATERIALES, el tramo se vuelve cerca de verdad en
## el mapa (queda como construida en Partida.finca) y este nodo desaparece.
## El avance se guarda en las banderas de la historia, no en este nodo.

signal reparado(numero: int)

## Cuál de los tramos es (de 1 a CercaCorral.TRAMOS). Cada uno tiene su bandera.
@export_range(1, 4) var numero := 1

var _jugador: Jugador

@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	if CercaCorral.tramo_reparado(Gente.relaciones.banderas, numero):
		queue_free()
		return
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)


func _exit_tree() -> void:
	Cercania.salir(self)


func _process(_delta: float) -> void:
	if _jugador:
		_aviso.text = "E: arreglar la cerca" if _cercas_en_mano() else "Cerca caída"


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	if _cercas_en_mano():
		reparar()
	else:
		EventBus.mensaje.emit("Tramo de cerca caído. Se arregla con 2 cercas de madera en la mano y 1 fibra de fique.")


## Gasta los materiales y deja el tramo como cerca. Devuelve false si faltan.
func reparar() -> bool:
	var banderas := Gente.relaciones.banderas
	if CercaCorral.tramo_reparado(banderas, numero):
		return false
	if not CercaCorral.gastar_materiales(Partida.inventario):
		EventBus.mensaje.emit("Faltan materiales: cada tramo pide 2 cercas de madera y 1 fibra de fique.")
		return false
	var completo := CercaCorral.reparar(banderas, numero)
	var mapa := _mapa()
	if mapa:
		mapa.poner_cerca(celda())
	if completo:
		EventBus.mensaje.emit("¡La cerca del corral quedó firme! Hay que contarle a la abuela.")
		EventBus.mision_cumplida.emit(CercaCorral.MISION)
	else:
		EventBus.mensaje.emit("Tramo arreglado: van %d de %d." % [CercaCorral.reparados(banderas), CercaCorral.TRAMOS])
	reparado.emit(numero)
	queue_free()
	return true


## La casilla del mapa donde está (el nodo va abajo al centro de la casilla).
func celda() -> Vector2i:
	var punto := global_position - Vector2(0, 8)
	var mapa := _mapa()
	if mapa:
		return mapa.objetos.local_to_map(mapa.objetos.to_local(punto))
	return Vector2i((punto / 16.0).floor())


func _cercas_en_mano() -> bool:
	var item := Partida.item_en_mano()
	return item != null and item.id == &"cerca"


func _mapa() -> MapaFinca:
	var nodo := get_parent()
	while nodo and not nodo is MapaFinca:
		nodo = nodo.get_parent()
	return nodo as MapaFinca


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
