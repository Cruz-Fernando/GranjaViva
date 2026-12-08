extends Node
## Las metas de Diana, lo que le da algo que hacer cada día: los encargos de los
## vecinos (EncargosSim), los proyectos del Tablero de la Junta (JuntaSim) y los
## objetivos de la historia que guían a quien empieza (ObjetivosSim). Junta la lógica de sim/ con la mochila, el dinero y los
## vecinos. Se guarda con la partida (SaveManager, clave "metas"); los objetivos
## no se guardan: salen de las banderas.
##
## Va después de Clima y antes de SaveManager en el orden de carga: los dos
## escuchan dia_empezado y el guardado de la mañana tiene que llevar los
## encargos vencidos y el pedido nuevo del día.

## Cambió algo que muestra el panel de objetivos (un encargo, la mochila...).
signal cambio

const AJUSTES_ENCARGOS := "res://data/encargos/encargos.tres"
const CARPETA_ENCARGOS := "res://data/encargos/pedidos/"
## Bandera que queda con el primer encargo cumplido (la leen la historia y la radio).
const BANDERA_PRIMER_ENCARGO := "primer_encargo_cumplido"
## Los ids de las escenas que se arman aquí (no están en data/dialogos/).
const ESCENA_PIDE := "encargo_pide"
const ESCENA_ENTREGA := "encargo_entrega"
const ESCENA_RECLAMO := "encargo_reclamo"
const ESCENA_FERIA := "feria_premio"
## Quién recibe lo de la feria.
const JURADO_FERIA := &"efrain"
## Lo que dice el vecino si su archivo no trae favor_gracias o favor_vencido.
const GRACIAS_DE_RESPALDO := "¡Cumplió! Muchas gracias, {diana}. Así da gusto."
const RECLAMO_DE_RESPALDO := "Me quedó mal con el encargo, {diana}. Si dice que sí, cumpla."

## Bandera de la escena de Efraín que abre el Tablero de la Junta.
const BANDERA_TABLERO_JUNTA := "tablero_junta_abierto"
## Bandera que queda con el primer aporte a la Junta.
const BANDERA_PRIMER_APORTE := "junta_primer_aporte"
## Duraznos que se aportan cada vez en el tablero de la Junta.
const APORTE_DINERO := 50

## Lo que suena al cumplir un objetivo de la historia (se anota en la libreta).
const SONIDO_OBJETIVO := &"lapiz"

var encargos := EncargosSim.new(load(AJUSTES_ENCARGOS))
var objetivos := ObjetivosSim.new()
var junta := JuntaSim.new()

## Los objetivos que se ven ahora en el panel (ids) y sus textos: si uno de
## estos se cumple, se avisa.
var _a_la_vista: Array[String] = []
var _textos_a_la_vista: Array[String] = []
var _revision_pedida := false

var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	_azar.randomize()
	encargos.cargar_carpeta(CARPETA_ENCARGOS)
	encargos.cambio.connect(cambio.emit)
	junta.cargar_carpeta()
	junta.cambio.connect(cambio.emit)
	TimeManager.dia_empezado.connect(_al_empezar_dia)
	objetivos.cargar_archivo()
	# Lo que puede cumplir un objetivo: banderas, la mochila (y lo que Diana
	# conoce), animales que llegan, misiones, partos y el paso del tiempo.
	Gente.relaciones.cambio.connect(func(_vecino: StringName) -> void: pedir_revision())
	Partida.inventario.cambio.connect(func(_id: StringName, _n: int) -> void: pedir_revision())
	EventBus.animal_llega.connect(func(_e: StringName, _d: Dictionary) -> void: pedir_revision())
	EventBus.mision_cumplida.connect(func(_id: StringName) -> void: pedir_revision())
	EventBus.cria_nacida.connect(func(_e: StringName, _m: String, _c: String) -> void: pedir_revision())
	TimeManager.hora_cambiada.connect(func(_m: int) -> void: pedir_revision())
	revisar_objetivos.call_deferred(false)


## El día de hoy como número (Fecha.dia_total()).
func hoy() -> int:
	return TimeManager.fecha.dia_total()


