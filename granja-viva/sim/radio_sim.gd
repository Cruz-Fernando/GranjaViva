class_name RadioSim
extends RefCounted
## La radio comunitaria Los Chorros: arma la transmisión del día, línea por línea.
## Saludo, pronóstico de mañana, 2 o 3 precios, una noticia de la vereda, los
## encargos que piden los vecinos y el cierre.
##
## Los textos salen de data/radio/radio.json (lo escribe el chat de personajes):
##   {"lineas": [{"id": "...", "tipo": "saludo|pronostico|precios|noticia|cierre",
##                "texto": "...", "cond": {...}, "peso": 1}]}
## Las condiciones son las mismas de los diálogos (Dialogos.cumple), con
## "clima_manana" para el pronóstico, y se elige igual: la más específica y, entre
## empatadas, al azar según "peso". En los textos van {producto}, {precio}, {dia}
## y {temporada}. Si falta el archivo o un tipo, se usa una frase de respaldo.
##
## Para no repetir siempre lo mismo, recuerda qué día se oyó cada línea
## (escuchadas) y entre las que cumplen elige la que hace más tiempo no suena;
## solo entre esas gana la más específica y después decide el peso. Así una
## noticia nueva (con su bandera) sale primero y después todas van rotando.
## La emisión de un día se arma una vez y se repite igual el resto del día.

const ARCHIVO := "res://data/radio/radio.json"
const ORDEN: Array[String] = ["saludo", "pronostico", "precios", "noticia", "cierre"]
## El tipo de la línea que se dice en vez de los precios cuando no hay ninguno que
## anunciar (Diana todavía no conoce nada que valga la pena).
const SIN_PRECIOS := "sin_precios"
const MIN_PRECIOS := 2
const MAX_PRECIOS := 3
## Frases que se dicen si el archivo no trae ese tipo (o no existe todavía).
const RESPALDO := {
	"saludo": "Buenos días, vereda Los Chorros. Esta es su radio comunitaria.",
	"precios": "{producto}: {precio} Duraznos.",
	"sin_precios": "De precios no hay novedad hoy: la plaza sigue igualita.",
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

## Cuándo sonó por última vez cada línea: id -> Fecha.dia_total(). Se guarda
## con la partida (Gente.guardar).
var escuchadas := {}

var _lineas := Dialogos.new()
## La emisión ya armada de un día, para que sea la misma todo el día.
var _dia_emision := -1
var _emision: Array[String] = []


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
## Con [param dia] (Fecha.dia_total()) usa la rotación: elige lo que hace más
## tiempo no suena y anota lo dicho en escuchadas. Sin él (-1) no recuerda nada.
## [param avisos] son frases ya armadas que van después de la noticia: los
## encargos que piden los vecinos (Metas.avisos_radio()).
func transmision(ctx: Dictionary, precios: Array, marcas: Dictionary, azar: RandomNumberGenerator, dia := -1, avisos: Array[String] = []) -> Array[String]:
	var dichas: Array = []
	var lineas: Array[String] = []
	for tipo in ORDEN:
		if tipo == "precios" and precios.is_empty():
			lineas.append(_decir(SIN_PRECIOS, ctx, marcas, dichas, azar, dia))
		elif tipo == "precios":
			for precio: Dictionary in precios:
				var con_precio := marcas.duplicate()
				con_precio.merge(precio, true)
				lineas.append(_decir(tipo, ctx, con_precio, dichas, azar, dia))
		else:
			lineas.append(_decir(tipo, ctx, marcas, dichas, azar, dia))
		if tipo == "noticia":
			lineas.append_array(avisos)
	return lineas


## La emisión del día [param dia]: la primera vez la arma con transmision() y
## las siguientes devuelve la misma, aunque cambie algo en el día.
func emision_del_dia(dia: int, ctx: Dictionary, precios: Array, marcas: Dictionary, azar: RandomNumberGenerator, avisos: Array[String] = []) -> Array[String]:
	if dia != _dia_emision:
		_emision = transmision(ctx, precios, marcas, azar, dia, avisos)
		_dia_emision = dia
	return _emision.duplicate()


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	return {"escuchadas": escuchadas.duplicate()}


func cargar(datos: Dictionary) -> void:
	escuchadas.clear()
	var guardadas: Variant = datos.get("escuchadas", {})
	if guardadas is Dictionary:
		for id in guardadas:
			escuchadas[String(id)] = int(guardadas[id])
	_dia_emision = -1


## De 2 a 3 productos al azar con su precio_venta: lo que paga el mercado.
## [param items] son fichas ItemData (Partida.items()). Solo los que Diana conoce
## ([param conocidos]: id -> true; null = todos) y que valen al menos
## [param minimo] (EconomiaData.precio_minimo_radio). Devuelve
## [{"id": &"frijol", "producto": "Fríjol", "precio": 15}], sin repetir; vacío si
## no hay ninguno (la radio dice entonces la línea SIN_PRECIOS).
static func elegir_precios(items: Array, azar: RandomNumberGenerator, conocidos: Variant = null, minimo := 1) -> Array:
	var candidatos := items.filter(func(item: ItemData) -> bool:
		return item.tipo == ItemData.Tipo.PRODUCTO and item.precio_venta >= maxi(1, minimo) \
			and (conocidos == null or conocidos.has(String(item.id))))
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


func _decir(tipo: String, ctx: Dictionary, marcas: Dictionary, dichas: Array, azar: RandomNumberGenerator, dia: int) -> String:
	var linea := elegir(tipo, ctx, dichas, azar)
	var texto: String
	if linea.is_empty():
		texto = _respaldo(tipo, ctx)
	else:
		texto = String(linea.get("texto", ""))
		dichas.append(linea.get("id"))
		if dia >= 0:
			escuchadas[String(linea.get("id"))] = dia
	return preparar(texto, marcas)


## La línea de ese tipo que toca: de las que cumplen y no se han dicho en esta
## emisión ([param dichas]), las que hace más tiempo no suenan (nunca = primero);
## entre ellas la más específica y, si empatan, el peso. {} si no hay ninguna.
func elegir(tipo: String, ctx: Dictionary, dichas: Array, azar: RandomNumberGenerator) -> Dictionary:
	var candidatas := _lineas.lineas_que_cumplen(_ID, tipo, ctx)
	var sin_repetir := candidatas.filter(func(l: Dictionary) -> bool: return not l.get("id") in dichas)
	if not sin_repetir.is_empty():
		candidatas = sin_repetir
	if candidatas.is_empty():
		return {}
	var mas_vieja := INF
	for linea: Dictionary in candidatas:
		mas_vieja = minf(mas_vieja, _ultima_vez(linea))
	candidatas = candidatas.filter(func(l: Dictionary) -> bool: return _ultima_vez(l) == mas_vieja)
	return Dialogos.al_azar_por_peso(Dialogos.mas_especificas(candidatas), azar)


## El día en que sonó por última vez (-1 si nunca).
func _ultima_vez(linea: Dictionary) -> float:
	return float(escuchadas.get(String(linea.get("id", "")), -1))


func _respaldo(tipo: String, ctx: Dictionary) -> String:
	if tipo == "pronostico":
		return RESPALDO_PRONOSTICO.get(ctx.get("clima_manana", ""), RESPALDO_PRONOSTICO[ClimaSim.SOL])
	return RESPALDO.get(tipo, "")
