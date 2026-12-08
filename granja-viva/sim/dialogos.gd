class_name Dialogos
extends RefCounted
## Elige qué dice cada personaje según el momento. Lee los archivos de
## data/dialogos/ y sigue las reglas de docs/personajes/relaciones.md:
##   1. se descartan las líneas que no cumplen todas sus condiciones
##   2. ganan las más específicas (las que tienen más condiciones)
##   3. entre empatadas se elige al azar según "peso"
##   4. no se repiten las 3 últimas que dijo ese personaje
##   5. con la memoria de lo dicho (id -> día) rota: una charla no se repite
##      hasta haber dicho las demás que cumplen (o hasta DIAS_SIN_REPETIR días)
##
## Las líneas "comunes" (de data/dialogos/diana.json) las puede decir cualquier
## vecino: se usan si su archivo no trae nada para el momento, o si son más
## específicas que lo suyo en los tipos "del momento" (un saludo con lluvia le
## gana a un saludo cualquiera).
##
## El contexto es un diccionario con lo que se sabe del momento: corazones,
## confianza, animos, romance, temporada, clima, clima_manana (el pronóstico, para
## la radio), hora, lugar, dia_semana, banderas y objetos (lo que lleva Diana en
## la mochila: id -> cuántos, para la condición tiene_objeto).

const NO_REPETIR := 3
## Días que tiene que esperar una línea ya dicha para volver a contar como nueva.
const DIAS_SIN_REPETIR := 14
## El archivo de Diana: su banco de respuestas y las líneas comunes. No es un vecino.
const ARCHIVO_DIANA := "diana.json"
## Tipos en los que manda el momento: primero gana la más específica (un saludo de
## lluvia) y solo entre esas se rota. En los demás (la charla) primero se rota.
const TIPOS_DEL_MOMENTO: Array[String] = ["saludo", "reencuentro", "despedida", "cierre", "replica", "reaccion_amable"]

var _datos := {}
## Líneas que puede decir cualquier vecino ("comunes" de diana.json).
var _comunes: Array = []


func cargar_carpeta(carpeta: String) -> void:
	for archivo in ResourceLoader.list_directory(carpeta):
		if archivo == ARCHIVO_DIANA:
			cargar_comunes(FileAccess.get_file_as_string(carpeta + archivo))
		elif archivo.ends_with(".json"):
			cargar_texto(StringName(archivo.get_basename()), FileAccess.get_file_as_string(carpeta + archivo))


## Las líneas "comunes" del archivo de Diana.
func cargar_comunes(texto: String) -> void:
	var datos: Variant = JSON.parse_string(texto)
	if datos is Dictionary and datos.get("comunes") is Array:
		_comunes = datos["comunes"]
	else:
		push_error("El archivo de Diana (diana.json) está mal escrito")


func cargar_texto(id: StringName, texto: String) -> void:
	var datos: Variant = JSON.parse_string(texto)
	if datos is Dictionary:
		_datos[id] = datos
	else:
		push_error("Diálogo de %s mal escrito" % id)


func tiene(id: StringName) -> bool:
	return _datos.has(id)


static func cumple(cond: Dictionary, ctx: Dictionary) -> bool:
	for clave in cond:
		var valor: Variant = cond[clave]
		match clave:
			"corazones_min":
				if ctx.get("corazones", 0) < valor: return false
			"corazones_max":
				if ctx.get("corazones", 0) > valor: return false
			"confianza_min":
				if ctx.get("confianza", 0) < valor: return false
			"confianza_max":
				if ctx.get("confianza", 0) > valor: return false
			"animo":
				if ctx.get("animos", {}).get(valor, 0.0) < 1.0: return false
			"hora":
				var hora: float = ctx.get("hora", 12.0)
				if hora < valor[0] or hora >= valor[1]: return false
			"bandera":
				if not ctx.get("banderas", {}).has(valor): return false
			"sin_bandera":
				if ctx.get("banderas", {}).has(valor): return false
			"romance", "temporada", "clima", "clima_manana", "lugar", "dia_semana", "tono", "tema":
				if ctx.get(clave, "") != valor: return false
			"energia_max":
				# Diana cansada: {"energia_max": 0.25} = le queda un cuarto o menos.
				if ctx.get("energia", 1.0) > valor: return false
			"vida_max":
				# Diana herida: {"vida_max": 0.5} = con la mitad de la vida o menos.
				if ctx.get("vida", 1.0) > valor: return false
			"cumpleanos":
				# {"cumpleanos": true}: hoy cumple años el vecino que habla.
				if bool(ctx.get("cumpleanos", false)) != bool(valor): return false
			"tiene_objeto":
				# {"tiene_objeto": "leche_buena", "cantidad": 3}: Diana lleva al menos esos.
				if int(ctx.get("objetos", {}).get(String(valor), 0)) < cantidad_de(cond): return false
			"cantidad":
				if not cond.has("tiene_objeto"): return false  # solo va junto a tiene_objeto
			_:
				return false  # condición que todavía no se entiende: mejor no decirla
	return true


## El "cantidad" que acompaña a tiene_objeto, da_objeto o quita_objeto
## ({"da_objeto": "colino_platano", "cantidad": 2}), o 1 si no lo trae o no sirve.
## El JSON trae los números como decimales.
static func cantidad_de(datos: Dictionary) -> int:
	var cantidad: Variant = datos.get("cantidad", 1)
	if not (cantidad is int or cantidad is float):
		return 1
	return maxi(1, roundi(cantidad))


