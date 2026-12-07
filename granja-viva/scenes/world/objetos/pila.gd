class_name Pila
extends StaticBody2D
## La pila de la abuela (docs/diseno/instalaciones/pila.md): el tanque de cemento
## del patio, con agua de la quebrada. Llena la regadera gratis y hasta el tope:
## con E teniéndola en la mano, o usándola de frente (C o clic), que lo atiende
## MapaFinca porque la pila tiene da_agua(). En la Fase 1 el agua no se acaba.
## Ocupa 2x2 casillas y solo choca en la fila de abajo; el origen es el centro
## del borde de abajo.
## Se mueve sola: el brillo del agua cambia de cuadro cada 0,8 s y cada 2 s cae una
## gota de la llave (pila_gota.png, 3 cuadros encima, con el mismo origen).

## Cada cuánto cambia el brillo del agua.
const BRILLO_CADA := 0.8
## Cada cuánto cae una gota y cuánto dura cada uno de sus 3 cuadros.
const GOTA_CADA := 2.0
const GOTA_CUADRO := 0.12

var _jugador: Jugador
var _tiempo := 0.0

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _gota: Sprite2D = $Gota
@onready var _alcance: Area2D = $Alcance
@onready var _aviso: Label = $Aviso


func _ready() -> void:
	add_to_group(Jugador.GRUPO_INTERACTUABLE)
	_aviso.hide()
	_alcance.body_entered.connect(_al_entrar_cuerpo)
	_alcance.body_exited.connect(_al_salir_cuerpo)


func _exit_tree() -> void:
	Cercania.salir(self)


func _process(delta: float) -> void:
	_tiempo += delta
	_sprite.frame = cuadro_brillo(_tiempo)
	var gota := cuadro_gota(_tiempo)
	_gota.visible = gota >= 0
	if gota >= 0:
		_gota.frame = gota
	if _jugador:
		_aviso.text = "E: llenar la regadera" if _regadera_en_mano() else "La pila de la abuela"


func _unhandled_input(event: InputEvent) -> void:
	if _jugador == null or not event.is_action_pressed("interactuar"):
		return
	if not Cercania.es_el_mas_cercano(self, _jugador):
		return
	get_viewport().set_input_as_handled()
	var regadera := _regadera_en_mano()
	if regadera:
		if Partida.llenar_regadera(regadera):
			Efectos.en(self, &"llenar", global_position + Vector2(0, -14))
	else:
		EventBus.mensaje.emit("La pila de la abuela. Todavía le llega agua.")


## El cuadro del brillo del agua a los [param tiempo] segundos.
static func cuadro_brillo(tiempo: float) -> int:
	return int(tiempo / BRILLO_CADA) % 2


## El cuadro de la gota a los [param tiempo] segundos, o -1 si no se ve: al final
## de cada vuelta de 2 s pasan sus 3 cuadros y se esconde.
static func cuadro_gota(tiempo: float) -> int:
	var en_la_vuelta := fmod(tiempo, GOTA_CADA) - (GOTA_CADA - GOTA_CUADRO * 3)
	return int(en_la_vuelta / GOTA_CUADRO) if en_la_vuelta >= 0.0 else -1


## Aquí se llena la regadera (lo pregunta MapaFinca al usarla de frente).
func da_agua() -> bool:
	return true


func _regadera_en_mano() -> ItemData:
	var item := Partida.item_en_mano()
	return item if item and item.herramienta == ItemData.Herramienta.REGADERA else null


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
