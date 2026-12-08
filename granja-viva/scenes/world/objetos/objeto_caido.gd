class_name ObjetoCaido
extends Node2D
## Un montoncito en el suelo: algo que no cupo en la mochila (ver CaidosSim).
## Se ve el ícono del objeto con un brillito. Se recoge al pasar por encima o
## con E, si hay espacio; lo que no quepa se queda en el suelo.
##
## Lo crea CaidosEnMapa; no tiene escena propia (se arma en código).

const RADIO := 10.0
## Cada cuánto destella el brillito y cuánto dura el destello.
const PERIODO_BRILLO := 1.6
const DURACION_BRILLO := 0.35
const COLOR_BRILLO := Color(1.0, 0.97, 0.75)
const COLOR_SOMBRA := Color(0.1, 0.07, 0.05, 0.35)

## El montoncito de Partida.caidos que dibuja.
var uid := 0
## false si acaba de caer junto a Diana: no se recoge solo hasta que ella se aleje
## (si no, caería y se recogería en el mismo instante).
var armado := true

var _jugador: Jugador
var _tiempo := 0.0
var _sprite: Sprite2D
var _cantidad: Label
var _aviso: Label


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.offset = Vector2(0, -6)
	add_child(_sprite)
	_cantidad = _etiqueta(8)
	_cantidad.position = Vector2(-1, -8)
	_cantidad.size = Vector2(10, 10)
	_cantidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_cantidad)
	_aviso = _etiqueta(10)
	_aviso.name = "Aviso"  # así lo muestra el indicador de acción del HUD
	_aviso.position = Vector2(-60, -26)
	_aviso.size = Vector2(120, 12)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.z_index = 10
	_aviso.hide()
	add_child(_aviso)
	var alcance := Area2D.new()
	alcance.name = "Alcance"
	alcance.collision_layer = 0
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = RADIO
	forma.shape = circulo
	forma.position = Vector2(0, -4)
	alcance.add_child(forma)
	add_child(alcance)
	alcance.body_entered.connect(_al_entrar_cuerpo)
	alcance.body_exited.connect(_al_salir_cuerpo)
	actualizar()


func _exit_tree() -> void:
	Cercania.salir(self)


## Vuelve a leer el montoncito (cambió la cantidad).
func actualizar() -> void:
	var monton := Partida.caidos.buscar(uid)
	if monton.is_empty():
		return
	var ficha := Partida.item(StringName(monton["item"]))
	_sprite.texture = Partida.icono_de(ficha)
	var cuantos := int(monton["cantidad"])
	_cantidad.text = str(cuantos) if cuantos > 1 else ""
	_aviso.text = "E: recoger %s" % (ficha.nombre.to_lower() if ficha else "")


func _process(delta: float) -> void:
	_tiempo += delta
	# Sube y baja un pixel, despacio, para que se note que está suelto.
	_sprite.position.y = -1.0 if fmod(_tiempo, 1.2) < 0.6 else 0.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-5, -1, 10, 2), COLOR_SOMBRA)
	if fmod(_tiempo, PERIODO_BRILLO) < DURACION_BRILLO:
		# Una estrellita de 5 píxeles arriba a la derecha del ícono.
		var c := Vector2(5, -12)
		draw_rect(Rect2(c + Vector2(-2, 0), Vector2(5, 1)), COLOR_BRILLO)
		draw_rect(Rect2(c + Vector2(0, -2), Vector2(1, 5)), COLOR_BRILLO)


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	if recoger() == 0:
		EventBus.mensaje.emit("La mochila está llena.")


## Pasa a la mochila lo que quepa. Devuelve cuántos recogió.
func recoger() -> int:
	var monton := Partida.caidos.buscar(uid)
	if monton.is_empty():
		return 0
	var id := StringName(monton["item"])
	var habia := int(monton["cantidad"])
	var recogidos := Partida.recoger_del_suelo(uid)
	if recogidos == 0:
		return 0
	var ficha := Partida.item(id)
	var texto := "+%d %s" % [recogidos, ficha.nombre if ficha else String(id)]
	if recogidos < habia:
		texto += ": el resto no cabe"
	EventBus.mensaje.emit(texto)
	Efectos.recoger(self, global_position + Vector2(0, -6))
	return recogidos


func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if not cuerpo is Jugador:
		return
	_jugador = cuerpo
	if armado and Partida.inventario.cabe(StringName(Partida.caidos.buscar(uid).get("item", "")), 1):
		recoger()
	if is_inside_tree() and not Partida.caidos.buscar(uid).is_empty():
		_aviso.show()
		Cercania.entrar(self)


func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is Jugador:
		_jugador = null
		armado = true
		_aviso.hide()
		Cercania.salir(self)


func _etiqueta(tamano: int) -> Label:
	var etiqueta := Label.new()
	etiqueta.add_theme_color_override(&"font_color", Color.WHITE)
	etiqueta.add_theme_color_override(&"font_outline_color", Color(0.16, 0.11, 0.08))
	etiqueta.add_theme_constant_override(&"outline_size", 3)
	etiqueta.add_theme_font_size_override(&"font_size", tamano)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return etiqueta
