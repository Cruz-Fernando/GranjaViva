class_name Vaca
extends CharacterBody2D
## La vaca del corral (Lucero). Camina despacio, se queda quieta, pasta dentro de
## su [member zona], va a comer al pesebre cuando tiene pasto y se echa a
## descansar (siempre de noche). Mueve la cola para espantar las moscas. Con E al lado: si tiene leche, Diana la ordeña (una vez al
## día) y la leche va a la mochila; si no, dice cómo está (síntomas, no barras)
## y cuánto le falta para el parto. El día después del parto, E le saca el
## calostro y se lo da a la cría. La cría (Aurora) usa esta misma escena a escala:
## con E solo dice cómo está.
##
## No guarda nada: su ficha es un AnimalSim de Partida.animales.corral.
## La crea y la quita el corral (corral_animales.gd).

enum Estado { QUIETA, CAMINA, PASTA, AL_PESEBRE, COME_PESEBRE, ECHADA }

const VELOCIDAD := 8.0
## Cuadros por segundo al caminar.
const PASOS_POR_SEGUNDO := 5.0
## Columnas de vaca.png (ver POSES_VACA en arte_temporal.py). Cada par es
## (normal, con la cola al lado o mascando): se alterna para que se vea viva.
const CAMINAR: Array[int] = [1, 0, 3, 0]
const QUIETA := [0, 4]
const PASTA := [2, 5]
const ECHADA := [6, 7]
const PESEBRE := [8, 9]
## Cuánto dura el cuadro "vivo" (cola o bocado) y cada cuánto vuelve, en segundos.
const DURA_GESTO := 0.35
const ENTRE_GESTOS := Vector2(1.2, 3.5)
## A esta hora se echa hasta el amanecer.
const HORA_DE_ECHARSE := 19 * 60
## Dónde se para a comer, respecto al pesebre: a su derecha, con la cabeza adentro.
const FRENTE_PESEBRE := Vector2(26, 12)
## Cada cuánto muge sola, en segundos (entre uno y otro valor).
const MUGIDO_CADA := Vector2(30.0, 80.0)

## Id de su ficha (AnimalSim.id).
var id: String = ""
## Rectángulo, en coordenadas del mundo, donde puede caminar.
var zona := Rect2()

var _estado := Estado.QUIETA
var _tiempo_estado := 0.0
var _tiempo_cuadro := 0.0
var _destino := Vector2.ZERO
var _jugador: Jugador = null
var _gesto := 0.0
## Segundos para el próximo mugido suelto (solo de día).
var _mugido := 0.0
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
	_mugido = _azar.randf_range(10.0, MUGIDO_CADA.y)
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
	if es_cria():
		_aviso.text = "E: %s" % animal.nombre
	elif corral.hay_calostro():
		_aviso.text = "E: darle el calostro a %s" % corral.cria_sin_calostro().nombre
	else:
		_aviso.text = ("E: ordeñar a %s" if corral.hay_leche() else "E: %s") % animal.nombre
	modulate = Color(0.8, 0.8, 0.76) if animal.enfermo else Color.WHITE


## Cómo está, en palabras, más lo del ordeño de hoy y de anoche.
func descripcion() -> String:
	var animal := ficha()
	if animal == null:
		return ""
	var corral := Partida.animales.corral
	var texto := animal.descripcion(corral.raza_de(animal))
	if es_cria():
		texto += " Es la cría de %s: tiene %d %s." % [_nombre_madre(animal), animal.edad_dias, "día" if animal.edad_dias == 1 else "días"]
		if not animal.tomo_calostro:
			texto += " No tomó calostro." if animal.edad_dias > 0 else " Todavía no ha tomado calostro."
		return texto
	if corral.mastitis_anoche:
		texto += " Anoche se perdió la leche y, por no ordeñarla, le dio mastitis."
	elif corral.leche_perdida > 0:
		texto += " Anoche se perdió la leche por no ordeñarla."
	if corral.ordenada_hoy:
		texto += " Hoy ya se ordeñó."
	return texto


## Es la cría (nació en el corral y todavía no da leche).
func es_cria() -> bool:
	var animal := ficha()
	if animal == null or animal.madre == "":
		return false
	var raza := Partida.animales.corral.raza_de(animal)
	return raza == null or animal.edad_dias < raza.edad_produccion_dias


## Ordeña: la leche va a la mochila si cabe toda. El día después del parto la leche
## es calostro y va para la cría. Devuelve false si no hay leche o no cabe (y no
## cambia nada).
func ordenar() -> bool:
	var corral := Partida.animales.corral
	if es_cria() or not corral.hay_leche():
		return false
	if corral.hay_calostro():
		var cria := corral.cria_sin_calostro()
		corral.dar_calostro()
		Efectos.recoger(self, global_position + Vector2(0, -8))
		EventBus.mensaje.emit("Diana ordeña el calostro de %s y se lo da a %s: esa primera leche la protege." % [ficha().nombre, cria.nombre])
		return true
	var objeto := corral.objeto_leche()
	if not Partida.inventario.cabe(objeto, corral.leche):
		EventBus.mensaje.emit("La mochila está llena: no cabe la leche.")
		return false
	var litros := corral.ordenar()
	Partida.dar(objeto, litros)
	Efectos.recoger(self, global_position + Vector2(0, -8))
	EventBus.mensaje.emit("+%d %s. %s" % [litros, Partida.item(objeto).nombre, descripcion()])
	return true


