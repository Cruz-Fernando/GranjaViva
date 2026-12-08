extends Node
## Los vecinos de la vereda y el pueblo: quiénes son, qué sienten por Diana,
## dónde están a cada hora y qué dicen. Junta los datos del chat de personajes
## (data/personajes/ y data/dialogos/) con la simulación en sim/.

const DATOS := "res://data/personajes/personajes.json"
const HORARIOS := "res://data/personajes/horarios.json"
const DIALOGOS := "res://data/dialogos/"
const CARPETA_SPRITES := "res://assets/sprites/temporal/personajes/"
const NOMBRE_DIANA := "Diana"
## Cuántas veces responde Diana en una charla antes de que el vecino la cierre.
const MAX_RESPUESTAS := 3

## Vecinos que atienden una tienda: el lugar de horarios.json donde atienden y el
## letrero. Solo venden y compran cuando están ahí (no a la hora del almuerzo).
const TIENDAS := {
	&"aurelio": {"lugar": "tienda_aurelio", "nombre": "Tienda de Don Aurelio"},
}
const RESPUESTA_TIENDA := {"texto": "Quiero comprar y vender.", "accion": "tienda"}
## Bandera de la historia que queda puesta cuando llega la primera gallina a la
## finca. La usan varios diálogos y la radio como condición.
const BANDERA_PRIMERA_GALLINA := "primera_gallina"
## El nombre viejo de la misma bandera. Los diálogos ya solo usan primera_gallina
## (07/12/2026), pero se sigue poniendo por compatibilidad con partidas viejas.
const BANDERA_GALLINAS_LLEGARON := "gallinas_llegaron"
## Bandera de la historia que queda puesta con el primer parto en la finca (Lucero
## pare a Aurora, el primer hito del Acto 1).
const BANDERA_PRIMER_PARTO := "primer_parto"

var relaciones := RelacionesSim.new()
var dialogos := Dialogos.new()
## Lo que contesta Diana en las charlas (data/dialogos/diana.json).
var charla := CharlaSim.new()
var horarios := Horarios.new()
## La radio comunitaria: sus líneas y cuáles ya sonaron (para no repetirlas).
## Vive aquí porque es la voz de la vereda y se guarda con los vecinos.
var radio := RadioSim.new()
var datos := {}

var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	datos = JSON.parse_string(FileAccess.get_file_as_string(DATOS))
	for id in datos:
		var d: Dictionary = datos[id]
		relaciones.agregar(StringName(id), int(d["carino_inicial"]), int(d["confianza_inicial"]), float(d["perdon"]))
	horarios.cargar(HORARIOS)
	dialogos.cargar_carpeta(DIALOGOS)
	charla.cargar_archivo(DIALOGOS + Dialogos.ARCHIVO_DIANA)
	radio.cargar_archivo()
	TimeManager.dia_terminado.connect(func(_f: Fecha) -> void: relaciones.nuevo_dia())
	TimeManager.temporada_cambiada.connect(func(_t: Calendario.Temporada) -> void: relaciones.nueva_temporada())
	# Partida se conecta antes (va antes en el orden de carga): cuando esto corre,
	# el animal ya está en su instalación, si cupo.
	EventBus.animal_llega.connect(func(_especie: StringName, _datos: Dictionary) -> void: anotar_animales(Partida.animales))
	EventBus.cria_nacida.connect(func(_especie: StringName, _madre: String, _cria: String) -> void: relaciones.banderas[BANDERA_PRIMER_PARTO] = true)


func nombre(id: StringName) -> String:
	return NOMBRE_DIANA if id == &"diana" else datos.get(String(id), {}).get("nombre", String(id))


func sprite(id: StringName) -> Texture2D:
	var ruta := CARPETA_SPRITES + String(id) + ".png"
	return load(ruta) if ResourceLoader.exists(ruta) else null


## Lugar donde está ahora (id de horarios.json), o "" si no se ve.
func lugar_actual(id: StringName) -> String:
	return horarios.lugar_de(id, _dia(), _hora(), relaciones.banderas)


func es_cumpleanos(id: StringName) -> bool:
	var cumple: Variant = datos.get(String(id), {}).get("cumpleanos")
	if not cumple is Dictionary:
		return false
	var fecha := TimeManager.fecha
	return cumple["dia"] == fecha.dia and cumple["temporada"] == _temporada()