# ---------------------------------------------------------------- encargos

## Diana acepta un encargo (en la charla o en el tablero de la tienda).
## Devuelve false y avisa si ya tiene el máximo.
func aceptar_encargo(id: StringName) -> bool:
	var e := encargos.encargo(id)
	if e == null:
		return false
	if encargos.esta_activo(id):
		return false
	if not encargos.cabe_otro():
		EventBus.mensaje.emit("Ya tiene %d encargos: entregue uno antes de aceptar otro." % encargos.datos.maximo_activos)
		return false
	encargos.aceptar(id, hoy())
	EventBus.mensaje.emit("Encargo aceptado: %s para %s (%s)." % [e.que, Gente.nombre(e.vecino), texto_plazo(e.plazo)])
	return true


## Entrega el encargo: quita lo pedido de la mochila, paga, sube el cariño y la
## confianza (con gratitud), da el regalo y deja las banderas
## encargo_<id>_cumplido y primer_encargo_cumplido. False si falta algo.
func entregar_encargo(id: StringName) -> bool:
	var e := encargos.encargo(id)
	if e == null or not encargos.esta_activo(id):
		return false
	if not Partida.inventario.quitar(e.objeto, e.cantidad):
		return false
	encargos.entregar(id, hoy())
	if e.pago > 0:
		Partida.ganar_dinero(e.pago)
	Gente.relaciones.aplicar_efectos(e.vecino, {"carino": e.carino, "confianza": e.confianza, "animo": {"gratitud": 1}})
	Gente.relaciones.banderas["encargo_%s_cumplido" % e.id] = true
	Gente.relaciones.banderas[BANDERA_PRIMER_ENCARGO] = true
	var aviso := "¡Encargo cumplido! %s recibió %s" % [Gente.nombre(e.vecino), e.que]
	EventBus.mensaje_importante.emit(aviso + (": +%s" % Partida.formatear_dinero(e.pago) if e.pago > 0 else "."))
	if e.regalo != &"" and e.regalo_cantidad > 0 and Partida.item(e.regalo):
		Partida.dar(e.regalo, e.regalo_cantidad)
		EventBus.mensaje.emit("%s le regaló %d %s." % [Gente.nombre(e.vecino), e.regalo_cantidad, Partida.item(e.regalo).nombre])
	Sonido.tocar(&"monedas")
	return true


## Una línea por encargo aceptado, con lo que ya lleva Diana y los días que
## quedan: "Rosalba: Huevo 4/12 · quedan 2 días". La usan el panel y el tablero.
func lineas_encargos() -> Array[String]:
	var lineas: Array[String] = []
	var totales := Partida.inventario.totales()
	for a in encargos.activos:
		var e := encargos.encargo(StringName(a["id"]))
		if e == null:
			continue
		var objeto := Partida.item(e.objeto)
		lineas.append(linea_encargo(Gente.nombre(e.vecino), objeto.nombre if objeto else String(e.objeto),
			e.cantidad - encargos.faltan(e.id, totales), e.cantidad, encargos.dias_que_quedan(e.id, hoy())))
	return lineas


static func linea_encargo(vecino: String, objeto: String, tiene: int, cantidad: int, quedan: int) -> String:
	return "%s: %s %d/%d · %s" % [vecino, objeto, mini(tiene, cantidad), cantidad, texto_quedan(quedan)]


## "3 días", "1 día".
static func texto_plazo(dias: int) -> String:
	return "%d %s" % [dias, "día" if dias == 1 else "días"]


## "Quedan 2 días", "Último día", "Vence mañana".
static func texto_quedan(dias: int) -> String:
	if dias <= 0:
		return "último día"
	if dias == 1:
		return "queda 1 día"
	return "quedan %d días" % dias


