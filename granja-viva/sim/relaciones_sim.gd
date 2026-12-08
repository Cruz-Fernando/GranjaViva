class_name RelacionesSim
extends RefCounted
## Lo que cada personaje siente por Diana: cariño (en puntos; 10 puntos son un
## corazón), confianza (0 a 100) y ánimos (0 a 3), más las banderas de la historia.
## Las reglas salen de docs/personajes/relaciones.md.

signal cambio(personaje: StringName)

const CARINO_MIN := -30
const CARINO_MAX := 100
## Cariño por hablarle la primera vez en el día.
const POR_HABLAR := 2
## Cariño por responderle con amabilidad (una vez al día).
const POR_AMABILIDAD := 1
## Cariño según qué tanto le gusta el regalo.
const POR_REGALO := {"ama": 8, "gusta": 4, "neutro": 1, "disgusta": -4, "odia": -8}
## Ánimo que deja el regalo: [ánimo, cuánto].
const ANIMO_POR_REGALO := {"ama": ["gratitud", 1.0], "disgusta": ["molestia", 1.0], "odia": ["molestia", 2.0]}


class Relacion:
	var carino := 0
	var confianza := 0
	## Cuántos puntos de ánimo baja cada noche (lento 0,5, normal 1, rápido 2).
	var perdon := 1.0
	var animos := {}  # String -> float, de 0 a 3
	var romance := "amigos"
	var hablo_hoy := false
	var regalo_hoy := false
	## Ya tuvo una escena hoy: la siguiente espera a mañana, para no encadenarlas.
	var escena_hoy := false
	## Ya le respondió con amabilidad hoy (eso suma cariño una sola vez al día).
	var amable_hoy := false
	## Regalos de esta temporada: id del objeto -> veces que se lo ha dado.
	var regalos_temporada := {}
	## Lo que Diana ya sabe de sus gustos porque se lo regaló: id del objeto ->
	## categoría ("ama", "gusta", "neutro", "disgusta", "odia"). No se borra con
	## la temporada: es lo que muestra la libreta de campo.
	var descubiertos := {}
	## Las últimas líneas que dijo, para no repetirlas.
	var ultimas_lineas: Array[String] = []
	## Cuándo dijo cada línea por última vez: id -> Fecha.dia_total(). Con esto
	## rota las charlas (Dialogos.menos_recientes).
	var lineas_dichas := {}
	## Lo que Diana le ha dicho hoy en las charlas (y las réplicas generales que
	## oyó): para no repetir la misma frase el mismo día.
	var frases_hoy: Array[String] = []
	var escenas_vistas := {}


var banderas := {}
var _relaciones := {}


func agregar(id: StringName, carino: int, confianza: int, perdon := 1.0) -> void:
	var r := Relacion.new()
	r.carino = carino
	r.confianza = confianza
	r.perdon = perdon
	_relaciones[id] = r


func relacion(id: StringName) -> Relacion:
	return _relaciones.get(id)


func ids() -> Array:
	return _relaciones.keys()


## Corazones completos; de -3 a 10. Con -5 puntos ya hay un corazón roto.
func corazones(id: StringName) -> int:
	return floori(relacion(id).carino / 10.0)


## Hablarle suma cariño solo la primera vez del día. Devuelve true si era la primera.
func hablar(id: StringName) -> bool:
	var r := relacion(id)
	if r.hablo_hoy:
		return false
	r.hablo_hoy = true
	_sumar_carino(r, POR_HABLAR)
	cambio.emit(id)
	return true


## Diana le responde con amabilidad. Suma cariño solo la primera vez del día.
func responder_amable(id: StringName) -> bool:
	var r := relacion(id)
	if r.amable_hoy:
		return false
	r.amable_hoy = true
	_sumar_carino(r, POR_AMABILIDAD)
	cambio.emit(id)
	return true


