class_name ComposterasSim
extends RefCounted
## Todas las composteras de la finca, una CompostaSim por casilla (la de la
## izquierda, donde la puso Diana). La escena de cada compostera le pide la suya
## con construir() y Partida les pasa la noche.

## Cambió una compostera (para redibujarla).
signal cambio(celda: Vector2i)
## Se construyó una compostera nueva (Partida pone la bandera "compostera_hecha").
signal construida(celda: Vector2i)

var datos: CompostaData

var _composteras := {}  # Vector2i -> CompostaSim


## Bandera que abre la receta de la compostera en la mochila: la abuela la enseña
## cuando la tierra se cansa o después de recoger 3 boñigas.
const BANDERA_RECETA := "receta_compostera"
## Boñigas recogidas con las que se aprende.
const BONIGAS_PARA_APRENDER := 3


## Si con lo que ha pasado ya se aprendió la compostera: la tierra se cansó, ya
## se había construido una (partidas viejas) o se recogieron 3 boñigas.
static func receta_aprendida(banderas: Dictionary, bonigas_recogidas: int) -> bool:
	for bandera in [BANDERA_RECETA, "tierra_cansada", "compostera_hecha"]:
		if bool(banderas.get(bandera, false)):
			return true
	return bonigas_recogidas >= BONIGAS_PARA_APRENDER


func _init(datos_composta: CompostaData = null) -> void:
	datos = datos_composta if datos_composta else CompostaData.new()


func en(celda: Vector2i) -> CompostaSim:
	return _composteras.get(celda)


func celdas() -> Array:
	return _composteras.keys()


## La de esa casilla; si no hay, la crea vacía y avisa que se construyó.
func construir(celda: Vector2i) -> CompostaSim:
	var composta: CompostaSim = _composteras.get(celda)
	if composta == null:
		composta = CompostaSim.new(datos)
		_composteras[celda] = composta
		construida.emit(celda)
	return composta


func quitar(celda: Vector2i) -> void:
	_composteras.erase(celda)


func avisar(celda: Vector2i) -> void:
	cambio.emit(celda)


## La noche del día [param dia] en todas.
func nuevo_dia(dia: int) -> void:
	for celda: Vector2i in _composteras:
		_composteras[celda].nuevo_dia(dia)
		cambio.emit(celda)


func guardar() -> Array:
	var lista := []
	for celda: Vector2i in _composteras:
		var d: Dictionary = _composteras[celda].guardar()
		d["x"] = celda.x
		d["y"] = celda.y
		lista.append(d)
	return lista


func cargar(lista: Array) -> void:
	var antes := _composteras.keys()
	_composteras.clear()
	for d: Dictionary in lista:
		var composta := CompostaSim.new(datos)
		composta.cargar(d)
		_composteras[Vector2i(int(d["x"]), int(d["y"]))] = composta
	for celda in antes + _composteras.keys():
		cambio.emit(celda)
