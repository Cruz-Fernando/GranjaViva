class_name EnemigosSim
extends RefCounted
## Lo que se recuerda de los bichos aunque se cambie de mapa o se cierre el juego:
## dónde hay panales y avisperos (y hasta cuándo están calmados con humo), qué
## culebras ya se espantaron hoy y los eventos de esta noche en el gallinero.
## Los bichos en sí (las escenas Enemigo) no se guardan: aparecen al cargar el mapa.
##
## Un panal se llama por su clave "ruta del mapa|nodo del árbol". Los números vienen
## de EnemigosData (data/enemigos/enemigos.tres).

const PANAL := "panal"
const AVISPERO := "avispero"
## Minutos de un día, para contar el tiempo de calma en "minutos totales".
const MINUTOS_DIA := 1440

## clave -> {"tipo": "panal" | "avispero", "calmado_hasta": minuto total (0: no),
## "ultima_miel": día (Fecha.dia_total) en que se le sacó miel sin talar (-1: nunca)}
var panales := {}
## Ya se pusieron los panales con que empieza la partida.
var iniciado := false
## Los lugares iniciales que ya se pusieron alguna vez (aunque después se talaran):
## si los datos traen lugares nuevos, una partida vieja los recibe sin repetir los demás.
var iniciales_puestos := {}
## Culebras (clave de su zona) que Diana espantó hoy: no vuelven hasta mañana.
var espantados_hoy := {}
## Esta noche hay ratas o zorro en el gallinero (se sortea a minuto_noche).
var ratas_esta_noche := false
var zorro_esta_noche := false
var noche_sorteada := false
## Diana ya los ahuyentó esta noche.
var ratas_ahuyentadas := false
var zorro_ahuyentado := false


static func clave(ruta: String, nodo: String) -> String:
	return ruta + "|" + nodo


static func minuto_total(dia_total: int, minuto_del_dia: int) -> int:
	return dia_total * MINUTOS_DIA + minuto_del_dia


## Pone los panales y avisperos con que empieza la partida, también los de los
## aleros de las casas (cada lugar una sola vez: uno que se taló no vuelve). [param talado] dice si un árbol ya no está:
## recibe "ruta|nodo" y devuelve bool.
func iniciar(datos: EnemigosData, talado := Callable()) -> void:
	iniciado = true
	for tipo_y_lugares in [[PANAL, datos.panales_iniciales], [AVISPERO, datos.avisperos_iniciales], [AVISPERO, datos.avisperos_aleros]]:
		var lugares: Dictionary = tipo_y_lugares[1]
		for ruta in lugares:
			for nodo in lugares[ruta]:
				var c := clave(ruta, nodo)
				if iniciales_puestos.has(c):
					continue
				iniciales_puestos[c] = true
				if talado.is_valid() and talado.call(c):
					continue
				poner(c, tipo_y_lugares[0])


func poner(c: String, tipo: String) -> void:
	panales[c] = {"tipo": tipo, "calmado_hasta": 0, "ultima_miel": -1}


func quitar(c: String) -> void:
	panales.erase(c)


func tiene(c: String) -> bool:
	return panales.has(c)


func tipo(c: String) -> String:
	return panales.get(c, {}).get("tipo", "")


## Los panales y avisperos de un mapa: nodo -> tipo.
func en_mapa(ruta: String) -> Dictionary:
	var lista := {}
	for c: String in panales:
		var partes := c.split("|", true, 1)
		if partes[0] == ruta:
			lista[partes[1]] = panales[c]["tipo"]
	return lista


## El humo lo deja tranquilo hasta [param hasta] (minuto total).
func calmar(c: String, hasta: int) -> void:
	if panales.has(c):
		panales[c]["calmado_hasta"] = maxi(int(panales[c]["calmado_hasta"]), hasta)


func esta_calmado(c: String, ahora: int) -> bool:
	return panales.has(c) and int(panales[c]["calmado_hasta"]) > ahora


## Días que le faltan al panal para volver a dar miel sin talar (0: ya puede).
## Los avisperos no dan miel: -1.
func dias_para_miel(c: String, dia: int, datos: EnemigosData) -> int:
	if tipo(c) != PANAL:
		return -1
	var ultima := int(panales[c].get("ultima_miel", -1))
	if ultima < 0:
		return 0
	return maxi(0, ultima + datos.dias_entre_miel - dia)


## Saca miel del panal sin talar el árbol (con humo: quien llama revisa que esté
## calmado). Devuelve los frascos (0 si no es un panal o todavía no le toca).
func sacar_miel(c: String, dia: int, datos: EnemigosData) -> int:
	if dias_para_miel(c, dia, datos) != 0:
		return 0
	panales[c]["ultima_miel"] = dia
	return datos.miel_sin_talar


