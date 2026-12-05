class_name Vaca
extends CharacterBody2D
## La vaca del corral (Lucero). Camina despacio, se queda quieta y pasta dentro de
## su [member zona]. Con E al lado: si tiene leche, Diana la ordeña (una vez al
## día) y la leche va a la mochila; si no, dice cómo está (síntomas, no barras)
## y cuánto le falta para el parto.
##
## No guarda nada: su ficha es un AnimalSim de Partida.animales.corral.
## La crea y la quita el corral (corral_animales.gd).

enum Estado { QUIETA, CAMINA, PASTA }

const VELOCIDAD := 8.0
## Cuadros por segundo al caminar.
const PASOS_POR_SEGUNDO := 3.0

## Id de su ficha (AnimalSim.id).
var id: String = ""
## Rectángulo, en coordenadas del mundo, donde puede caminar.
var zona := Rect2()

var _estado := Estado.QUIETA
var _tiempo_estado := 0.0
var _tiempo_cuadro := 0.0
var _destino := Vector2.ZERO
var _jugador: Jugador = null
var _azar := RandomNumberGenerator.new()

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_azar.randomize()
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	_cambiar_estado(Estado.QUIETA)
	actualizar()


func _exit_tree() -> void:
	Cercania.salir(self)


func ficha() -> AnimalSim:
	return Partida.animales.corral.buscar(id)


## Vuelve a leer la ficha: el aviso (ordeñar o ver) y el color apagado si está enferma.
func actualizar() -> void:
	var animal := ficha()
	if animal == null:
		return
	var corral := Partida.animales.corral
	_aviso.text = ("E: ordeñar a %s" if corral.hay_leche() else "E: %s") % animal.nombre
	modulate = Color(0.8, 0.8, 0.76) if animal.enfermo else Color.WHITE


## Cómo está, en palabras, más lo del ordeño de hoy y de anoche.
func descripcion() -> String:
	var animal := ficha()
	if animal == null:
		return ""
	var corral := Partida.animales.corral
	var texto := animal.descripcion(corral.raza_de(animal))
	if corral.mastitis_anoche:
		texto += " Anoche se perdió la leche y, por no ordeñarla, le dio mastitis."
	elif corral.leche_perdida > 0:
		texto += " Anoche se perdió la leche por no ordeñarla."
	if corral.ordenada_hoy:
		texto += " Hoy ya se ordeñó."
	return texto


## Ordeña: la leche va a la mochila si cabe toda. Devuelve false si no hay leche
## o no cabe (y no cambia nada).
func ordenar() -> bool:
	var corral := Partida.animales.corral
	if not corral.hay_leche():
		return false
	var objeto := corral.objeto_leche()
	if not Partida.inventario.cabe(objeto, corral.leche):
		EventBus.mensaje.emit("La mochila está llena: no cabe la leche.")
		return false
	var litros := corral.ordenar()
	Partida.dar(objeto, litros)
	Efectos.recoger(self, global_position + Vector2(0, -8))
	EventBus.mensaje.emit("+%d %s. %s" % [litros, Partida.item(objeto).nombre, descripcion()])
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	if not ordenar() and not Partida.animales.corral.hay_leche():
		EventBus.mensaje.emit(descripcion())


func _physics_process(delta: float) -> void:
	_tiempo_estado -= delta
	_tiempo_cuadro += delta
	match _estado:
		Estado.CAMINA:
			var hacia := _destino - global_position
			if hacia.length() < 1.5 or _tiempo_estado <= 0.0:
				_cambiar_estado(Estado.PASTA if _azar.randf() < 0.6 else Estado.QUIETA)
			else:
				velocity = hacia.normalized() * VELOCIDAD
				move_and_slide()
				_sprite.flip_h = hacia.x < 0
				_sprite.frame = int(_tiempo_cuadro * PASOS_POR_SEGUNDO) % 2
		Estado.PASTA:
			_sprite.frame = 2
			if _tiempo_estado <= 0.0:
				_cambiar_estado(Estado.QUIETA if _azar.randf() < 0.5 else Estado.CAMINA)
		Estado.QUIETA:
			_sprite.frame = 0
			if _tiempo_estado <= 0.0:
				_cambiar_estado(Estado.CAMINA if _azar.randf() < 0.6 else Estado.PASTA)
	# Que nunca se salga del corral, aunque la empujen.
	if zona.has_area():
		global_position = global_position.clamp(zona.position, zona.end)


func _cambiar_estado(estado: Estado) -> void:
	_estado = estado
	_tiempo_cuadro = 0.0
	match estado:
		Estado.CAMINA:
			_tiempo_estado = 6.0
			_destino = _punto_en_zona()
		Estado.PASTA:
			_tiempo_estado = _azar.randf_range(3.0, 6.0)
		Estado.QUIETA:
			_tiempo_estado = _azar.randf_range(2.0, 5.0)


func _punto_en_zona() -> Vector2:
	if not zona.has_area():
		return global_position
	return Vector2(
		roundf(_azar.randf_range(zona.position.x, zona.end.x)),
		roundf(_azar.randf_range(zona.position.y, zona.end.y)))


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