func _nombre_madre(animal: AnimalSim) -> String:
	var madre := Partida.animales.corral.buscar(animal.madre)
	return madre.nombre if madre else "su madre"


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	Sonido.tocar_en(&"mugido", global_position)
	if not ordenar() and (es_cria() or not Partida.animales.corral.hay_leche()):
		EventBus.mensaje.emit(descripcion())


func _physics_process(delta: float) -> void:
	_tiempo_estado -= delta
	_tiempo_cuadro += delta
	_gesto -= delta
	if _gesto < -DURA_GESTO:
		_gesto = _azar.randf_range(ENTRE_GESTOS.x, ENTRE_GESTOS.y)
	var de_noche := TimeManager.minuto_del_dia >= HORA_DE_ECHARSE
	_mugido -= delta
	if _mugido <= 0.0:
		if not de_noche:
			Sonido.tocar_en(&"mugido", global_position)
		_mugido = _azar.randf_range(MUGIDO_CADA.x, MUGIDO_CADA.y)
	if de_noche and _estado != Estado.ECHADA:
		_cambiar_estado(Estado.ECHADA)
	match _estado:
		Estado.CAMINA, Estado.AL_PESEBRE:
			var hacia := _destino - global_position
			if hacia.length() < 1.5 or _tiempo_estado <= 0.0:
				if _estado == Estado.AL_PESEBRE:
					# Si algo la atajó en el camino, no come en el aire
					_cambiar_estado(Estado.COME_PESEBRE if hacia.length() < 4.0 else Estado.QUIETA)
				else:
					_cambiar_estado(Estado.PASTA if _azar.randf() < 0.6 else Estado.QUIETA)
			else:
				velocity = hacia.normalized() * VELOCIDAD
				move_and_slide()
				_sprite.flip_h = hacia.x < 0
				_sprite.frame = CAMINAR[int(_tiempo_cuadro * PASOS_POR_SEGUNDO) % CAMINAR.size()]
		Estado.PASTA:
			_sprite.frame = _con_gesto(PASTA)
			if _tiempo_estado <= 0.0:
				_cambiar_estado(Estado.QUIETA if _azar.randf() < 0.5 else Estado.CAMINA)
		Estado.COME_PESEBRE:
			_sprite.flip_h = true  # el pesebre le queda a la izquierda
			_sprite.frame = _con_gesto(PESEBRE)
			if _tiempo_estado <= 0.0 or not _hay_pasto_en_pesebre():
				_cambiar_estado(Estado.QUIETA)
		Estado.ECHADA:
			_sprite.frame = _con_gesto(ECHADA)
			if _tiempo_estado <= 0.0 and not de_noche:
				_cambiar_estado(Estado.QUIETA)
		Estado.QUIETA:
			_sprite.frame = _con_gesto(QUIETA)
			if _tiempo_estado <= 0.0:
				_cambiar_estado(_siguiente_despues_de_quieta())
	# Que nunca se salga del corral, aunque la empujen (el frente del pesebre
	# queda un poco fuera de la zona: solo llega hasta ahí para comer).
	var limite := zona
	if _estado in [Estado.AL_PESEBRE, Estado.COME_PESEBRE]:
		limite = zona.expand(_punto_pesebre())
	if limite.has_area():
		global_position = global_position.clamp(limite.position, limite.end)


## Un cuadro del par, el segundo solo mientras dura el gesto (cola o bocado).
func _con_gesto(par: Array) -> int:
	return par[1] if _gesto < 0.0 else par[0]


func _siguiente_despues_de_quieta() -> Estado:
	if _hay_pasto_en_pesebre() and _azar.randf() < 0.4:
		return Estado.AL_PESEBRE
	var azar := _azar.randf()
	if azar < 0.15:
		return Estado.ECHADA
	return Estado.CAMINA if azar < 0.65 else Estado.PASTA


## Solo mira si el pesebre tiene algo (lo guarda Partida): no lo cambia.
func _hay_pasto_en_pesebre() -> bool:
	return _pesebre() != null and Partida.animales.corral.alimento > 0.0


func _pesebre() -> Node2D:
	return get_parent().get_node_or_null("Pesebre") as Node2D if get_parent() else null


func _punto_pesebre() -> Vector2:
	var pesebre := _pesebre()
	return pesebre.global_position + FRENTE_PESEBRE if pesebre else global_position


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
		Estado.AL_PESEBRE:
			_destino = _punto_pesebre()
			_tiempo_estado = global_position.distance_to(_destino) / VELOCIDAD + 3.0
		Estado.COME_PESEBRE:
			_tiempo_estado = _azar.randf_range(4.0, 8.0)
		Estado.ECHADA:
			_tiempo_estado = _azar.randf_range(6.0, 12.0)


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