## La escena que se abre al hablarle a un vecino por un encargo, o vacía. En este
## orden: entregar lo que pidió (si Diana ya lo lleva), reclamar uno vencido, o
## pedir el que tiene publicado (si a Diana le cabe otro). Gente.escena_disponible
## pone las de la historia (data/dialogos/) entre el reclamo y el pedido.
func escena_entrega(vecino: StringName) -> Dictionary:
	var e := encargos.listo_para_entregar(vecino, Partida.inventario.totales())
	if e == null:
		return escena_feria(vecino)
	return {"id": ESCENA_ENTREGA, "pasos": [
		{"habla": "diana", "texto": "Aquí le traigo %s, como quedamos." % e.que},
		{"habla": String(vecino), "texto": _linea(vecino, "favor_gracias", GRACIAS_DE_RESPALDO), "efectos": {"entrega_encargo": String(e.id)}},
	]}


# ---------------------------------------------------------------- feria

## El último día de cada temporada es la feria de Los Chorros.
func es_dia_de_feria() -> bool:
	return TimeManager.fecha.dia == Calendario.DIAS_POR_TEMPORADA


## Bandera que queda al ganar la feria de esta temporada (una por feria).
func bandera_feria() -> String:
	return "feria_%d_%d_ganada" % [TimeManager.fecha.año, TimeManager.fecha.temporada]


## Lo que Diana puede llevar a la feria: el producto que más vale del que tenga
## al menos feria_cantidad. Vacío si no tiene nada o ya ganó.
func producto_para_feria() -> StringName:
	if not es_dia_de_feria() or Gente.relaciones.banderas.has(bandera_feria()):
		return &""
	var mejor := &""
	for id in encargos.datos.feria_productos:
		if Partida.inventario.cantidad(id) >= encargos.datos.feria_cantidad and Partida.item(id):
			if mejor == &"" or Partida.precio_de(id) > Partida.precio_de(mejor):
				mejor = id
	return mejor


## Lo que paga la Junta por lo de la feria.
func premio_feria(producto: StringName) -> int:
	return roundi(Partida.precio_de(producto) * encargos.datos.feria_cantidad * encargos.datos.feria_premio)


func escena_feria(vecino: StringName) -> Dictionary:
	if vecino != JURADO_FERIA:
		return {}
	var producto := producto_para_feria()
	if producto == &"":
		return {}
	var nombre := Partida.item(producto).nombre.to_lower()
	return {"id": ESCENA_FERIA, "pasos": [
		{"habla": String(vecino), "texto": Gente.preparar("¡Hoy es la feria, {diana}! ¿Qué trajo de La Esperanza para el concurso?")},
		{"habla": "diana", "texto": "Traje %d de %s, lo mejor de la finca." % [encargos.datos.feria_cantidad, nombre]},
		{"habla": String(vecino), "texto": "Eso sí es trabajo bien hecho. Primer puesto: la Junta se los compra por %s." % Partida.formatear_dinero(premio_feria(producto)), "efectos": {"premio_feria": String(producto)}},
	]}


## Diana gana la feria con [param producto]: se lo lleva Efraín, paga el premio y
## sube el cariño. Devuelve false si ya no lo tiene o ya ganó.
func ganar_feria(producto: StringName) -> bool:
	var cuantos := encargos.datos.feria_cantidad
	if Gente.relaciones.banderas.has(bandera_feria()) or Partida.inventario.cantidad(producto) < cuantos:
		return false
	var premio := premio_feria(producto)
	Partida.inventario.quitar(producto, cuantos)
	Partida.ganar_dinero(premio)
	Gente.relaciones.banderas[bandera_feria()] = true
	Gente.relaciones.banderas["feria_ganada"] = true
	Gente.relaciones.aplicar_efectos(JURADO_FERIA, {"carino": encargos.datos.feria_carino})
	EventBus.mensaje_importante.emit("¡Primer puesto en la feria con %s! +%s" % [Partida.item(producto).nombre.to_lower(), Partida.formatear_dinero(premio)])
	Sonido.tocar(&"monedas")
	cambio.emit()
	return true


## Para el panel y la radio: lo que hay que hacer hoy en la feria, o "".
func texto_feria() -> String:
	if not es_dia_de_feria() or Gente.relaciones.banderas.has(bandera_feria()):
		return ""
	return "Hoy es la feria: lleve %d de un producto de su finca a Don Efraín." % encargos.datos.feria_cantidad