## Todo lo que los diálogos necesitan saber del momento.
func contexto(id: StringName) -> Dictionary:
	var r := relaciones.relacion(id)
	var lugar := lugar_actual(id)
	var ctx := contexto_general()
	ctx.merge({
		"corazones": relaciones.corazones(id),
		"confianza": r.confianza,
		"animos": r.animos,
		"romance": r.romance,
		"lugar": horarios.ubicacion(lugar).get("zona", lugar),
		"cumpleanos": es_cumpleanos(id),
	})
	return ctx


## Lo del momento que no depende de ningún vecino: temporada, clima de hoy y de
## mañana, hora, día de la semana, banderas de la historia, lo que lleva Diana en
## la mochila ("objetos") y cómo está ella: "energia" y "vida" de 0 a 1. Lo usa
## también la radio.
func contexto_general() -> Dictionary:
	return {
		"temporada": _temporada(),
		"clima": Clima.hoy,
		"clima_manana": Clima.manana,
		"hora": _hora(),
		"dia_semana": _dia(),
		"banderas": relaciones.banderas,
		"objetos": Partida.inventario.totales(),
		"energia": _fraccion(Partida.energia.actual, Partida.energia.maximo),
		"vida": _fraccion(Partida.vida.actual, Partida.vida.maximo),
	}


static func _fraccion(actual: int, maximo: int) -> float:
	return clampf(float(actual) / maximo, 0.0, 1.0) if maximo > 0 else 1.0


## Elige una línea y la recuerda para no repetirla pronto. Devuelve el texto listo.
func decir(id: StringName, tipo: String, regalo := "") -> String:
	return decir_linea(id, tipo, regalo)["texto"]


## Como decir(), pero devuelve la línea entera: "texto" ya listo y, si los trae,
## "tema", "respuestas" y "replica" (lo que necesita respuestas_de_diana).
func decir_linea(id: StringName, tipo: String, regalo := "") -> Dictionary:
	var r := relaciones.relacion(id)
	var linea: Dictionary
	if r:
		linea = dialogos.elegir_linea(id, tipo, contexto(id), r.ultimas_lineas, _azar, r.lineas_dichas, _hoy())
	else:
		linea = dialogos.elegir_linea(id, tipo, contexto_general(), [], _azar)
	var dicha: Dictionary
	if linea.is_empty():
		dicha = {"tipo": tipo, "texto": _linea_generica(tipo)}
	else:
		dicha = linea.duplicate(true)
		if r:
			_anotar_linea(r, String(linea["id"]))
	dicha["texto"] = preparar(String(dicha["texto"]), regalo)
	return dicha


func _anotar_linea(r: RelacionesSim.Relacion, linea_id: String) -> void:
	r.ultimas_lineas.append(linea_id)
	if r.ultimas_lineas.size() > Dialogos.NO_REPETIR:
		r.ultimas_lineas.pop_front()
	r.lineas_dichas[linea_id] = _hoy()


## Cambia {diana} y {regalo} por los nombres de verdad.
func preparar(texto: String, regalo := "") -> String:
	return texto.replace("{diana}", NOMBRE_DIANA).replace("{regalo}", regalo)


## Escena que se abre ahora con ese vecino (o vacío). Máximo una por vecino al día.
## Primero los encargos (entregar lo que pidió o reclamar uno vencido), después
## las de la historia (data/dialogos/) y al final pedir un encargo publicado (Metas).
func escena_disponible(id: StringName) -> Dictionary:
	var r := relaciones.relacion(id)
	if r.escena_hoy:
		return {}
	for escena in [Metas.escena_entrega(id), Metas.escena_reclamo(id), dialogos.escena_para(id, contexto(id), r.escenas_vistas)]:
		if not escena.is_empty():
			return escena
	return Metas.escena_pide(id)


## Da un regalo. Devuelve el tipo de línea que hay que decir ("regalo_ama", "cumpleanos"...)
## o "" si ya recibió uno hoy.
func regalar(id: StringName, item: ItemData) -> String:
	var gustos: Dictionary = datos.get(String(id), {}).get("regalos", {})
	var categoria := RelacionesSim.categoria_de(gustos, item.id)
	var cumple := es_cumpleanos(id)
	if relaciones.regalar(id, item.id, categoria, cumple) == null:
		return ""
	return "cumpleanos" if cumple else "regalo_" + categoria


