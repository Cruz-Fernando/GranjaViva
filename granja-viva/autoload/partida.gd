extends Node
## Estado de la partida que no pertenece a ningún mapa: la energía de Diana,
## su dinero, su inventario, la tierra y los cambios de la finca, y la barra de objetos.
## Sobrevive a los cambios de mapa y más adelante es lo que guardará el SaveManager.

signal ranura_cambiada(indice: int)
signal dinero_cambiado(dinero: int)

## Cada .tres de estas carpetas se carga solo: para agregar un objeto o una receta
## basta con crear el archivo, sin tocar este script.
const CARPETA_ITEMS := "res://data/items/"
const CARPETA_RECETAS := "res://data/recetas/"

## Lo que la abuela Inés le deja a Diana para empezar.
const REGALO_DE_LA_ABUELA := {&"semilla_frijol": 15, &"semilla_maiz": 10, &"semilla_pasto": 10}
const DINERO_INICIAL := 500

var energia := Energia.new()
var inventario := Inventario.new()
var cultivos := CultivosSim.new()
var finca := FincaSim.new()
## Duraznos (Dz), la moneda de Pueblo Chitaga.
var dinero := DINERO_INICIAL
## Ids de los objetos en la barra de abajo, en orden (teclas 1 a 9 y 0).
var barra: Array[StringName] = [
	&"azadon", &"regadera", &"hacha", &"pico",
	&"semilla_frijol", &"semilla_maiz", &"semilla_pasto",
	&"cerca", &"porton", &"camino_piedra",
]
var ranura := 0
var recetas: Array[RecetaData] = []
## Objeto que Diana sacó de la mochila para llevar en la mano (para regalarlo).
## Mientras tenga uno, la barra no tiene ranura elegida.
var sostenido: StringName = &""

var _items := {}


func _ready() -> void:
	for archivo in _archivos_tres(CARPETA_ITEMS):
		var item: ItemData = load(CARPETA_ITEMS + archivo)
		_items[item.id] = item
	for archivo in _archivos_tres(CARPETA_RECETAS):
		recetas.append(load(CARPETA_RECETAS + archivo))
	for id in REGALO_DE_LA_ABUELA:
		inventario.agregar(id, REGALO_DE_LA_ABUELA[id])
	TimeManager.dia_terminado.connect(_al_terminar_dia)
	TimeManager.dia_empezado.connect(_al_empezar_dia)


func item(id: StringName) -> ItemData:
	return _items.get(id)


func items() -> Array:
	return _items.values()


## Lo que Diana tiene en la mano: lo sacado de la mochila o la ranura elegida.
func item_en_mano() -> ItemData:
	if sostenido != &"":
		if inventario.cantidad(sostenido) > 0:
			return item(sostenido)
		sostenido = &""
	return item(barra[ranura]) if ranura < barra.size() else null


func elegir_ranura(indice: int) -> void:
	sostenido = &""
	ranura = clampi(indice, 0, barra.size() - 1)
	ranura_cambiada.emit(ranura)


## Saca un objeto de la mochila y lo lleva en la mano.
func sostener(id: StringName) -> void:
	sostenido = id
	ranura_cambiada.emit(-1)


func mover_ranura(paso: int) -> void:
	elegir_ranura(posmod(ranura + paso, barra.size()))


func ganar_dinero(cantidad: int) -> void:
	dinero += cantidad
	dinero_cambiado.emit(dinero)


## Paga si alcanza. Devuelve false si no alcanza y no cobra nada.
func gastar_dinero(cantidad: int) -> bool:
	if cantidad > dinero:
		return false
	dinero -= cantidad
	dinero_cambiado.emit(dinero)
	return true


## Compra en una tienda: paga y recibe. Devuelve false si no alcanza la plata y no cambia nada.
func comprar(id: StringName, cantidad: int, precio_unidad: int) -> bool:
	if cantidad <= 0 or not gastar_dinero(cantidad * precio_unidad):
		return false
	inventario.agregar(id, cantidad)
	return true


## Vende en una tienda: entrega y cobra. Devuelve false si no tiene tantos y no cambia nada.
func vender(id: StringName, cantidad: int, precio_unidad: int) -> bool:
	if cantidad <= 0 or not inventario.quitar(id, cantidad):
		return false
	ganar_dinero(cantidad * precio_unidad)
	return true


func puede_fabricar(receta: RecetaData) -> bool:
	for id in receta.ingredientes:
		if inventario.cantidad(id) < receta.ingredientes[id]:
			return false
	return true


## Gasta los ingredientes y agrega el resultado. Devuelve false si faltan ingredientes.
func fabricar(receta: RecetaData) -> bool:
	if not puede_fabricar(receta):
		return false
	for id in receta.ingredientes:
		inventario.quitar(id, receta.ingredientes[id])
	inventario.agregar(receta.resultado, receta.cantidad)
	return true


## "1.500 Dz": separador de miles con punto, como en Colombia.
static func formatear_dinero(cantidad: int) -> String:
	var texto := str(absi(cantidad))
	var con_puntos := ""
	while texto.length() > 3:
		con_puntos = "." + texto.right(3) + con_puntos
		texto = texto.left(texto.length() - 3)
	return ("-" if cantidad < 0 else "") + texto + con_puntos + " Dz"


func _archivos_tres(carpeta: String) -> Array:
	var archivos := []
	for archivo in ResourceLoader.list_directory(carpeta):
		if archivo.ends_with(".tres"):
			archivos.append(archivo)
	archivos.sort()
	return archivos


func _al_terminar_dia(_fecha: Fecha) -> void:
	# Todavía no hay clima: nunca llueve. El WeatherManager cambiará esto.
	cultivos.nuevo_dia(false)


func _al_empezar_dia(_fecha: Fecha) -> void:
	energia.recuperar_al_dormir(TimeManager.trasnocho)
