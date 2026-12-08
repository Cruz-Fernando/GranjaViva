class_name CharlaSim
extends RefCounted
## Lo que Diana contesta en una charla normal con un vecino, y lo que el vecino le
## devuelve cuando no tiene una réplica propia. Lee data/dialogos/diana.json
## (formato en docs/personajes/relaciones.md, "Responder en una charla"):
##   "tratos":      id del vecino -> cómo le dice Diana ("abuela", "don Aurelio")
##   "respuestas":  tema -> tono -> frases de Diana (el tema "_" sirve para todo)
##   "despedidas":  frases de Diana para irse, con condiciones del momento
##   "replicas":    tema -> tono -> lo que contesta cualquier vecino
##   "comunes":     líneas que puede decir cualquier vecino (las lee Dialogos)
##
## Una frase puede ser texto o {"texto", "cond", "replica", "peso"}. "cond" son las
## condiciones de Dialogos.cumple. En los textos, {trato} es cómo le dice Diana a
## ese vecino.
##
## Después de cada línea de un vecino Diana tiene dos respuestas con sentido: la
## primera amable (suma cariño una vez al día) y la segunda de otro tono (curiosa,
## chistosa o seria). Primero se usan las que trae la línea ("respuestas"); si no
## trae, las del banco según el "tema" de la línea. No repite una frase que ya dijo
## hoy con ese vecino ([param evitar]) mientras haya otra.

const ARCHIVO := "res://data/dialogos/diana.json"
const AMABLE := "amable"
## Los tonos que no son el amable: de aquí sale la segunda respuesta.
const OTROS_TONOS: Array[String] = ["curiosa", "chistosa", "seria"]
## El tema que sirve para cualquier línea.
const GENERAL := "_"
## Condiciones que mandan sobre las demás al elegir qué dice Diana (ver del_momento).
const CONDS_DEL_MOMENTO: Array[String] = ["cumpleanos", "energia_max", "vida_max"]
const TEMAS: Array[String] = [
	"saludo", "pregunta", "consejo", "queja", "chisme", "broma", "noticia", "triste",
	"recuerdo", "opinion", "agradece", "rechazo", "molesto", "celos", "pedido",
	"coqueteo", "carino",
]
## El tema de una línea que no lo trae, según su tipo.
const TEMA_POR_TIPO := {
	"saludo": "saludo", "reencuentro": "saludo", "regalo_ama": "agradece",
	"regalo_gusta": "agradece", "regalo_neutro": "agradece", "cumpleanos": "agradece",
	"favor_gracias": "agradece", "regalo_disgusta": "rechazo", "regalo_odia": "rechazo",
	"favor_pide": "pedido", "favor_vencido": "molesto", "resentido": "molesto",
	"celos": "celos", "coqueteo": "coqueteo", "extrana": "carino",
}

var _banco := {}


func cargar_archivo(ruta := ARCHIVO) -> bool:
	if not FileAccess.file_exists(ruta):
		return false
	return cargar_texto(FileAccess.get_file_as_string(ruta))


func cargar_texto(texto: String) -> bool:
	var datos: Variant = JSON.parse_string(texto)
	if not datos is Dictionary:
		push_error("El archivo de Diana (diana.json) está mal escrito")
		return false
	_banco = datos
	return true


## Cómo le dice Diana a ese vecino ("abuela", "don Efraín"...). Vacío si no se sabe.
func trato(id: StringName) -> String:
	return String(_banco.get("tratos", {}).get(String(id), ""))


## El tema de [param linea]: el que trae, o el de su tipo, o el general.
static func tema_de(linea: Dictionary) -> String:
	return String(linea.get("tema", TEMA_POR_TIPO.get(linea.get("tipo", ""), GENERAL)))


## Las dos respuestas de Diana a [param linea]: [amable, de otro tono]. Cada una es
## {"texto", "tono", "tema", "accion": "responder"} y, si las trae, "replica",
## "efectos" y "sigue". [param trato] cambia {trato} en los textos.
func opciones(linea: Dictionary, ctx: Dictionary, evitar: Array, azar: RandomNumberGenerator, p_trato := "") -> Array:
	var tema := tema_de(linea)
	var propias := _frases(linea.get("respuestas", []), ctx, p_trato).filter(func(f: Dictionary) -> bool: return not f["texto"] in evitar)
	var amables := propias.filter(func(f: Dictionary) -> bool: return f.get("tono", AMABLE) == AMABLE)
	var otras := propias.filter(func(f: Dictionary) -> bool: return f.get("tono", AMABLE) != AMABLE)
	var primera: Dictionary = _al_azar(amables, azar) if not amables.is_empty() else _del_banco(tema, [AMABLE], ctx, evitar, azar, p_trato)
	var ya := evitar.duplicate()
	ya.append(primera["texto"])
	otras = otras.filter(func(f: Dictionary) -> bool: return f["texto"] != primera["texto"])
	var tonos := OTROS_TONOS.duplicate()
	_barajar(tonos, azar)
	var segunda: Dictionary = _al_azar(otras, azar) if not otras.is_empty() else _del_banco(tema, tonos, ctx, ya, azar, p_trato)
	var elegidas := []
	for opcion: Dictionary in [primera, segunda]:
		var lista := opcion.duplicate()
		lista["tono"] = lista.get("tono", AMABLE)
		lista["tema"] = tema
		lista["accion"] = "responder"
		lista.erase("cond")
		lista.erase("peso")
		if not lista.has("replica") and linea.has("replica"):
			lista["replica"] = linea["replica"]
		elegidas.append(lista)
	return elegidas


