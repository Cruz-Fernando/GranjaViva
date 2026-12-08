@tool
class_name Arbol
extends StaticBody2D
## Árbol con colisión solo en el tronco: Diana puede pasar por detrás de la copa.
## Con el hacha se tala (da leña); los del borde de la finca no se pueden talar.
## @tool hace que el tipo elegido en el Inspector se vea también en el editor.

enum Tipo { GUAYACAN, VERDE, NARANJO }

const TEXTURAS := {
	Tipo.GUAYACAN: preload("res://assets/sprites/temporal/arbol_guayacan.png"),
	Tipo.VERDE: preload("res://assets/sprites/temporal/arbol_verde.png"),
	Tipo.NARANJO: preload("res://assets/sprites/temporal/arbol_naranjo.png"),
}

const GOLPES_PARA_TALAR := 4
const LENA_POR_ARBOL := 5
## Con un hachazo que no lo tumba, a veces la copa suelta unas hojas (solo adorno).
const PROBABILIDAD_HOJAS := 0.4

## Los árboles del borde del mapa no se talan: son el límite de la finca.
@export var talable := true
@export var tipo := Tipo.VERDE:
	set(valor):
		tipo = valor
		if is_node_ready():
			_actualizar()


func _ready() -> void:
	_actualizar()


func _actualizar() -> void:
	$Sprite2D.texture = TEXTURAS[tipo]


## Clave con la que Partida.finca recuerda los golpes y si ya se taló.
func clave() -> String:
	return "arbol:" + name


func acepta_golpe(item: ItemData) -> bool:
	return talable and item.herramienta == ItemData.Herramienta.HACHA


func golpear() -> void:
	if Partida.finca.golpear(clave(), GOLPES_PARA_TALAR):
		EventBus.arbol_golpeado.emit(self, true)
		Partida.finca.quitar(clave())
		Partida.dar(&"lena", LENA_POR_ARBOL)
		EventBus.mensaje.emit("+%d Leña" % LENA_POR_ARBOL)
		# Al caer, la copa suelta hojas
		Efectos.en(self, &"hojas", global_position + Vector2(-6, -24))
		Efectos.en(self, &"hojas", global_position + Vector2(6, -30))
		queue_free()
		return
	EventBus.arbol_golpeado.emit(self, false)
	# A veces, con la sacudida, caen hojas de la copa
	if randf() < PROBABILIDAD_HOJAS:
		Efectos.en(self, &"hojas", global_position + Vector2(randi_range(-8, 8), -28))
	# Se sacude con cada golpe
	var sprite: Sprite2D = $Sprite2D
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", 0.06, 0.06)
	tween.tween_property(sprite, "rotation", -0.04, 0.08)
	tween.tween_property(sprite, "rotation", 0.0, 0.08)
