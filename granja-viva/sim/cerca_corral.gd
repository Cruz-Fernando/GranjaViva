class_name CercaCorral
extends RefCounted
## La misión de la historia "Arreglar el corral" (docs/historia.md, Acto 1): el
## corral viejo de la finca tiene tramos de cerca caídos y Diana los repara uno
## por uno. Con todos arreglados la abuela le regala a Lucero.
##
## El avance vive en las banderas de la historia (Gente.relaciones.banderas),
## que ya se guardan: una por tramo y "corral_arreglado" al final.

## Id de la misión para EventBus.mision_cumplida y para "abre_mision" en los diálogos.
const MISION := &"cerca_corral"
const TRAMOS := 4
## Lo que gasta cada tramo: las varas (cercas de madera, se fabrican con leña)
## y la cabuya de fique para amarrarlas (sale de la maleza).
const MATERIALES := {&"cerca": 2, &"fibra": 1}
const BANDERA_ARREGLADO := "corral_arreglado"
## La pone la escena de la abuela cuando regala a Lucero.
const BANDERA_LUCERO := "lucero_regalada"


static func bandera_tramo(numero: int) -> String:
	return "cerca_corral_tramo_%d" % numero


static func tramo_reparado(banderas: Dictionary, numero: int) -> bool:
	return banderas.has(bandera_tramo(numero))


static func reparados(banderas: Dictionary) -> int:
	var cuantos := 0
	for n in range(1, TRAMOS + 1):
		if tramo_reparado(banderas, n):
			cuantos += 1
	return cuantos


static func esta_arreglado(banderas: Dictionary) -> bool:
	return banderas.has(BANDERA_ARREGLADO)


## Marca el tramo como arreglado. Devuelve true solo cuando con este quedó
## arreglada toda la cerca (entonces también pone "corral_arreglado").
static func reparar(banderas: Dictionary, numero: int) -> bool:
	if numero < 1 or numero > TRAMOS or tramo_reparado(banderas, numero):
		return false
	banderas[bandera_tramo(numero)] = true
	if reparados(banderas) == TRAMOS and not esta_arreglado(banderas):
		banderas[BANDERA_ARREGLADO] = true
		return true
	return false


static func tiene_materiales(inventario: Inventario) -> bool:
	for id in MATERIALES:
		if inventario.cantidad(id) < MATERIALES[id]:
			return false
	return true


## Gasta los materiales de un tramo. No gasta nada si falta alguno.
static func gastar_materiales(inventario: Inventario) -> bool:
	if not tiene_materiales(inventario):
		return false
	for id in MATERIALES:
		inventario.quitar(id, MATERIALES[id])
	return true


## Lo que dice el aviso a la entrada del corral según el avance.
static func texto_aviso(banderas: Dictionary) -> String:
	if banderas.has(BANDERA_LUCERO):
		return "Corral de Lucero"
	if esta_arreglado(banderas):
		return "Corral con la cerca firme. Hay que contarle a la abuela Inés"
	var hechos := reparados(banderas)
	var materiales := "Cada uno pide 2 cercas de madera y 1 fibra de fique"
	if hechos == 0:
		return "Corral viejo: %d tramos de cerca caídos. %s" % [TRAMOS, materiales]
	return "Corral viejo: %d de %d tramos arreglados. %s" % [hechos, TRAMOS, materiales]
