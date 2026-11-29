extends Node
## Estado de la partida que no pertenece a ningún mapa: la energía de Diana,
## su inventario, la tierra de la finca y la barra de objetos.
## Sobrevive a los cambios de mapa y más adelante es lo que guardará el SaveManager.

signal ranura_cambiada(indice: int)

## Todos los objetos del juego. Al crear uno nuevo en data/items/ hay que agregarlo aquí.
const ITEMS: Array[ItemData] = [
	preload("res://data/items/azadon.tres"),
	preload("res://data/items/regadera.tres"),
	preload("res://data/items/semilla_frijol.tres"),
	preload("res://data/items/semilla_maiz.tres"),
	preload("res://data/items/semilla_pasto.tres"),
	preload("res://data/items/frijol.tres"),
	preload("res://data/items/maiz.tres"),
	preload("res://data/items/pasto_corte.tres"),
	# Lo que se recoge en el mundo: frutas, plantas silvestres y peces
	preload("res://data/items/mora.tres"),
	preload("res://data/items/uchuva.tres"),
	preload("res://data/items/guayaba.tres"),
	preload("res://data/items/tomate_arbol.tres"),
	preload("res://data/items/durazno.tres"),
	preload("res://data/items/guascas.tres"),
	preload("res://data/items/hierbabuena.tres"),
	preload("res://data/items/berros.tres"),
	preload("res://data/items/trucha.tres"),
	preload("res://data/items/capitan.tres"),
]
## Lo que la abuela Inés le deja a Diana para empezar.
const REGALO_DE_LA_ABUELA := {&"semilla_frijol": 15, &"semilla_maiz": 10, &"semilla_pasto": 10}

var energia := Energia.new()
var inventario := Inventario.new()
var cultivos := CultivosSim.new()
## Ids de los objetos en la barra de abajo, en orden.
var barra: Array[StringName] = [&"azadon", &"regadera", &"semilla_frijol", &"semilla_maiz", &"semilla_pasto"]
var ranura := 0

var _items := {}


func _ready() -> void:
	for item in ITEMS:
		_items[item.id] = item
	for id in REGALO_DE_LA_ABUELA:
		inventario.agregar(id, REGALO_DE_LA_ABUELA[id])
	TimeManager.dia_terminado.connect(_al_terminar_dia)
	TimeManager.dia_empezado.connect(_al_empezar_dia)


func item(id: StringName) -> ItemData:
	return _items.get(id)


## El objeto de la ranura elegida en la barra.
func item_en_mano() -> ItemData:
	return item(barra[ranura]) if ranura < barra.size() else null


func elegir_ranura(indice: int) -> void:
	ranura = clampi(indice, 0, barra.size() - 1)
	ranura_cambiada.emit(ranura)


func mover_ranura(paso: int) -> void:
	elegir_ranura(posmod(ranura + paso, barra.size()))


func _al_terminar_dia(_fecha: Fecha) -> void:
	# Todavía no hay clima: nunca llueve. El WeatherManager cambiará esto.
	cultivos.nuevo_dia(false)


func _al_empezar_dia(_fecha: Fecha) -> void:
	energia.recuperar_al_dormir(TimeManager.trasnocho)
