extends Node2D
## El corral de Lucero en el mapa: la vaca, su pesebre (comedero de pasto) y su
## bebedero. Dibuja lo que guarda Partida.animales.corral y se redibuja con la
## señal Partida.animales.cambio: la vaca solo aparece si está en el corral, y su
## cría (Aurora) aparece a su lado cuando nace, más pequeña (dibujo temporal: la misma
## vaca a escala, hasta que el artista haga la ternera).
##
## Es una escena autocontenida para poner en cualquier mapa. Su origen es la esquina
## de arriba a la izquierda del corral, por fuera de la cerca: el corral viejo de
## la finca mide 15 × 11 casillas (240 × 176 px) con la cerca en el borde. No dibuja
## la cerca: esa es de la finca (y de la misión de arreglarla).
## El pesebre y el bebedero van contra la cerca de la izquierda, donde el corral
## viejo no tiene árboles, rocas ni tocones.

const ESCENA_VACA := preload("res://scenes/animals/vaca.tscn")
## Lo que ocupa el corral con su cerca, en píxeles.
const TAMANO := Vector2i(240, 176)

## Dónde camina la vaca (sus patas), relativo a este nodo: por dentro de la cerca
## y dejando libre el frente del pesebre y el bebedero.
@export var zona := Rect2(56, 64, 152, 84)
## Por dónde entra la vaca que acaba de llegar (el hueco de abajo de la cerca).
@export var puerta := Vector2(72, 148)
## Tamaño de la cría frente a la madre (temporal, hasta que haya sprite de ternera).
@export var escala_cria := 0.6
## Hoja de la ternera: los mismos 10 cuadros que vaca.png, más pequeña. Si no está,
## la cría se dibuja con la hoja de la vaca a escala_cria.
const HOJA_TERNERA := "res://assets/sprites/temporal/ternera.png"


func _ready() -> void:
	Partida.animales.cambio.connect(_actualizar)
	_actualizar(true)


## La vaca (la adulta) que hay en el mapa (o null).
func vaca() -> Vaca:
	for hijo in get_children():
		if hijo is Vaca and not hijo.is_queued_for_deletion():
			var ficha: AnimalSim = hijo.ficha()
			if ficha == null or ficha.madre == "":
				return hijo
	return null


## Los animales del corral que hay en el mapa (la vaca y su cría), por id.
func animales_en_mapa() -> Dictionary:
	var por_id := {}
	for hijo in get_children():
		if hijo is Vaca and not hijo.is_queued_for_deletion():
			por_id[hijo.id] = hijo
	return por_id


## La cría que hay en el mapa (o null).
func cria() -> Vaca:
	for hijo: Vaca in animales_en_mapa().values():
		var ficha := hijo.ficha()
		if ficha and ficha.madre != "":
			return hijo
	return null


func _actualizar(al_cargar := false) -> void:
	var corral := Partida.animales.corral
	var en_mapa := animales_en_mapa()
	for id: String in en_mapa:
		if corral.buscar(id) == null:
			en_mapa[id].queue_free()
		else:
			en_mapa[id].actualizar()
	for animal in corral.animales:
		if en_mapa.has(animal.id):
			continue
		var nueva: Vaca = ESCENA_VACA.instantiate()
		nueva.id = animal.id
		nueva.zona = Rect2(global_position + zona.position, zona.size)
		if animal.madre != "":
			if ResourceLoader.exists(HOJA_TERNERA):
				(nueva.get_node("Sprite2D") as Sprite2D).texture = load(HOJA_TERNERA)
			else:
				nueva.scale = Vector2(escala_cria, escala_cria)
		# Al cargar el mapa ya anda por ahí; si acaba de llegar, entra por la puerta.
		# La cría nace junto a la madre.
		var madre: Node2D = en_mapa.get(animal.madre)
		if madre:
			nueva.position = madre.position + Vector2(-14, 4)
		else:
			nueva.position = _punto_al_azar() if al_cargar else puerta
		add_child(nueva)


func _punto_al_azar() -> Vector2:
	return Vector2(
		roundf(randf_range(zona.position.x, zona.end.x)),
		roundf(randf_range(zona.position.y, zona.end.y)))