func escena_reclamo(vecino: StringName) -> Dictionary:
	if encargos.reclamo_de(vecino) == null:
		return {}
	return {"id": ESCENA_RECLAMO, "pasos": [
		{"habla": String(vecino), "texto": _linea(vecino, "favor_vencido", RECLAMO_DE_RESPALDO), "efectos": {"olvida_reclamo": true}},
	]}


func escena_pide(vecino: StringName) -> Dictionary:
	var e := encargos.ofrecido_de(vecino)
	if e == null or not encargos.cabe_otro():
		return {}
	return {"id": ESCENA_PIDE, "pasos": [
		{"habla": String(vecino), "texto": e.preparar(e.texto_pide)},
		{"opciones": [
			{"texto": "Cuente conmigo.", "efectos": {"abre_encargo": String(e.id)}},
			{"texto": "Hoy no puedo, qué pena con usted.", "efectos": {"rechaza_encargo": String(e.id)}},
		]},
	]}


## Lo de una escena que es de los encargos (Gente.aplicar_efectos se lo pasa):
## "abre_encargo" (acepta), "rechaza_encargo", "entrega_encargo" y "olvida_reclamo".
func aplicar_efectos(vecino: StringName, efectos: Dictionary) -> void:
	if efectos.has("abre_encargo"):
		aceptar_encargo(StringName(efectos["abre_encargo"]))
	if efectos.has("rechaza_encargo"):
		encargos.rechazar(StringName(efectos["rechaza_encargo"]), hoy())
	if efectos.has("entrega_encargo") and entregar_encargo(StringName(efectos["entrega_encargo"])):
		# Entregar no gasta la escena del día: si el vecino tiene una de la
		# historia pendiente, sale en la siguiente charla.
		var r := Gente.relaciones.relacion(vecino)
		if r:
			r.escena_hoy = false
	if efectos.has("olvida_reclamo"):
		encargos.olvidar_reclamo(vecino)
	if efectos.has("premio_feria") and ganar_feria(StringName(efectos["premio_feria"])):
		var r := Gente.relaciones.relacion(vecino)
		if r:
			r.escena_hoy = false


## Lo que anuncia la radio de los pedidos publicados, una línea por cada uno.
func avisos_radio() -> Array[String]:
	var avisos: Array[String] = []
	if texto_feria() != "":
		avisos.append("Y no se olviden: hoy es la feria de fin de temporada. Don Efraín premia lo mejor de cada finca.")
	for o in encargos.ofrecidos:
		var e := encargos.encargo(StringName(o["id"]))
		if e:
			avisos.append(texto_aviso_radio(e, Gente.nombre(e.vecino)))
	return avisos


static func texto_aviso_radio(e: EncargoData, nombre: String) -> String:
	var paga := "paga %s Duraznos" % e.pago if e.pago > 0 else "le paga con cariño"
	return "Razón para la vereda: %s busca %s en %s, y %s. Mire el tablero de la tienda de Aurelio." % [nombre, e.que, texto_plazo(e.plazo), paga]


## La línea del vecino de ese tipo (favor_gracias, favor_vencido) o la de respaldo.
func _linea(vecino: StringName, tipo: String, respaldo: String) -> String:
	if Gente.dialogos.lineas_que_cumplen(vecino, tipo, Gente.contexto(vecino)).is_empty():
		return Gente.preparar(respaldo)
	return Gente.decir(vecino, tipo)


func _al_empezar_dia(_fecha: Fecha) -> void:
	nuevo_dia()


## La mañana: vencen los encargos pasados de plazo (baja el cariño y la confianza
## del vecino, que queda con molestia) y a veces llega un pedido nuevo.
func nuevo_dia() -> void:
	var dia := hoy()
	for e in encargos.nuevo_dia(dia):
		var r := Gente.relaciones.relacion(e.vecino)
		var molestia := maxf(1.0, float(r.animos.get("molestia", 0.0))) if r else 1.0
		Gente.relaciones.aplicar_efectos(e.vecino, {"carino": e.carino_vencido, "confianza": e.confianza_vencido, "animo": {"molestia": molestia}})
		EventBus.mensaje_importante.emit("Venció el encargo de %s (%s): se quedó esperando." % [Gente.nombre(e.vecino), e.que])
	if texto_feria() != "":
		EventBus.mensaje_importante.emit(texto_feria())
	var nuevo := encargos.pedir_del_dia(Gente.relaciones.banderas, dia, _azar)
	if nuevo:
		EventBus.mensaje.emit("%s pide %s: háblele o mire el tablero de la tienda." % [Gente.nombre(nuevo.vecino), nuevo.que])


