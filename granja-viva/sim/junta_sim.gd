class_name JuntaSim
extends RefCounted
## El Tablero de la Junta: lo que Diana lleva aportado a cada proyecto
## (ProyectoData) y los que ya se terminaron. No sabe de la mochila ni del
## dinero: Metas le dice cuánto aporta y él responde cuánto se recibió (nunca
## más de lo que falta). Se guarda con guardar()/cargar().

signal cambio

const CARPETA := "res://data/junta/"

## Ordenados por ProyectoData.orden.
var proyectos: Array[ProyectoData] = []
## id del proyecto (texto) → {id del objeto (texto): cuántos}.
var aportado := {}
## id del proyecto (texto) → Duraznos aportados.
var dinero := {}
## ids de los terminados, en el orden en que se terminaron.
var hechos: Array[String] = []


func cargar_carpeta(ruta := CARPETA) -> void:
	for archivo in ResourceLoader.list_directory(ruta):
		if archivo.ends_with(".tres"):
			var p := load(ruta + archivo) as ProyectoData
			if p:
				agregar(p)


func agregar(p: ProyectoData) -> void:
	proyectos.append(p)
	proyectos.sort_custom(func(a: ProyectoData, b: ProyectoData) -> bool: return a.orden < b.orden)


func proyecto(id: StringName) -> ProyectoData:
	for p in proyectos:
		if p.id == id:
			return p
	return null


func esta_hecho(id: StringName) -> bool:
	return hechos.has(String(id))


## Sale en el tablero para aportar: no está terminado y ya se cumplió lo que pide.
func disponible(p: ProyectoData, banderas: Dictionary) -> bool:
	return not esta_hecho(p.id) and (p.requiere_bandera == "" or banderas.has(p.requiere_bandera))


func disponibles(banderas: Dictionary) -> Array[ProyectoData]:
	return _los_que(func(p: ProyectoData) -> bool: return disponible(p, banderas))


## Los que todavía no salen porque falta otro proyecto.
func bloqueados(banderas: Dictionary) -> Array[ProyectoData]:
	return _los_que(func(p: ProyectoData) -> bool: return not esta_hecho(p.id) and not disponible(p, banderas))


func terminados() -> Array[ProyectoData]:
	return _los_que(func(p: ProyectoData) -> bool: return esta_hecho(p.id))


func _los_que(cumple: Callable) -> Array[ProyectoData]:
	var lista: Array[ProyectoData] = []
	for p in proyectos:
		if cumple.call(p):
			lista.append(p)
	return lista


func aportado_de(id: StringName, objeto: StringName) -> int:
	return int(aportado.get(String(id), {}).get(String(objeto), 0))


func falta(id: StringName, objeto: StringName) -> int:
	var p := proyecto(id)
	if p == null:
		return 0
	return maxi(0, int(p.aportes.get(objeto, p.aportes.get(String(objeto), 0))) - aportado_de(id, objeto))


func dinero_aportado(id: StringName) -> int:
	return int(dinero.get(String(id), 0))


func falta_dinero(id: StringName) -> int:
	var p := proyecto(id)
	return 0 if p == null else maxi(0, p.dinero - dinero_aportado(id))


## Recibe hasta [param cantidad] de [param objeto]. Devuelve cuántos recibió.
func aportar(id: StringName, objeto: StringName, cantidad: int) -> int:
	if esta_hecho(id):
		return 0
	var recibe := mini(cantidad, falta(id, objeto))
	if recibe <= 0:
		return 0
	var del_proyecto: Dictionary = aportado.get(String(id), {})
	del_proyecto[String(objeto)] = aportado_de(id, objeto) + recibe
	aportado[String(id)] = del_proyecto
	cambio.emit()
	return recibe


## Recibe hasta [param cantidad] Duraznos. Devuelve cuántos recibió.
func aportar_dinero(id: StringName, cantidad: int) -> int:
	if esta_hecho(id):
		return 0
	var recibe := mini(cantidad, falta_dinero(id))
	if recibe <= 0:
		return 0
	dinero[String(id)] = dinero_aportado(id) + recibe
	cambio.emit()
	return recibe


## Ya tiene todo lo que pide (falta que la Junta lo termine).
func completo(id: StringName) -> bool:
	var p := proyecto(id)
	if p == null or falta_dinero(id) > 0:
		return false
	for objeto in p.aportes:
		if falta(id, StringName(objeto)) > 0:
			return false
	return true


## Lo termina si está completo. Devuelve false si no.
func terminar(id: StringName) -> bool:
	if esta_hecho(id) or not completo(id):
		return false
	hechos.append(String(id))
	cambio.emit()
	return true


## Cuánto va, de 0 a 1: el promedio de cada aporte (y del dinero).
func progreso(id: StringName) -> float:
	var p := proyecto(id)
	if p == null:
		return 0.0
	if esta_hecho(id):
		return 1.0
	var partes := 0.0
	var cuantas := 0
	for objeto in p.aportes:
		var pide := int(p.aportes[objeto])
		if pide > 0:
			partes += float(aportado_de(id, StringName(objeto))) / pide
			cuantas += 1
	if p.dinero > 0:
		partes += float(dinero_aportado(id)) / p.dinero
		cuantas += 1
	return 1.0 if cuantas == 0 else partes / cuantas


## Lo que suman al pago del cajón los proyectos terminados.
func bono_cajon() -> float:
	var bono := 0.0
	for p in terminados():
		bono += p.bono_cajon
	return bono


func guardar() -> Dictionary:
	return {"aportado": aportado.duplicate(true), "dinero": dinero.duplicate(), "hechos": hechos.duplicate()}


## Carga lo guardado. Lo que no está (partida vieja) queda en cero; los
## proyectos que ya no existen se ignoran.
func cargar(datos: Dictionary) -> void:
	aportado.clear()
	dinero.clear()
	hechos.clear()
	var guardado_aportes: Dictionary = datos.get("aportado", {})
	for id in guardado_aportes:
		if proyecto(StringName(id)) == null or not guardado_aportes[id] is Dictionary:
			continue
		var del_proyecto := {}
		for objeto in guardado_aportes[id]:
			del_proyecto[String(objeto)] = int(guardado_aportes[id][objeto])
		aportado[String(id)] = del_proyecto
	var guardado_dinero: Dictionary = datos.get("dinero", {})
	for id in guardado_dinero:
		if proyecto(StringName(id)) != null:
			dinero[String(id)] = int(guardado_dinero[id])
	for id: Variant in datos.get("hechos", []):
		if proyecto(StringName(String(id))) != null and not hechos.has(String(id)):
			hechos.append(String(id))
	cambio.emit()
