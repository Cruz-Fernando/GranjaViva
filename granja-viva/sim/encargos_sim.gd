class_name EncargosSim
extends RefCounted
## Los encargos de los vecinos (el favor_pide de docs/personajes/relaciones.md):
## un vecino pide algo concreto, Diana lo acepta, tiene un plazo en días y lo
## entrega hablando con él con lo pedido en la mochila.
##
## Un encargo pasa por tres momentos:
##   1. publicado (ofrecidos): el vecino lo está pidiendo. Sale en el tablero de
##      la tienda de Aurelio y en la radio, y al hablarle él mismo lo pide.
##   2. aceptado (activos): Diana dijo que sí. Corre el plazo.
##   3. cumplido o vencido: sale de la lista y el vecino espera unos días
##      (EncargosData.dias_para_repetir) para volver a pedir lo mismo.
## Cada vecino pide una sola cosa a la vez. Los días son Fecha.dia_total().
## Aquí no se toca la mochila ni el dinero: eso lo hace el autoload Metas.

signal cambio

## Reglas generales (máximo de activos, cada cuánto llegan pedidos...).
var datos: EncargosData
## Todos los encargos que existen: id -> EncargoData.
var catalogo := {}
## Los aceptados, en el orden en que se aceptaron: [{"id": "rosalba_huevos", "dia_limite": 12}].
var activos: Array[Dictionary] = []
## Los publicados que esperan respuesta: [{"id": ..., "hasta": último día publicado}].
var ofrecidos: Array[Dictionary] = []
## Desde qué día se puede volver a pedir cada encargo: id -> dia_total.
var espera := {}
## Cuántas veces se ha cumplido cada encargo: id -> veces.
var cumplidos := {}
## Vecinos con un encargo vencido que todavía no le han reclamado a Diana:
## vecino -> id del encargo. Al hablarle, él lo dice (favor_vencido) y se borra.
var reclamos := {}


func _init(ajustes: EncargosData = null) -> void:
	datos = ajustes if ajustes else EncargosData.new()


## Lee todos los .tres de una carpeta (data/encargos/pedidos/).
func cargar_carpeta(carpeta: String) -> void:
	var archivos := Array(ResourceLoader.list_directory(carpeta)).filter(func(a: String) -> bool: return a.ends_with(".tres"))
	archivos.sort()
	for archivo: String in archivos:
		agregar(load(carpeta + archivo))


func agregar(encargo: EncargoData) -> void:
	if encargo and encargo.id != &"":
		catalogo[encargo.id] = encargo


func encargo(id: StringName) -> EncargoData:
	return catalogo.get(id)


func esta_activo(id: StringName) -> bool:
	return _indice(activos, id) >= 0


func esta_ofrecido(id: StringName) -> bool:
	return _indice(ofrecidos, id) >= 0


## Si Diana puede aceptar uno más.
func cabe_otro() -> bool:
	return activos.size() < datos.maximo_activos


## El encargo aceptado de ese vecino, o null.
func activo_de(vecino: StringName) -> EncargoData:
	for a in activos:
		var e := encargo(StringName(a["id"]))
		if e and e.vecino == vecino:
			return e
	return null


## El encargo que ese vecino está pidiendo (publicado y sin aceptar), o null.
func ofrecido_de(vecino: StringName) -> EncargoData:
	for o in ofrecidos:
		var e := encargo(StringName(o["id"]))
		if e and e.vecino == vecino:
			return e
	return null


## Ya tiene algo pedido o aceptado: un vecino pide una sola cosa a la vez.
func ocupado(vecino: StringName) -> bool:
	return activo_de(vecino) != null or ofrecido_de(vecino) != null


## Lo puede pedir hoy: tiene su bandera, el vecino no tiene otro y ya pasó la espera.
func se_puede_pedir(e: EncargoData, banderas: Dictionary, dia: int) -> bool:
	if e.requiere_bandera != "" and not banderas.has(e.requiere_bandera):
		return false
	return not ocupado(e.vecino) and int(espera.get(String(e.id), 0)) <= dia


## Los que se pueden pedir hoy, en orden de id.
func candidatos(banderas: Dictionary, dia: int) -> Array[EncargoData]:
	var lista: Array[EncargoData] = []
	var ids := catalogo.keys()
	ids.sort()
	for id in ids:
		if se_puede_pedir(catalogo[id], banderas, dia):
			lista.append(catalogo[id])
	return lista


## El pedido de la mañana: si caben más publicados y sale la probabilidad, publica
## uno al azar de los candidatos. Devuelve el que llegó o null.
func pedir_del_dia(banderas: Dictionary, dia: int, azar: RandomNumberGenerator) -> EncargoData:
	if ofrecidos.size() >= datos.maximo_ofrecidos:
		return null
	if azar.randf() >= datos.probabilidad_pedido:
		return null
	var lista := candidatos(banderas, dia)
	if lista.is_empty():
		return null
	var elegido: EncargoData = lista[azar.randi_range(0, lista.size() - 1)]
	publicar(elegido.id, dia)
	return elegido


## Publica un encargo a mano (escenas, pruebas). False si no existe o ya está.
func publicar(id: StringName, dia: int) -> bool:
	if encargo(id) == null or esta_ofrecido(id) or esta_activo(id):
		return false
	ofrecidos.append({"id": String(id), "hasta": dia + datos.dias_publicado - 1})
	cambio.emit()
	return true