# ---------------------------------------------------------------- junta

## Ya se puede aportar: Don Efraín le mostró el tablero.
func tablero_junta_abierto() -> bool:
	return Gente.relaciones.banderas.has(BANDERA_TABLERO_JUNTA)


## Diana aporta de [param objeto] todo lo que lleva, hasta lo que falta.
## Devuelve cuántos aportó.
func aportar_objeto(proyecto: StringName, objeto: StringName) -> int:
	var lleva := Partida.inventario.cantidad(objeto)
	var dio := junta.aportar(proyecto, objeto, lleva)
	if dio <= 0:
		return 0
	Partida.inventario.quitar(objeto, dio)
	var ficha := Partida.item(objeto)
	EventBus.mensaje.emit("Aportó %d %s a %s." % [dio, ficha.nombre if ficha else String(objeto), _nombre_proyecto(proyecto)])
	Sonido.tocar(&"lapiz")
	_despues_de_aportar(proyecto)
	return dio


## Diana aporta [constant APORTE_DINERO] Duraznos (o lo que falte). Devuelve
## cuánto aportó; 0 si no le alcanza.
func aportar_dinero(proyecto: StringName, cantidad := APORTE_DINERO) -> int:
	var va := mini(cantidad, junta.falta_dinero(proyecto))
	if va <= 0:
		return 0
	if not Partida.gastar_dinero(va):
		EventBus.mensaje.emit("No le alcanza: tiene %s." % Partida.formatear_dinero(Partida.dinero))
		return 0
	junta.aportar_dinero(proyecto, va)
	EventBus.mensaje.emit("Aportó %s a %s." % [Partida.formatear_dinero(va), _nombre_proyecto(proyecto)])
	Sonido.tocar(&"monedas")
	_despues_de_aportar(proyecto)
	return va


## El proyecto con todo lo que pide: la Junta lo termina. Queda su bandera, sube
## el cariño con los vecinos conocidos y con Efraín, da el regalo y el bono del
## cajón, y lo avisa.
func terminar_proyecto(id: StringName) -> bool:
	if not junta.terminar(id):
		return false
	var p := junta.proyecto(id)
	Gente.relaciones.banderas[p.bandera_hecho()] = true
	for vecino in LibretaSim.vecinos_conocidos(Gente.relaciones, Gente.relaciones.ids()):
		Gente.relaciones.aplicar_efectos(StringName(vecino), {"carino": p.carino_todos})
	Gente.relaciones.aplicar_efectos(&"efrain", {"carino": p.carino_efrain})
	Partida.bono_cajon = junta.bono_cajon()
	EventBus.mensaje_importante.emit(("¡La Junta terminó %s! %s" % [_con_minuscula(p.nombre), p.aviso]).strip_edges())
	if p.regalo != &"" and p.regalo_cantidad > 0 and Partida.item(p.regalo):
		Partida.dar(p.regalo, p.regalo_cantidad)
		EventBus.mensaje.emit("Don Efraín le dio %d %s de parte de la Junta, por ayudar." % [p.regalo_cantidad, Partida.item(p.regalo).nombre.to_lower()])
	Sonido.tocar(&"curar_corazon")
	return true


func _despues_de_aportar(proyecto: StringName) -> void:
	Gente.relaciones.banderas[BANDERA_PRIMER_APORTE] = true
	pedir_revision()
	if junta.completo(proyecto):
		terminar_proyecto(proyecto)


func _nombre_proyecto(id: StringName) -> String:
	var p := junta.proyecto(id)
	return String(id) if p == null else _con_minuscula(p.nombre)