## Efectos de una escena: los de la relación los guarda RelacionesSim; los objetos
## que da los pone en la mochila y los que quita ("quita_objeto" con su
## "cantidad") los saca de ella.
func aplicar_efectos(id: StringName, efectos: Dictionary) -> void:
	var aparte := relaciones.aplicar_efectos(id, efectos)
	if aparte.has("quita_objeto"):
		var quitado := StringName(aparte["quita_objeto"])
		var cuantos_quita := cantidad_de(aparte)
		if Partida.inventario.quitar(quitado, cuantos_quita) and Partida.item(quitado):
			EventBus.mensaje.emit("−%d %s" % [cuantos_quita, Partida.item(quitado).nombre])
	if aparte.has("da_objeto"):
		var objeto := StringName(aparte["da_objeto"])
		var cuantos := cantidad_de(aparte)
		if Partida.item(objeto):
			Partida.dar(objeto, cuantos)
			EventBus.mensaje.emit("+%d %s" % [cuantos, Partida.item(objeto).nombre])
		else:
			relaciones.banderas["tiene_" + String(objeto)] = true
	if aparte.has("abre_mision"):
		EventBus.mensaje.emit("Nuevo encargo de %s" % nombre(id))
	if aparte.has("da_animal"):
		var animal := datos_de_animal(aparte["da_animal"])
		EventBus.animal_llega.emit(StringName(animal.get("especie", "")), animal.get("datos", {}))
	# Los encargos: abre_encargo, rechaza_encargo, entrega_encargo, olvida_reclamo.
	Metas.aplicar_efectos(id, aparte)


## Cuántos da el efecto "da_objeto" o quita "quita_objeto": el "cantidad" que va
## al lado ({"da_objeto": "colino_platano", "cantidad": 2}), o 1 si no lo trae o no sirve.
static func cantidad_de(efectos: Dictionary) -> int:
	return Dialogos.cantidad_de(efectos)


## Separa el efecto "da_animal" de una escena ({"especie": "vaca", "raza": ...,
## "nombre": ..., "dias_prenez": 7}) en la especie y los datos que van con
## EventBus.animal_llega. El JSON trae los números como decimales: los enteros
## vuelven a ser int.
static func datos_de_animal(efecto: Dictionary) -> Dictionary:
	var del_animal := {}
	for clave in efecto:
		if clave == "especie":
			continue
		var valor: Variant = efecto[clave]
		if valor is float and is_equal_approx(valor, roundf(valor)):
			valor = roundi(valor)
		del_animal[String(clave)] = valor
	return {"especie": String(efecto.get("especie", "")), "datos": del_animal}


## Las respuestas de Diana a lo que acaba de decir el vecino ([param linea], la de
## decir_linea): dos con sentido según la línea (la primera amable) y despedirse.
## Si el vecino está atendiendo su tienda, una cuarta: comprar y vender.
func respuestas_de_diana(id := &"", linea: Dictionary = {}) -> Array:
	var r := relaciones.relacion(id)
	var ctx := contexto(id) if r else contexto_general()
	var evitar: Array = Array(r.frases_hoy) if r else []
	var trato := charla.trato(id)
	var opciones := charla.opciones(linea, ctx, evitar, _azar, trato)
	opciones.append(charla.despedida(ctx, evitar, _azar, trato))
	if atiende_tienda(id):
		opciones.append(RESPUESTA_TIENDA)
	return opciones


## Diana eligió [param opcion] (una de respuestas_de_diana): la recuerda para no
## repetirla hoy, suma el cariño de la amable (una vez al día) y devuelve lo que
## contesta el vecino, ya listo. Para "adios" no hay réplica: devuelve "".
func responder(id: StringName, opcion: Dictionary) -> String:
	var r := relaciones.relacion(id)
	if r == null:
		return ""
	r.frases_hoy.append(String(opcion.get("texto", "")))
	if opcion.get("accion") != "responder":
		return ""
	if opcion.get("tono") == CharlaSim.AMABLE:
		relaciones.responder_amable(id)
	return replica(id, opcion)


