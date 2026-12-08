class_name ColaMensajes
extends RefCounted
## La fila de avisos del HUD: los mensajes que llegan juntos (como los del amanecer)
## se muestran uno tras otro en vez de pisarse.
##
## Reglas:
## - Cada aviso dura DURACION (más si es largo, para alcanzar a leerlo).
## - Si hay otros esperando, uno normal se acorta a DURACION_CON_COLA; uno
##   importante (parto, desmayo, animal enfermo) dura siempre lo completo.
## - En la fila caben MAXIMO_EN_COLA normales: si llega otro, se descarta el más
##   viejo de los normales. Los importantes nunca se descartan.
## - Un aviso "de paso" (el nombre de lo que Diana tiene en la mano) lo reemplaza el
##   siguiente que llegue, y uno de paso nuevo reemplaza al de paso que esperaba.
## - El mismo texto dos veces seguidas no se repite: se reinicia su tiempo.
##
## No sabe de escenas: el HUD llama avanzar(delta) cada cuadro y dibuja texto_actual().

const DURACION := 2.5
## Lo que dura un aviso normal cuando hay otros esperando.
const DURACION_CON_COLA := 1.3
## Segundos de más por cada letra después de LETRAS_SIN_EXTRA (los avisos largos).
const EXTRA_POR_LETRA := 0.03
const LETRAS_SIN_EXTRA := 50
## Lo más que dura uno, por largo que sea.
const DURACION_MAXIMA := 6.0
const MAXIMO_EN_COLA := 4

## El aviso que se ve ahora: {"texto", "importante", "de_paso", "mostrado"} o vacío.
var actual: Dictionary = {}
## Los que esperan, en orden de llegada (sin "mostrado").
var pendientes: Array[Dictionary] = []


## Pone un aviso en la fila (o en pantalla si no hay ninguno).
func agregar(texto: String, importante := false, de_paso := false) -> void:
	if texto.strip_edges() == "":
		return
	var nuevo := {"texto": texto, "importante": importante, "de_paso": de_paso and not importante, "mostrado": 0.0}
	if actual.is_empty():
		actual = nuevo
		return
	if pendientes.is_empty() and actual["texto"] == texto:
		actual["mostrado"] = 0.0
		actual["importante"] = actual["importante"] or importante
		return
	if not pendientes.is_empty() and pendientes.back()["texto"] == texto:
		pendientes.back()["importante"] = pendientes.back()["importante"] or importante
		return
	if nuevo["de_paso"]:
		pendientes.assign(pendientes.filter(func(p: Dictionary) -> bool: return not p["de_paso"]))
	if actual["de_paso"] and pendientes.is_empty():
		actual = nuevo
		return
	pendientes.append(nuevo)
	_recortar()


## Pasa el tiempo. Devuelve true si cambió el aviso que se ve (o se acabó).
func avanzar(delta: float) -> bool:
	if actual.is_empty():
		return false
	actual["mostrado"] += delta
	if actual["mostrado"] < duracion_actual():
		return false
	if pendientes.is_empty():
		actual = {}
	else:
		actual = pendientes.pop_front()
		actual["mostrado"] = 0.0
	return true


func texto_actual() -> String:
	return "" if actual.is_empty() else String(actual["texto"])


func hay_aviso() -> bool:
	return not actual.is_empty()


## Segundos que le quedan al aviso de ahora (0 si no hay).
func restante() -> float:
	if actual.is_empty():
		return 0.0
	return maxf(0.0, duracion_actual() - float(actual["mostrado"]))


## Lo que debe durar el aviso de ahora, según si hay otros esperando.
func duracion_actual() -> float:
	if actual.is_empty():
		return 0.0
	var completa := ColaMensajes.duracion_de(actual["texto"])
	if pendientes.is_empty() or actual["importante"]:
		return completa
	return minf(completa, DURACION_CON_COLA)


## Lo que dura un aviso solo en pantalla: DURACION, más un poco si es largo.
static func duracion_de(texto: String) -> float:
	var extra := maxi(0, texto.length() - LETRAS_SIN_EXTRA) * EXTRA_POR_LETRA
	return minf(DURACION + extra, DURACION_MAXIMA)


## Borra todo (al cargar una partida, por ejemplo).
func vaciar() -> void:
	actual = {}
	pendientes.clear()


## Si hay demasiados esperando, se van los normales más viejos.
func _recortar() -> void:
	var normales := pendientes.filter(func(p: Dictionary) -> bool: return not p["importante"]).size()
	while normales > MAXIMO_EN_COLA:
		for i in pendientes.size():
			if not pendientes[i]["importante"]:
				pendientes.remove_at(i)
				break
		normales -= 1