## El amanecer: a veces llega un enjambre nuevo a un árbol del monte. Devuelve la
## clave del panal nuevo ("" si no llegó ninguno). [param talado] como en iniciar().
func nuevo_dia(datos: EnemigosData, azar: RandomNumberGenerator, talado := Callable()) -> String:
	espantados_hoy.clear()
	ratas_esta_noche = false
	zorro_esta_noche = false
	noche_sorteada = false
	ratas_ahuyentadas = false
	zorro_ahuyentado = false
	if azar.randf() >= datos.probabilidad_enjambre_nuevo:
		return ""
	var libres: Array[String] = []
	for ruta in datos.arboles_monte:
		if en_mapa(ruta).size() >= datos.maximo_panales_por_mapa:
			continue
		for nodo in datos.arboles_monte[ruta]:
			var c := clave(ruta, nodo)
			if not panales.has(c) and not (talado.is_valid() and talado.call(c)):
				libres.append(c)
	if libres.is_empty():
		return ""
	var nuevo := libres[azar.randi_range(0, libres.size() - 1)]
	poner(nuevo, PANAL)
	return nuevo


## A la hora de la noche se sortea si llegan ratas (más fácil si quedó comida en el
## comedero) y el zorro (más fácil si el gallinero no está cerrado). Una vez por noche.
func sortear_noche(datos: EnemigosData, azar: RandomNumberGenerator, comida_en_comedero: bool, gallinero_cerrado: bool) -> void:
	if noche_sorteada:
		return
	noche_sorteada = true
	var p_ratas := datos.probabilidad_ratas_con_comida if comida_en_comedero else datos.probabilidad_ratas
	ratas_esta_noche = azar.randf() < p_ratas
	var p_zorro := datos.probabilidad_zorro if gallinero_cerrado else datos.probabilidad_zorro_sin_cerrar
	zorro_esta_noche = azar.randf() < p_zorro


## Hay ratas ahora en el gallinero (sorteadas y sin ahuyentar).
func hay_ratas() -> bool:
	return ratas_esta_noche and not ratas_ahuyentadas


func hay_zorro() -> bool:
	return zorro_esta_noche and not zorro_ahuyentado


## Lo que pasa en la noche si nadie los ahuyentó: las ratas se comen parte del
## comedero y el zorro asusta a las gallinas (baja su bienestar; no mueren). Si
## Diana cerró la puerta antes de dormir ([param cerrado]), el zorro ronda pero
## no les hace nada. Devuelve los avisos para el amanecer. Lo llama Partida antes
## de que coman las gallinas.
func pasar_noche(datos: EnemigosData, gallinero: InstalacionSim, cerrado := false) -> Array[String]:
	var avisos: Array[String] = []
	if hay_ratas() and gallinero:
		var comido := minf(gallinero.alimento, datos.comida_que_comen_ratas)
		if comido > 0.0:
			gallinero.alimento -= comido
			gallinero.cambio.emit()
		avisos.append("Anoche las ratas se metieron al comedero del gallinero.")
	if hay_zorro() and gallinero and not gallinero.esta_vacio() and cerrado:
		avisos.append("Anoche rondó un zorro, pero la puerta del gallinero aguantó.")
	elif hay_zorro() and gallinero and not gallinero.esta_vacio():
		for gallina in gallinero.animales:
			gallina.bienestar = maxf(0.0, gallina.bienestar - datos.bienestar_que_quita_zorro)
		gallinero.cambio.emit()
		avisos.append("Anoche rondó un zorro: las gallinas amanecieron asustadas.")
	return avisos


## Para el guardado (solo tipos de JSON). Lo de la noche no se guarda: se guarda
## por la mañana, cuando ya pasó.
func guardar() -> Dictionary:
	return {
		"iniciado": iniciado,
		"iniciales_puestos": iniciales_puestos.keys(),
		"panales": panales.duplicate(true),
		"espantados_hoy": espantados_hoy.keys(),
	}


func cargar(datos: Dictionary) -> void:
	iniciado = bool(datos.get("iniciado", false))
	iniciales_puestos.clear()
	for c in datos.get("iniciales_puestos", []):
		iniciales_puestos[String(c)] = true
	panales.clear()
	var guardados: Dictionary = datos.get("panales", {})
	for c in guardados:
		var p: Dictionary = guardados[c]
		panales[String(c)] = {"tipo": String(p.get("tipo", PANAL)), "calmado_hasta": int(p.get("calmado_hasta", 0)), "ultima_miel": int(p.get("ultima_miel", -1))}
	espantados_hoy.clear()
	for c in datos.get("espantados_hoy", []):
		espantados_hoy[String(c)] = true
	ratas_esta_noche = false
	zorro_esta_noche = false
	noche_sorteada = false
	ratas_ahuyentadas = false
	zorro_ahuyentado = false