## "El puente colgante" → "el puente colgante", para usarlo en medio de una frase.
static func _con_minuscula(nombre: String) -> String:
	for articulo in ["El ", "La ", "Los ", "Las "]:
		if nombre.begins_with(articulo):
			return articulo.to_lower() + nombre.substr(articulo.length())
	return nombre.left(1).to_lower() + nombre.substr(1)


## Para el panel: "El puente colgante: 45 %" de los proyectos con algo aportado.
func lineas_junta() -> Array[String]:
	var lineas: Array[String] = []
	if not tablero_junta_abierto():
		return lineas
	for p in junta.disponibles(Gente.relaciones.banderas):
		var avance := junta.progreso(p.id)
		if avance > 0.0:
			lineas.append("%s: %d %%" % [p.nombre, floori(avance * 100)])
	return lineas


# ---------------------------------------------------------------- objetivos

## Lo que miran los objetivos: banderas de la historia y lo que Diana conoce.
func estado_objetivos() -> Dictionary:
	return {"banderas": Gente.relaciones.banderas, "conocidos": Partida.conocidos}


## Los textos de los objetivos de la historia que se ven ahora (máximo 3).
func textos_objetivos() -> Array[String]:
	var estado := estado_objetivos()
	var textos: Array[String] = []
	for o in objetivos.pendientes(estado):
		textos.append(ObjetivosSim.texto(o, estado))
	return textos


## Los nombres de los vecinos que están pidiendo algo (publicado, sin aceptar).
func quienes_piden() -> Array[String]:
	var nombres: Array[String] = []
	for o in encargos.ofrecidos:
		var e := encargos.encargo(StringName(o["id"]))
		if e:
			nombres.append(Gente.nombre(e.vecino))
	return nombres


## El encargo aceptado número [param indice] ya se puede entregar (Diana lleva todo).
func encargo_completo(indice: int) -> bool:
	if indice < 0 or indice >= encargos.activos.size():
		return false
	return encargos.faltan(StringName(encargos.activos[indice]["id"]), Partida.inventario.totales()) == 0


## Pide revisar los objetivos al final del cuadro (se juntan varias peticiones en una).
func pedir_revision() -> void:
	if _revision_pedida:
		return
	_revision_pedida = true
	_revisar_pedida.call_deferred()


func _revisar_pedida() -> void:
	_revision_pedida = false
	revisar_objetivos()


## Mira si se cumplió alguno de los objetivos que estaban a la vista: lo avisa
## (aviso importante y sonido) si [param avisar]. Al cargar una partida no se
## avisa nada. Emite cambio si cambió lo que se ve.
func revisar_objetivos(avisar := true) -> void:
	var estado := estado_objetivos()
	var cumplidos: Array[String] = []
	for id in _a_la_vista:
		var o := objetivos.por_id(id)
		if not o.is_empty() and objetivos.hecho(o, estado):
			cumplidos.append(String(o.get("aviso", _textos_a_la_vista[_a_la_vista.find(id)])))
	var ids: Array[String] = []
	var textos: Array[String] = []
	for o in objetivos.pendientes(estado):
		ids.append(String(o["id"]))
		textos.append(ObjetivosSim.texto(o, estado))
	var cambio_algo := textos != _textos_a_la_vista
	_a_la_vista = ids
	_textos_a_la_vista = textos
	if avisar:
		for texto in cumplidos:
			EventBus.mensaje_importante.emit("¡Objetivo cumplido! " + texto + ".")
			Sonido.tocar(SONIDO_OBJETIVO)
	if cambio_algo:
		cambio.emit()


# ---------------------------------------------------------------- guardado

## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	return {"encargos": encargos.guardar(), "junta": junta.guardar()}


## Una partida vieja no trae "metas": empieza sin encargos ni aportes.
func cargar(datos: Dictionary) -> void:
	encargos.cargar(datos.get("encargos", {}))
	junta.cargar(datos.get("junta", {}))
	Partida.bono_cajon = junta.bono_cajon()
	# Los objetivos que ya estaban cumplidos en la partida cargada no se avisan.
	revisar_objetivos(false)
