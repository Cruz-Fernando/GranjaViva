class_name RadioSim
extends RefCounted
## La radio comunitaria Los Chorros: arma la transmisión del día, línea por línea.
## Saludo, pronóstico de mañana, 2 o 3 precios, una noticia de la vereda y el cierre.
##
## Los textos salen de data/radio/radio.json (lo escribe el chat de personajes):
##   {"lineas": [{"id": "...", "tipo": "saludo|pronostico|precios|noticia|cierre",
##                "texto": "...", "cond": {...}, "peso": 1}]}
## Las condiciones son las mismas de los diálogos (Dialogos.cumple), con
## "clima_manana" para el pronóstico, y se elige igual: la más específica y, entre
## empatadas, al azar según "peso". En los textos van {producto}, {precio}, {dia}
## y {temporada}. Si falta el archivo o un tipo, se usa una frase de respaldo.

const ARCHIVO := "res://data/radio/radio.json"
const ORDEN: Array[String] = ["saludo", "pronostico", "precios", "noticia", "cierre"]
const MIN_PRECIOS := 2
const MAX_PRECIOS := 3
## Frases que se dicen si el archivo no trae ese tipo (o no existe todavía).
const RESPALDO := {
	"saludo": "Buenos días, vereda Los Chorros. Esta es su radio comunitaria.",
	"precios": "{producto}: {precio}.",
	"noticia": "Por la vereda todo en calma. Un saludo a los que madrugan a ordeñar.",
	"cierre": "Eso fue todo por hoy. ¡Que les rinda la jornada!",
}
const RESPALDO_PRONOSTICO := {
	ClimaSim.SOL: "Para mañana se espera sol y cielo despejado. No se olviden de regar.",
	ClimaSim.NUBLADO: "Mañana amanece nublado, pero sin lluvia: toca regar.",
	ClimaSim.LLUVIA: "Para mañana se anuncia lluvia: la tierra amanece regada.",
}
## Id con que se guardan las líneas en Dialogos (se reusa su forma de elegir).
const _ID := &"radio"

var _lineas := Dialogos.new()


## Lee radio.json. Devuelve false si no existe o está mal escrito (se usará el respaldo).
func cargar_archivo(ruta := ARCHIVO) -> bool:
	if not FileAccess.file_exists(ruta):
		return false
	return cargar_texto(FileAccess.get_file_as_string(ruta))


## Las pruebas cargan el JSON desde texto.
func cargar_texto(texto: String) -> bool:
	var json := JSON.new()
	var datos: Variant = json.data if json.parse(texto) == OK else null
	if not datos is Dictionary or not datos.get("lineas") is Array:
		push_warning("La radio (radio.json) está mal escrita: se usan las frases de respaldo.")
		_lineas = Dialogos.new()
		return false
	_lineas = Dialogos.new()
	_lineas.cargar_texto(_ID, texto)
	return true


## Si el archivo trae alguna línea de ese tipo que cumpla con [param ctx].
func tiene_tipo(tipo: String, ctx: Dictionary) -> bool:
	return not _lineas.elegir_linea(_ID, tipo, ctx).is_empty()


## La transmisión completa, en orden. [param ctx] es el de Gente.contexto_general()
## (con "clima_manana"). [param precios] son los de elegir_precios() con el precio ya
## en texto: [{"producto": "Fríjol", "precio": "15 Dz"}]. [param marcas] trae
## "dia" y "temporada" para los textos.
func transmision(ctx: Dictionary, precios: Array, marcas: Dictionary, azar: RandomNumberGenerator) -> Array[String]:
	var dichas: Array = []
	var lineas: Array[String] = []
	for tipo in ORDEN:
		if tipo == "precios":
			for precio: Dictionary in precios:
				var con_precio := marcas.duplicate()
				con_precio.merge(precio, true)
				lineas.append(_decir(tipo, ctx, con_precio, dichas, azar))
		else:
			lineas.append(_decir(tipo, ctx, marcas, dichas, azar))
	return lineas


## De 2 a 3 productos al azar con su precio_venta: lo que paga el mercado.
## [param items] son fichas ItemData (Partida.items()). Devuelve
## [{"id": &"frijol", "producto": "Fríjol", "precio": 15}], sin repetir.
static func elegir_precios(items: Array, azar: RandomNumberGenerator) -> Array:
	var candidatos := items.filter(func(item: ItemData) -> bool: return item.tipo == ItemData.Tipo.PRODUCTO and item.precio_venta > 0)
	candidatos.sort_custom(func(a: ItemData, b: ItemData) -> bool: return String(a.id) < String(b.id))
	var elegidos := []
	var cuantos := mini(azar.randi_range(MIN_PRECIOS, MAX_PRECIOS), candidatos.size())
	for i in cuantos:
		var item: ItemData = candidatos.pop_at(azar.randi_range(0, candidatos.size() - 1))
		elegidos.append({"id": item.id, "producto": item.nombre, "precio": item.precio_venta})
	return elegidos


## Cambia {producto}, {precio}, {dia} y {temporada} por lo de [param marcas].
static func preparar(texto: String, marcas: Dictionary) -> String:
	for clave in ["producto", "precio", "dia", "temporada"]:
		if marcas.has(clave):
			texto = texto.replace("{%s}" % clave, str(marcas[clave]))
	return texto


func _decir(tipo: String, ctx: Dictionary, marcas: Dictionary, dichas: Array, azar: RandomNumberGenerator) -> String:
	var linea := _lineas.elegir_linea(_ID, tipo, ctx, dichas, azar)
	var texto: String
	if linea.is_empty():
		texto = _respaldo(tipo, ctx)
	else:
		texto = String(linea.get("texto", ""))
		dichas.append(linea.get("id"))
	return preparar(texto, marcas)


func _respaldo(tipo: String, ctx: Dictionary) -> String:
	if tipo == "pronostico":
		return RESPALDO_PRONOSTICO.get(ctx.get("clima_manana", ""), RESPALDO_PRONOSTICO[ClimaSim.SOL])
	return RESPALDO.get(tipo, "")
