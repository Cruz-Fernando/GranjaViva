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
## la radio), hora, lugar, dia_semana y banderas.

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
			_:
				return false  # condición que todavía no se entiende: mejor no decirla
	return true


## La línea de ese tipo que mejor encaja, o un diccionario vacío si no hay.
func elegir_linea(id: StringName, tipo: String, ctx: Dictionary, ultimas: Array = [], azar: RandomNumberGenerator = null) -> Dictionary:
	if not tiene(id):
		return {}
	var candidatas: Array = []
	for linea: Dictionary in _datos[id].get("lineas", []):
		if linea.get("tipo") == tipo and cumple(linea.get("cond", {}), ctx):
			candidatas.append(linea)
	if candidatas.is_empty():
		return {}
	var sin_repetir := candidatas.filter(func(l: Dictionary) -> bool: return not l.get("id") in ultimas)
	if not sin_repetir.is_empty():
		candidatas = sin_repetir
	var mas_especifica := 0
	for linea in candidatas:
		mas_especifica = maxi(mas_especifica, linea.get("cond", {}).size())
	candidatas = candidatas.filter(func(l: Dictionary) -> bool: return l.get("cond", {}).size() == mas_especifica)
	return _al_azar_por_peso(candidatas, azar)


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


static func _al_azar_por_peso(lineas: Array, azar: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for linea in lineas:
		total += float(linea.get("peso", 1))
	var tiro := (azar.randf() if azar else randf()) * total
	for linea in lineas:
		tiro -= float(linea.get("peso", 1))
		if tiro <= 0.0:
			return linea
	return lineas[-1]