## Diana dice que sí. False si ya tiene el máximo, si no existe o si ya lo tenía.
## No hace falta que estuviera publicado: una escena puede abrirlo directo.
func aceptar(id: StringName, dia: int) -> bool:
	var e := encargo(id)
	if e == null or esta_activo(id) or not cabe_otro():
		return false
	_quitar(ofrecidos, id)
	activos.append({"id": String(id), "dia_limite": dia + e.plazo})
	cambio.emit()
	return true


## Diana dice que no: deja de estar publicado y el vecino espera para volver a pedirlo.
func rechazar(id: StringName, dia: int) -> void:
	if _quitar(ofrecidos, id):
		espera[String(id)] = dia + datos.dias_para_repetir
		cambio.emit()


## Cuántos faltan para completarlo con lo que lleva Diana ([param totales]:
## id -> cantidad, como Inventario.totales()).
func faltan(id: StringName, totales: Dictionary) -> int:
	var e := encargo(id)
	if e == null:
		return 0
	return maxi(0, e.cantidad - int(totales.get(e.objeto, totales.get(String(e.objeto), 0))))


## El encargo aceptado de ese vecino si Diana ya lleva todo lo que pide, o null.
func listo_para_entregar(vecino: StringName, totales: Dictionary) -> EncargoData:
	var e := activo_de(vecino)
	if e and faltan(e.id, totales) == 0:
		return e
	return null


## Lo entrega (quien llama ya quitó los objetos de la mochila). Lo saca de los
## activos y lo anota como cumplido. False si no estaba aceptado.
func entregar(id: StringName, dia: int) -> bool:
	if not _quitar(activos, id):
		return false
	cumplidos[String(id)] = int(cumplidos.get(String(id), 0)) + 1
	espera[String(id)] = dia + datos.dias_para_repetir
	cambio.emit()
	return true


## Días que le quedan: 0 es "hoy es el último día". -1 si no está aceptado.
func dias_que_quedan(id: StringName, dia: int) -> int:
	var i := _indice(activos, id)
	return int(activos[i]["dia_limite"]) - dia if i >= 0 else -1


## Al empezar el día [param dia]: vencen los aceptados que se pasaron del plazo y
## se despublican los que nadie aceptó. Devuelve los vencidos (EncargoData) para
## que Metas baje el cariño y avise.
func nuevo_dia(dia: int) -> Array[EncargoData]:
	var vencidos: Array[EncargoData] = []
	for a in activos.duplicate():
		if int(a["dia_limite"]) < dia:
			var e := encargo(StringName(a["id"]))
			activos.erase(a)
			espera[String(a["id"])] = dia + datos.dias_para_repetir
			if e:
				vencidos.append(e)
				reclamos[String(e.vecino)] = String(e.id)
	for o in ofrecidos.duplicate():
		if int(o["hasta"]) < dia:
			ofrecidos.erase(o)
			espera[String(o["id"])] = dia + datos.dias_para_repetir
	cambio.emit()
	return vencidos


## El encargo vencido que ese vecino todavía no le ha reclamado, o null.
func reclamo_de(vecino: StringName) -> EncargoData:
	return encargo(StringName(reclamos.get(String(vecino), "")))


func olvidar_reclamo(vecino: StringName) -> void:
	reclamos.erase(String(vecino))


## Cuántos encargos ha cumplido Diana en toda la partida.
func total_cumplidos() -> int:
	var total := 0
	for id in cumplidos:
		total += int(cumplidos[id])
	return total


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	return {
		"activos": activos.duplicate(true),
		"ofrecidos": ofrecidos.duplicate(true),
		"espera": espera.duplicate(),
		"cumplidos": cumplidos.duplicate(),
		"reclamos": reclamos.duplicate(),
	}


## Una partida vieja no trae nada: empieza sin encargos. Se ignoran los encargos
## que ya no existen en data/encargos/pedidos/.
func cargar(guardado: Dictionary) -> void:
	activos.clear()
	for a: Variant in guardado.get("activos", []):
		if a is Dictionary and encargo(StringName(str(a.get("id", "")))):
			activos.append({"id": str(a["id"]), "dia_limite": int(a.get("dia_limite", 0))})
	ofrecidos.clear()
	for o: Variant in guardado.get("ofrecidos", []):
		if o is Dictionary and encargo(StringName(str(o.get("id", "")))):
			ofrecidos.append({"id": str(o["id"]), "hasta": int(o.get("hasta", 0))})
	espera.clear()
	cumplidos.clear()
	reclamos.clear()
	for clave in guardado.get("espera", {}):
		espera[String(clave)] = int(guardado["espera"][clave])
	for clave in guardado.get("cumplidos", {}):
		cumplidos[String(clave)] = int(guardado["cumplidos"][clave])
	for clave in guardado.get("reclamos", {}):
		reclamos[String(clave)] = String(guardado["reclamos"][clave])
	cambio.emit()


static func _indice(lista: Array[Dictionary], id: StringName) -> int:
	for i in lista.size():
		if StringName(lista[i]["id"]) == id:
			return i
	return -1


static func _quitar(lista: Array[Dictionary], id: StringName) -> bool:
	var i := _indice(lista, id)
	if i < 0:
		return false
	lista.remove_at(i)
	return true