## Qué tan bien le cae un objeto según sus gustos ("ama", "gusta", "neutro", "disgusta", "odia").
static func categoria_de(gustos: Dictionary, objeto: StringName) -> String:
	for categoria in ["ama", "gusta", "disgusta", "odia"]:
		if String(objeto) in gustos.get(categoria, []):
			return categoria
	return "neutro"


## Recibe un regalo. Devuelve el cariño que cambió, o null si ya recibió uno hoy.
## El mismo regalo repetido en la temporada vale la mitad cada vez; en su cumpleaños, el doble.
func regalar(id: StringName, objeto: StringName, categoria: String, es_cumpleanos := false) -> Variant:
	var r := relacion(id)
	if r.regalo_hoy:
		return null
	r.regalo_hoy = true
	var veces: int = r.regalos_temporada.get(objeto, 0)
	r.regalos_temporada[objeto] = veces + 1
	r.descubiertos[objeto] = categoria
	var cambio_carino := float(POR_REGALO[categoria]) / pow(2, veces)
	if es_cumpleanos:
		cambio_carino *= 2
	var puntos := int(cambio_carino)
	_sumar_carino(r, puntos)
	if ANIMO_POR_REGALO.has(categoria):
		var animo: Array = ANIMO_POR_REGALO[categoria]
		r.animos[animo[0]] = minf(3.0, r.animos.get(animo[0], 0.0) + animo[1])
	cambio.emit(id)
	return puntos


## Aplica los efectos de una escena. Devuelve lo que el juego tiene que hacer aparte
## ("da_objeto" o "quita_objeto" con su "cantidad", "abre_mision", "da_animal"), porque eso no lo
## maneja la relación. "carino_a" ({"rosalba": 3}) da cariño a otros vecinos: los
## ids que no existen se ignoran.
func aplicar_efectos(id: StringName, efectos: Dictionary) -> Dictionary:
	var r := relacion(id)
	var aparte := {}
	for clave in efectos:
		var valor: Variant = efectos[clave]
		match clave:
			"carino":
				_sumar_carino(r, int(valor))
			"confianza":
				r.confianza = clampi(r.confianza + int(valor), 0, 100)
			"animo":
				for animo in valor:
					r.animos[animo] = clampf(float(valor[animo]), 0.0, 3.0)
			"romance":
				r.romance = valor
			"bandera":
				banderas[valor] = true
			"carino_a":
				if valor is Dictionary:
					for otro in valor:
						var r_otro := relacion(StringName(otro))
						if r_otro:
							_sumar_carino(r_otro, int(valor[otro]))
							cambio.emit(StringName(otro))
			"reconcilia":
				if valor:
					r.carino = maxi(r.carino, 0)
					r.animos.erase("molestia")
			"abre_mision":
				# Todavía no hay misiones: queda la bandera para que las escenas sepan que se abrió.
				banderas["mision_%s_abierta" % valor] = true
				aparte[clave] = valor
			_:
				aparte[clave] = valor
	cambio.emit(id)
	return aparte


## Cada noche se olvida un poco el disgusto (según el perdón de cada uno) y se
## puede volver a hablar y regalar.
func nuevo_dia() -> void:
	for id in _relaciones:
		var r: Relacion = _relaciones[id]
		r.hablo_hoy = false
		r.regalo_hoy = false
		r.escena_hoy = false
		r.amable_hoy = false
		r.frases_hoy.clear()
		for animo in r.animos.keys():
			r.animos[animo] -= r.perdon
			if r.animos[animo] <= 0.0:
				r.animos.erase(animo)


func nueva_temporada() -> void:
	for id in _relaciones:
		_relaciones[id].regalos_temporada.clear()


