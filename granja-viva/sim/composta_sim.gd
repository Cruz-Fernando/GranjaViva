class_name CompostaSim
extends RefCounted
## Una compostera (docs/diseno/instalaciones/compostera.md): convierte lo que sobra
## en la finca (fibra, pasto, la boñiga de Lucero) en compost para la tierra.
##
## Es un lote cerrado: se le echa material y la primera noche con algo adentro se
## tapa; ya no recibe más hasta vaciarla. Cada noche tapada suma 1 punto, o 2 si se
## volteó con el azadón en los últimos días. Con los puntos de CompostaData está
## listo y da 1 compost por cada 2 cargas.

enum Estado { VACIA, CON_MATERIAL, LISTA }

var datos: CompostaData
var cargas: int = 0
var tapada: bool = false
var puntos: int = 0
## Día (Fecha.dia_total) en que se volteó por última vez; -1000 si nunca.
var ultimo_volteo: int = -1000


func _init(datos_composta: CompostaData = null) -> void:
	datos = datos_composta if datos_composta else CompostaData.new()


func estado() -> Estado:
	if esta_lista():
		return Estado.LISTA
	return Estado.CON_MATERIAL if cargas > 0 else Estado.VACIA


func esta_lista() -> bool:
	return tapada and puntos >= datos.puntos_para_madurar


func esta_vacia() -> bool:
	return cargas == 0


## Si se le puede echar una unidad de ese objeto ahora.
func acepta(item: ItemData) -> bool:
	return item != null and item.cargas_compost > 0 and not tapada \
		and cargas + item.cargas_compost <= datos.capacidad


## Echa una unidad. Devuelve false si no se composta, está tapada o no cabe.
func echar(item: ItemData) -> bool:
	if not acepta(item):
		return false
	cargas += item.cargas_compost
	return true


## Se puede voltear si tiene material, no está listo y no se volteó hoy.
func puede_voltear(dia: int) -> bool:
	return cargas > 0 and not esta_lista() and ultimo_volteo != dia


func voltear(dia: int) -> bool:
	if not puede_voltear(dia):
		return false
	ultimo_volteo = dia
	return true


## La noche del día [param dia]: con algo adentro se tapa y madura.
func nuevo_dia(dia: int) -> void:
	if cargas == 0 or esta_lista():
		return
	tapada = true
	var volteada := dia - ultimo_volteo < datos.dias_que_dura_volteo
	puntos = mini(datos.puntos_para_madurar, puntos + (2 if volteada else 1))


## Cuánto compost da ahora (0 si no está listo).
func compost_que_da() -> int:
	if not esta_lista():
		return 0
	return floori(float(cargas) / datos.cargas_por_compost)


## Saca el compost y la deja vacía para otro lote. Devuelve cuántos dio (0 si no
## estaba lista). Quien llama mira antes si cabe en la mochila.
func sacar() -> int:
	var da := compost_que_da()
	if not esta_lista():
		return 0
	cargas = 0
	tapada = false
	puntos = 0
	ultimo_volteo = -1000
	return da


func guardar() -> Dictionary:
	return {"cargas": cargas, "tapada": tapada, "puntos": puntos, "ultimo_volteo": ultimo_volteo}


func cargar(d: Dictionary) -> void:
	cargas = int(d.get("cargas", 0))
	tapada = bool(d.get("tapada", false))
	puntos = int(d.get("puntos", 0))
	ultimo_volteo = int(d.get("ultimo_volteo", -1000))