## La despedida de Diana que mejor encaja con el momento (de noche, con lluvia...).
## {"texto", "accion": "adios"}.
func despedida(ctx: Dictionary, evitar: Array, azar: RandomNumberGenerator, p_trato := "") -> Dictionary:
	var frases := _frases(_banco.get("despedidas", []), ctx, p_trato)
	var nuevas := frases.filter(func(f: Dictionary) -> bool: return not f["texto"] in evitar)
	if not nuevas.is_empty():
		frases = nuevas
	if frases.is_empty():
		return {"texto": "Bueno, me voy yendo. Que esté bien.", "accion": "adios"}
	var elegida := Dialogos.al_azar_por_peso(Dialogos.mas_especificas(del_momento(frases)), azar)
	return {"texto": elegida["texto"], "accion": "adios"}


## Lo que le contesta cualquier vecino a una respuesta de ese tema y tono. Con
## [param solo_tema] no busca en el tema general. "" si no hay.
func replica_general(tema: String, tono: String, ctx: Dictionary, evitar: Array, azar: RandomNumberGenerator, solo_tema := false) -> String:
	var replicas: Dictionary = _banco.get("replicas", {})
	var temas := [tema] if solo_tema or tema == GENERAL else [tema, GENERAL]
	for cual: String in temas:
		var frases := _frases(replicas.get(cual, {}).get(tono, []), ctx)
		var nuevas := frases.filter(func(f: Dictionary) -> bool: return not f["texto"] in evitar)
		if not nuevas.is_empty():
			return _al_azar(nuevas, azar)["texto"]
	return ""


## Una respuesta del banco para ese tema, probando los tonos en orden: primero las
## del tema, después las generales y, si todas se dijeron hoy, una repetida.
func _del_banco(tema: String, tonos: Array, ctx: Dictionary, evitar: Array, azar: RandomNumberGenerator, p_trato: String) -> Dictionary:
	var respuestas: Dictionary = _banco.get("respuestas", {})
	var temas := [tema] if tema == GENERAL else [tema, GENERAL]
	for repetir in [false, true]:
		for cual: String in temas:
			for tono: String in tonos:
				var frases := _frases(respuestas.get(cual, {}).get(tono, []), ctx, p_trato)
				if not repetir:
					frases = frases.filter(func(f: Dictionary) -> bool: return not f["texto"] in evitar)
				if not frases.is_empty():
					var elegida := _al_azar(del_momento(frases), azar)
					elegida["tono"] = tono
					return elegida
	return {"texto": "Ajá.", "tono": tonos[0]}


## Si alguna de [param frases] habla de cómo está Diana (cansada, herida) o del
## cumpleaños del vecino, solo esas: eso se nota antes que la hora o el clima.
static func del_momento(frases: Array) -> Array:
	var urgentes := frases.filter(func(f: Dictionary) -> bool:
		var cond: Dictionary = f.get("cond", {})
		return CONDS_DEL_MOMENTO.any(func(c: String) -> bool: return cond.has(c)))
	return urgentes if not urgentes.is_empty() else frases


## Las frases de [param lista] que cumplen su "cond", como diccionarios con el
## texto ya listo ({trato} cambiado).
func _frases(lista: Variant, ctx: Dictionary, p_trato := "") -> Array:
	var frases := []
	if not lista is Array:
		return frases
	for frase: Variant in lista:
		var dicc: Dictionary = {"texto": frase} if frase is String else (frase as Dictionary).duplicate()
		if not Dialogos.cumple(dicc.get("cond", {}), ctx):
			continue
		dicc["texto"] = poner_trato(String(dicc.get("texto", "")), p_trato)
		frases.append(dicc)
	return frases


## Cambia {trato}. Sin trato, se quita con la coma que lo acompaña: "Gracias, {trato}." -> "Gracias."
static func poner_trato(texto: String, p_trato: String) -> String:
	if p_trato != "":
		return texto.replace("{trato}", p_trato)
	return texto.replace(", {trato}", "").replace(" {trato}", "").replace("{trato}", "")


static func _al_azar(frases: Array, azar: RandomNumberGenerator) -> Dictionary:
	return Dialogos.al_azar_por_peso(frases, azar).duplicate()


static func _barajar(lista: Array, azar: RandomNumberGenerator) -> void:
	for i in range(lista.size() - 1, 0, -1):
		var j := azar.randi_range(0, i) if azar else randi_range(0, i)
		var tmp: Variant = lista[i]
		lista[i] = lista[j]
		lista[j] = tmp