## Lo que contesta el vecino a la respuesta de Diana, en este orden: la réplica
## que trae la respuesta; una línea "replica" del vecino para ese tono y tema; la
## réplica general de ese tema; su "reaccion_amable" (si fue amable); la réplica
## general del tono.
func replica(id: StringName, opcion: Dictionary) -> String:
	var r := relaciones.relacion(id)
	var evitar: Array = Array(r.frases_hoy)
	var propia: Variant = opcion.get("replica")
	if propia is Array and not propia.is_empty():
		var nuevas: Array = propia.filter(func(t: Variant) -> bool: return not String(t) in evitar)
		var de_donde: Array = nuevas if not nuevas.is_empty() else propia
		propia = de_donde[_azar.randi() % de_donde.size()]
	if propia is String and propia != "":
		r.frases_hoy.append(propia)
		return preparar(propia)
	var tono := String(opcion.get("tono", CharlaSim.AMABLE))
	var tema := String(opcion.get("tema", CharlaSim.GENERAL))
	var ctx := contexto(id)
	ctx["tono"] = tono
	ctx["tema"] = tema
	var linea := dialogos.elegir_linea(id, "replica", ctx, r.ultimas_lineas, _azar, r.lineas_dichas, _hoy())
	if not linea.is_empty():
		_anotar_linea(r, String(linea["id"]))
		return preparar(String(linea["texto"]))
	var general := charla.replica_general(tema, tono, ctx, evitar, _azar, true)
	if general == "" and tono == CharlaSim.AMABLE and not dialogos.lineas_que_cumplen(id, "reaccion_amable", ctx).is_empty():
		return decir(id, "reaccion_amable")
	if general == "":
		general = charla.replica_general(CharlaSim.GENERAL, tono, ctx, evitar, _azar)
	if general == "":
		return decir(id, "reaccion_amable")
	r.frases_hoy.append(general)
	return preparar(general)


## Está en su tienda, a la hora en que atiende.
func atiende_tienda(id: StringName) -> bool:
	return TIENDAS.has(id) and lugar_actual(id) == TIENDAS[id]["lugar"]


## Cuánto se multiplica el precio normal en la tienda de este vecino (ver TiendaSim).
func factor_tienda(id: StringName) -> float:
	var r := relaciones.relacion(id)
	return TiendaSim.factor(relaciones.corazones(id), r.animos.get("molestia", 0.0))


## Lo que el tendero le recibe a Diana: cosechas y lo que recoge, menos lo que odia
## (a Don Aurelio no le entra una trucha a la tienda) y lo que pide una bandera de
## la historia que todavía no está (la miel, sin receta_ahumador: ItemData.disponible).
func le_compra(id: StringName, item: ItemData) -> bool:
	if item.tipo != ItemData.Tipo.PRODUCTO or item.precio_venta <= 0:
		return false
	if not item.disponible(relaciones.banderas):
		return false
	var gustos: Dictionary = datos.get(String(id), {}).get("regalos", {})
	return RelacionesSim.categoria_de(gustos, item.id) != "odia"


## Solo si no hay ni línea del vecino ni línea común (las comunes de diana.json
## cubren todos los tipos de una charla).
func _linea_generica(_tipo: String) -> String:
	return "…"


func _hora() -> float:
	return TimeManager.minuto_del_dia / 60.0


## El día de hoy contado desde el principio del juego (para la memoria de líneas).
func _hoy() -> int:
	return TimeManager.fecha.dia_total()


func _dia() -> String:
	return Horarios.dia_clave(TimeManager.fecha.dia_de_la_semana())


func _temporada() -> String:
	return Calendario.id_temporada(TimeManager.fecha.temporada)


## Pone las banderas que dependen de los animales de la finca: primera_gallina (y
## gallinas_llegaron, su nombre viejo) si el gallinero tiene alguna. Se llama cuando llega un animal y al cargar la
## partida (así una partida vieja con gallinas también la tiene).
func anotar_animales(animales: AnimalesSim) -> void:
	if not animales.gallinero.esta_vacio():
		relaciones.banderas[BANDERA_PRIMERA_GALLINA] = true
		relaciones.banderas[BANDERA_GALLINAS_LLEGARON] = true


## Para el guardado.
func guardar() -> Dictionary:
	return {"relaciones": relaciones.guardar(), "radio": radio.guardar()}


## La radio llegó después: en una partida vieja ninguna línea ha sonado todavía.
func cargar(datos: Dictionary) -> void:
	relaciones.cargar(datos.get("relaciones", {}))
	radio.cargar(datos.get("radio", {}))
