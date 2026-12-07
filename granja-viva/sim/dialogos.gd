class_name Dialogos
extends RefCounted
## Elige qué dice cada personaje según el momento. Lee los archivos de
## data/dialogos/ y sigue las reglas de docs/personajes/relaciones.md:
##   1. se descartan las líneas que no cumplen todas sus condiciones
##   2. ganan las más específicas (las que tienen más condiciones)
##   3. entre empatadas se elige al azar según "peso"
##   4. no se repiten las 3 últimas que dijo ese personaje
##
## El contexto es un diccionario con lo que se sabe del momento: corazones,
## confianza, animos, romance, temporada, clima, clima_manana (el pronóstico, para
## la radio), hora, lugar, dia_semana, banderas y objetos (lo que lleva Diana en
## la mochila: id -> cuántos, para la condición tiene_objeto).

const NO_REPETIR := 3

var _datos := {}


func cargar_carpeta(carpeta: String) -> void:
	for archivo in ResourceLoader.list_directory(carpeta):
		if archivo.ends_with(".json"):
			cargar_texto(StringName(archivo.get_basename()), FileAccess.get_file_as_string(carpeta + archivo))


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
			"romance", "temporada", "clima", "clima_manana", "lugar", "dia_semana":
				if ctx.get(clave, "") != valor: return false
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
func elegir_linea(id: StringName, tipo: String, ctx: Dictionary, ultimas: Array = [], azar: RandomNumberGenerator = null) -> Dictionary:
	var candidatas := lineas_que_cumplen(id, tipo, ctx)
	if candidatas.is_empty():
		return {}
	var sin_repetir := candidatas.filter(func(l: Dictionary) -> bool: return not l.get("id") in ultimas)
	if not sin_repetir.is_empty():
		candidatas = sin_repetir
	return al_azar_por_peso(mas_especificas(candidatas), azar)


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
	var mas_especifica := 0
	for linea: Dictionary in lineas:
		mas_especifica = maxi(mas_especifica, linea.get("cond", {}).size())
	return lineas.filter(func(l: Dictionary) -> bool: return l.get("cond", {}).size() == mas_especifica)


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
