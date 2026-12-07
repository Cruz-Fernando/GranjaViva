class_name Compostera
extends StaticBody2D
## Compostera que construye Diana (docs/diseno/instalaciones/compostera.md): ocupa
## 2 casillas de ancho y su lote lo guarda Partida.composteras (CompostaSim).
##   - E con fibra, pasto de corte o boñiga en la mano: echa uno.
##   - E cuando está lista: saca el compost a la mochila.
##   - Azadón de frente: la voltea (una vez al día cuenta; madura más rápido).
##   - Hacha de frente, vacía: se desarma y vuelve a la mochila.
## El origen es el centro del borde de abajo de las 2 casillas.
## El dibujo (compostera.png, 3 cuadros) sigue el estado del lote: vacía, con
## material o lista. Con el lote tapado haciéndose, en la mañana echa vapor
## (compostera_vapor.png, 2 cuadros de 1 s, encima y con el mismo origen).

## Hasta qué hora de la mañana se ve el vapor (minuto del día: las 10:00).
const VAPOR_HASTA := 10 * 60
const VAPOR_CUADRO := 1.0

## Casilla de la izquierda, donde la puso Diana (la pone MapaFinca).
var celda := Vector2i.ZERO
var _jugador: Jugador
var _tiempo := 0.0

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _vapor: Sprite2D = $Vapor
@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)
	Partida.composteras.construir(celda)
	Partida.composteras.cambio.connect(_al_cambiar)
	_actualizar()


func _exit_tree() -> void:
	Cercania.salir(self)


## Su lote (null si ya se desarmó).
func sim() -> CompostaSim:
	return Partida.composteras.en(celda)


func _process(delta: float) -> void:
	_tiempo += delta
	var composta := sim()
	_vapor.visible = composta != null and hay_vapor(composta, TimeManager.minuto_del_dia)
	if _vapor.visible:
		_vapor.frame = int(_tiempo / VAPOR_CUADRO) % 2
	if _jugador == null or composta == null:
		return
	var item := Partida.item_en_mano()
	if sim().esta_lista():
		_aviso.text = "E: sacar el compost"
	elif item and item.cargas_compost > 0 and not sim().tapada:
		_aviso.text = "E: echar %s" % item.nombre.to_lower()
	else:
		_aviso.text = "E: ver compostera"


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or sim() == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	var item := Partida.item_en_mano()
	if sim().esta_lista():
		sacar()
	elif item and item.cargas_compost > 0:
		echar(item)
	else:
		EventBus.mensaje.emit(estado())


## Echa una unidad de lo que tiene en la mano. Devuelve true si entró.
func echar(item: ItemData) -> bool:
	var composta := sim()
	if composta.tapada:
		EventBus.mensaje.emit("La compostera está tapada: el lote se está haciendo.")
		return false
	if not composta.acepta(item):
		EventBus.mensaje.emit("Ya no le cabe más. Esta noche se tapa.")
		return false
	if not Partida.inventario.quitar(item.id):
		return false
	composta.echar(item)
	Partida.composteras.avisar(celda)
	Efectos.en_celda(get_parent(), celda, &"hojas")
	EventBus.mensaje.emit(estado())
	return true


## Saca el compost listo a la mochila. Devuelve cuántos dio.
func sacar() -> int:
	var composta := sim()
	var cuantos := composta.compost_que_da()
	if cuantos > 0 and not Partida.inventario.cabe(&"compost", cuantos):
		EventBus.mensaje.emit("La mochila está llena.")
		return 0
	composta.sacar()
	Partida.composteras.avisar(celda)
	if cuantos == 0:
		EventBus.mensaje.emit("Era muy poquito: no alcanzó para compost.")
		return 0
	Partida.dar(&"compost", cuantos)
	Efectos.recoger(self, global_position + Vector2(0, -12))
	EventBus.mensaje.emit("+%d %s" % [cuantos, Partida.item(&"compost").nombre])
	return cuantos


func estado() -> String:
	var composta := sim()
	if composta.esta_lista():
		return "El compost está listo."
	if composta.esta_vacia():
		return "Compostera vacía. Recibe fibra, pasto de corte y boñiga."
	if not composta.tapada:
		return "Compostera: %d de %d cargas. Esta noche se tapa." % [composta.cargas, composta.datos.capacidad]
	var falta := composta.datos.puntos_para_madurar - composta.puntos
	return "El compost se está haciendo (le faltan unas %d noches). Voltearlo con el azadón lo apura." % falta


## Lo usa MapaFinca con una herramienta de frente: el azadón la voltea y el hacha
## la desarma si está vacía.
func acepta_golpe(item: ItemData) -> bool:
	var composta := sim()
	if composta == null:
		return false
	match item.herramienta:
		ItemData.Herramienta.AZADON:
			if composta.puede_voltear(_hoy()):
				return true
			if not composta.esta_vacia() and not composta.esta_lista():
				EventBus.mensaje.emit("Ya se volteó hoy.")
		ItemData.Herramienta.HACHA:
			if composta.esta_vacia():
				return true
			EventBus.mensaje.emit("Primero hay que vaciarla.")
	return false


## MapaFinca ya cobró la energía.
func golpear() -> void:
	var item := Partida.item_en_mano()
	if item == null:
		return
	if item.herramienta == ItemData.Herramienta.AZADON:
		if sim().voltear(_hoy()):
			Sonido.tocar(&"voltear_compost")
			_sacudir()
			EventBus.mensaje.emit("Compost volteado: madura más rápido.")
	elif item.herramienta == ItemData.Herramienta.HACHA:
		Partida.composteras.quitar(celda)
		Partida.finca.retirar(celda)
		Partida.dar(&"compostera")
		EventBus.mensaje.emit("+1 %s" % Partida.item(&"compostera").nombre)
		queue_free()


## Echa vapor si el lote está tapado haciéndose y es de mañana.
static func hay_vapor(composta: CompostaSim, minuto_del_dia: int) -> bool:
	return composta.tapada and composta.estado() == CompostaSim.Estado.CON_MATERIAL and minuto_del_dia < VAPOR_HASTA


func _hoy() -> int:
	return TimeManager.fecha.dia_total()


func _sacudir() -> void:
	_sprite.scale = Vector2(1.1, 0.85)
	var tween := _sprite.create_tween()
	tween.tween_property(_sprite, "scale", Vector2.ONE, 0.2)


func _al_cambiar(cambiada: Vector2i) -> void:
	if cambiada == celda:
		_actualizar()


func _actualizar() -> void:
	if sim() == null:
		return
	_sprite.frame = sim().estado()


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