## La línea de ese tipo que mejor encaja, o un diccionario vacío si no hay.
## [param ultimas]: ids que no se dicen si hay otra (lo de esta conversación).
## [param dichas]: id -> día (Fecha.dia_total) en que se dijo por última vez, y
## [param hoy] el día de hoy: con eso rota (ver menos_recientes).
func elegir_linea(id: StringName, tipo: String, ctx: Dictionary, ultimas: Array = [], azar: RandomNumberGenerator = null, dichas: Dictionary = {}, hoy := -1) -> Dictionary:
	var candidatas := candidatas_con_comunes(id, tipo, ctx)
	if candidatas.is_empty():
		return {}
	var sin_repetir := candidatas.filter(func(l: Dictionary) -> bool: return not l.get("id") in ultimas)
	if not sin_repetir.is_empty():
		candidatas = sin_repetir
	if tipo in TIPOS_DEL_MOMENTO:
		candidatas = menos_recientes(mas_especificas(candidatas), dichas, hoy)
	else:
		candidatas = mas_especificas(menos_recientes(candidatas, dichas, hoy))
	return al_azar_por_peso(candidatas, azar)


## Las del vecino que cumplen y, de las comunes, las que sirven: todas si el
## vecino no tiene ninguna; si tiene, solo las que tienen condiciones y son al
## menos tan específicas como las suyas (así compiten con ellas por el momento).
func candidatas_con_comunes(id: StringName, tipo: String, ctx: Dictionary) -> Array:
	var propias := lineas_que_cumplen(id, tipo, ctx)
	var comunes := _comunes.filter(func(l: Dictionary) -> bool: return l.get("tipo") == tipo and cumple(l.get("cond", {}), ctx))
	if propias.is_empty():
		return comunes
	var la_propia := especificidad(propias)
	return propias + comunes.filter(func(l: Dictionary) -> bool:
		var cuantas := cuenta_conds(l.get("cond", {}))
		return cuantas > 0 and cuantas >= la_propia)


## De [param lineas], las que no se han dicho (o hace DIAS_SIN_REPETIR días o más).
## Si todas se dijeron hace poco, las que hace más tiempo no se dicen.
static func menos_recientes(lineas: Array, dichas: Dictionary, hoy := -1) -> Array:
	if dichas.is_empty() or lineas.is_empty():
		return lineas
	var nuevas := lineas.filter(func(l: Dictionary) -> bool:
		var dia := int(dichas.get(String(l.get("id", "")), -1))
		return dia < 0 or (hoy >= 0 and hoy - dia >= DIAS_SIN_REPETIR))
	if not nuevas.is_empty():
		return nuevas
	var mas_vieja := 1 << 30
	for linea: Dictionary in lineas:
		mas_vieja = mini(mas_vieja, int(dichas[String(linea.get("id", ""))]))
	return lineas.filter(func(l: Dictionary) -> bool: return int(dichas[String(l.get("id", ""))]) == mas_vieja)


## Todas las líneas de ese tipo que cumplen sus condiciones, en el orden del archivo.
func lineas_que_cumplen(id: StringName, tipo: String, ctx: Dictionary) -> Array:
	if not tiene(id):
		return []
	var candidatas: Array = []
	for linea: Dictionary in _datos[id].get("lineas", []):
		if linea.get("tipo") == tipo and cumple(linea.get("cond", {}), ctx):
			candidatas.append(linea)
	return candidatas


## Las que tienen más condiciones (las más específicas) de [param lineas].
static func mas_especificas(lineas: Array) -> Array:
	var mas_especifica := especificidad(lineas)
	return lineas.filter(func(l: Dictionary) -> bool: return cuenta_conds(l.get("cond", {})) == mas_especifica)


## Cuántas condiciones tiene la más específica de [param lineas] (0 si no hay).
static func especificidad(lineas: Array) -> int:
	var mas_especifica := 0
	for linea: Dictionary in lineas:
		mas_especifica = maxi(mas_especifica, cuenta_conds(linea.get("cond", {})))
	return mas_especifica


## Cuánto pesa una "cond" para ver qué tan específica es: una por condición; el
## cumpleaños del vecino vale por tres (gana a lugar + hora: ese día no se habla
## de otra cosa) y Diana cansada o herida, por dos (se nota antes que la hora).
static func cuenta_conds(cond: Dictionary) -> int:
	var cuenta := cond.size()
	if cond.get("cumpleanos", false):
		cuenta += 2
	if cond.has("energia_max") or cond.has("vida_max"):
		cuenta += 1
	return cuenta


## La primera escena que se abre sola (tiene condiciones), las cumple y no se ha visto.
func escena_para(id: StringName, ctx: Dictionary, vistas: Dictionary = {}) -> Dictionary:
	if not tiene(id):
		return {}
	for escena: Dictionary in _datos[id].get("escenas", []):
		if escena.has("cond") and not vistas.has(escena.get("id")) and cumple(escena["cond"], ctx):
			return escena
	return {}


func escena(id: StringName, escena_id: String) -> Dictionary:
	if not tiene(id):
		return {}
	for e: Dictionary in _datos[id].get("escenas", []):
		if e.get("id") == escena_id:
			return e
	return {}


## Una de [param lineas] al azar según su "peso" (1 si no lo trae).
static func al_azar_por_peso(lineas: Array, azar: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for linea in lineas:
		total += float(linea.get("peso", 1))
	var tiro := (azar.randf() if azar else randf()) * total
	for linea in lineas:
		tiro -= float(linea.get("peso", 1))
		if tiro <= 0.0:
			return linea
	return lineas[-1]
