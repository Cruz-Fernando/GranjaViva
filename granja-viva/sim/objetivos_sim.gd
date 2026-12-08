class_name ObjetivosSim
extends RefCounted
## Los objetivos de la historia que guían a quien empieza: "Arregle la cerca del
## corral", "Compre su primera gallina", "Ordeñe a Lucero"... Salen de las
## banderas que ya existen y de lo que Diana conoce (Partida.conocidos), así que
## no se guardan: se calculan.
##
## Los textos están en data/objetivos/historia.json (los pueden escribir los
## guionistas), en el orden en que se muestran:
##   {"objetivos": [{"id": "...", "texto": "...", "aviso": "...", "cuando": {...}, "hecho": {...}}]}
## "cuando" dice desde cuándo se muestra (vacío: desde el principio), "hecho"
## cuándo se cumplió y "aviso" lo que dice el HUD al cumplirlo (sin él, el texto). Condiciones: "bandera" y "sin_bandera" (un id o una lista),
## "conoce_alguno" (lista de objetos: Diana tiene, cosechó o vendió alguno).
## En el texto, {tramos} son los tramos de la cerca del corral ya arreglados.

const ARCHIVO := "res://data/objetivos/historia.json"
## Cuántos se muestran a la vez: los primeros pendientes de la lista.
const A_LA_VEZ := 3

var lista: Array[Dictionary] = []


## Lee el JSON. Devuelve false si no existe o está mal escrito (sin objetivos).
func cargar_archivo(ruta := ARCHIVO) -> bool:
	if not FileAccess.file_exists(ruta):
		return false
	return cargar_texto(FileAccess.get_file_as_string(ruta))


func cargar_texto(texto: String) -> bool:
	lista.clear()
	var json := JSON.new()
	var datos: Variant = json.data if json.parse(texto) == OK else null
	if not datos is Dictionary or not datos.get("objetivos") is Array:
		push_warning("Los objetivos (historia.json) están mal escritos.")
		return false
	for o: Variant in datos["objetivos"]:
		if o is Dictionary and o.has("id") and o.has("texto"):
			lista.append(o)
	return true


## [param estado]: {"banderas": {...}, "conocidos": {id en texto: true}}.
static func cumple(cond: Dictionary, estado: Dictionary) -> bool:
	var banderas: Dictionary = estado.get("banderas", {})
	for clave in cond:
		var valor: Variant = cond[clave]
		var ids: Array = valor if valor is Array else [valor]
		match clave:
			"bandera":
				if not ids.all(func(b: Variant) -> bool: return banderas.has(String(b))): return false
			"sin_bandera":
				if ids.any(func(b: Variant) -> bool: return banderas.has(String(b))): return false
			"conoce_alguno":
				var conocidos: Dictionary = estado.get("conocidos", {})
				if not ids.any(func(i: Variant) -> bool: return conocidos.has(String(i))): return false
			_:
				return false  # condición que no se entiende: mejor no mostrarlo
	return true


func mostrar(objetivo: Dictionary, estado: Dictionary) -> bool:
	return cumple(objetivo.get("cuando", {}), estado)


func hecho(objetivo: Dictionary, estado: Dictionary) -> bool:
	return cumple(objetivo.get("hecho", {}), estado)


## Los que hay que mostrar ahora: los primeros A_LA_VEZ que ya se abrieron y
## todavía no se cumplen, en el orden del archivo.
func pendientes(estado: Dictionary) -> Array[Dictionary]:
	var lista_pendientes: Array[Dictionary] = []
	for o in lista:
		if mostrar(o, estado) and not hecho(o, estado):
			lista_pendientes.append(o)
			if lista_pendientes.size() >= A_LA_VEZ:
				break
	return lista_pendientes


func por_id(id: String) -> Dictionary:
	for o in lista:
		if String(o["id"]) == id:
			return o
	return {}


## El texto con las marcas cambiadas ({tramos}).
static func texto(objetivo: Dictionary, estado: Dictionary) -> String:
	return String(objetivo.get("texto", "")).replace("{tramos}", str(tramos(estado.get("banderas", {}))))


## Tramos de la cerca del corral ya arreglados (banderas cerca_corral_tramo_1 a _4).
static func tramos(banderas: Dictionary) -> int:
	var cuantos := 0
	for i in range(1, 5):
		if banderas.has("cerca_corral_tramo_%d" % i):
			cuantos += 1
	return cuantos