## Los regalos que Diana ya probó con ese vecino, agrupados por categoría y en
## orden de id: {"ama": [&"hierbabuena"], "gusta": [], "neutro": [], ...}.
## Siempre trae las cinco categorías.
func descubiertos(id: StringName) -> Dictionary:
	var grupos := {}
	for categoria in POR_REGALO:
		grupos[categoria] = []
	var r := relacion(id)
	if r == null:
		return grupos
	var objetos := r.descubiertos.keys()
	objetos.sort()
	for objeto in objetos:
		var categoria: String = r.descubiertos[objeto]
		if grupos.has(categoria):
			grupos[categoria].append(objeto)
	return grupos


func _sumar_carino(r: Relacion, puntos: int) -> void:
	r.carino = clampi(r.carino + puntos, CARINO_MIN, CARINO_MAX)


## Para el guardado: banderas y, por personaje, todo lo que cambia al jugar.
func guardar() -> Dictionary:
	var gente := {}
	for id: StringName in _relaciones:
		var r: Relacion = _relaciones[id]
		gente[String(id)] = {
			"carino": r.carino, "confianza": r.confianza, "perdon": r.perdon,
			"animos": r.animos.duplicate(), "romance": r.romance,
			"hablo_hoy": r.hablo_hoy, "regalo_hoy": r.regalo_hoy,
			"escena_hoy": r.escena_hoy, "amable_hoy": r.amable_hoy,
			"regalos_temporada": _con_claves_texto(r.regalos_temporada),
			"descubiertos": _con_claves_texto(r.descubiertos),
			"ultimas_lineas": Array(r.ultimas_lineas),
			"lineas_dichas": r.lineas_dichas.duplicate(),
			"frases_hoy": Array(r.frases_hoy),
			"escenas_vistas": _con_claves_texto(r.escenas_vistas),
		}
	return {"banderas": banderas.duplicate(true), "gente": gente}


## Solo carga a los personajes que ya existen (los agrega Gente desde los datos):
## si alguien se quitó del juego, su parte del guardado se ignora.
func cargar(datos: Dictionary) -> void:
	banderas = datos.get("banderas", {}).duplicate(true)
	var gente: Dictionary = datos.get("gente", {})
	for id_texto in gente:
		var r := relacion(StringName(id_texto))
		if r == null:
			continue
		var d: Dictionary = gente[id_texto]
		r.carino = int(d["carino"])
		r.confianza = int(d["confianza"])
		r.perdon = float(d["perdon"])
		r.animos = d["animos"].duplicate()
		r.romance = String(d["romance"])
		r.hablo_hoy = bool(d["hablo_hoy"])
		r.regalo_hoy = bool(d["regalo_hoy"])
		r.escena_hoy = bool(d["escena_hoy"])
		r.amable_hoy = bool(d["amable_hoy"])
		r.regalos_temporada.clear()
		for objeto in d["regalos_temporada"]:
			r.regalos_temporada[StringName(objeto)] = int(d["regalos_temporada"][objeto])
		# Los regalos descubiertos llegaron después: las partidas viejas empiezan sin ninguno.
		r.descubiertos.clear()
		var descubiertos_guardados: Dictionary = d.get("descubiertos", {})
		for objeto in descubiertos_guardados:
			r.descubiertos[StringName(objeto)] = String(descubiertos_guardados[objeto])
		r.ultimas_lineas.assign(d["ultimas_lineas"])
		# La memoria de líneas dichas y las frases del día llegaron después (ronda 6):
		# una partida vieja empieza sin ninguna.
		r.lineas_dichas.clear()
		var dichas: Variant = d.get("lineas_dichas", {})
		if dichas is Dictionary:
			for linea in dichas:
				r.lineas_dichas[String(linea)] = int(dichas[linea])
		var frases: Variant = d.get("frases_hoy", [])
		r.frases_hoy.assign(frases if frases is Array else [])
		r.escenas_vistas = d["escenas_vistas"].duplicate()
		cambio.emit(StringName(id_texto))


static func _con_claves_texto(diccionario: Dictionary) -> Dictionary:
	var copia := {}
	for clave in diccionario:
		copia[String(clave)] = diccionario[clave]
	return copia
