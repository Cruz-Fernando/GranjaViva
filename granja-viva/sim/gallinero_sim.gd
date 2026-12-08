class_name GallineroSim
extends InstalacionSim
## El gallinero de la abuela: las gallinas, el comedero, el bebedero y los huevos
## que hay por recoger. Cada noche (nuevo_dia) las gallinas comen y beben de lo que
## Diana dejó y las que pueden ponen huevos. Lo del comedero y el bebedero es
## común con el corral y está en InstalacionSim.
##
## Huevos sin recoger: los de un día se pierden en la noche siguiente (se los comen
## los bichos o se dañan), como dice docs/historia.md en las labores ("se pierde el
## producto del día"). Así recoger es una labor diaria y nunca se amontonan.
## Con el nidal (docs/diseno/mejoras/nidal.md) aguantan 2 noches: en el nido no se
## pisan ni se ensucian (InstalacionSim.noches_huevos()).

## Las gallinas del gallinero (las mismas de InstalacionSim.animales).
var gallinas: Array[AnimalSim]:
	get:
		return animales
## Huevos que esperan a que Diana los recoja (todas las noches juntas).
## Asignarlo a mano los cuenta como puestos anoche.
var huevos: int:
	get:
		var total := 0
		for cuantos in _huevos_por_noche:
			total += cuantos
		return total
	set(valor):
		_huevos_por_noche.clear()
		if valor > 0:
			_huevos_por_noche.append(valor)
## Huevos que se perdieron anoche por no recogerlos (para avisar).
var huevos_perdidos: int = 0
## La puerta del gallinero (E en la finca). Cerrada, las gallinas quedan adentro y
## el zorro no entra de noche; abierta, salen a picotear al frente. Empieza abierta.
var puerta_cerrada := false
## La puerta estuvo abierta en algún momento del día de hoy (antes de la noche).
## Si amanece cerrada y nadie la abre en todo el día, en la noche baja el bienestar
## (InstalacionData.bienestar_baja_encerradas).
var abierta_de_dia := true
## Anoche las gallinas pasaron el día encerradas (para avisar).
var encerradas_anoche := false

## Huevos por recoger según la noche en que se pusieron: [0] los de anoche, [1] los
## de antenoche (solo con nidal)...
var _huevos_por_noche: Array[int] = []


func _init(datos_instalacion: InstalacionData = null, buscar_raza := Callable()) -> void:
	super(datos_instalacion, buscar_raza)


## Diana recoge un huevo. Devuelve false si no hay.
func recoger_huevo() -> bool:
	return recoger_huevos(1) == 1


## Diana recoge hasta [param cuantos] huevos de una vez (con el nidal, todos los que
## quepan en la mochila). Primero los más viejos. Devuelve cuántos recogió.
func recoger_huevos(cuantos: int) -> int:
	var recogidos := 0
	while recogidos < cuantos and not _huevos_por_noche.is_empty():
		var ultimo := _huevos_por_noche.size() - 1
		var toma := mini(cuantos - recogidos, _huevos_por_noche[ultimo])
		_huevos_por_noche[ultimo] -= toma
		recogidos += toma
		if _huevos_por_noche[ultimo] <= 0:
			_huevos_por_noche.remove_at(ultimo)
	if recogidos > 0:
		cambio.emit()
	return recogidos


## Abre la puerta. [param de_dia] dice si es antes de la noche: así cuenta como
## que las gallinas salieron hoy. Devuelve false si ya estaba abierta.
func abrir_puerta(de_dia := true) -> bool:
	if de_dia:
		abierta_de_dia = true
	if not puerta_cerrada:
		return false
	puerta_cerrada = false
	cambio.emit()
	return true


## Cierra la puerta. Devuelve false si ya estaba cerrada.
func cerrar_puerta() -> bool:
	if puerta_cerrada:
		return false
	puerta_cerrada = true
	cambio.emit()
	return true


## Abre la puerta si está cerrada y la cierra si está abierta. Devuelve si quedó cerrada.
func cambiar_puerta(de_dia := true) -> bool:
	if puerta_cerrada:
		abrir_puerta(de_dia)
	else:
		cerrar_puerta()
	return puerta_cerrada


## Hoy no salieron: la puerta no se abrió en todo el día.
func pasaron_el_dia_encerradas() -> bool:
	return not abierta_de_dia and not esta_vacio()


## Pasa la noche: se pierden los huevos que ya no aguantan otra noche (1 sin nidal,
## 2 con nidal), si no salieron en todo el día baja su bienestar, las gallinas comen y beben (si no alcanza, todas reciben la misma
## parte) y las que pueden ponen.
func nuevo_dia() -> void:
	var noches := noches_huevos()
	huevos_perdidos = 0
	while _huevos_por_noche.size() >= noches:
		huevos_perdidos += _huevos_por_noche.pop_back()
	# Todo el día encerradas: se aburren y se estresan un poco.
	encerradas_anoche = pasaron_el_dia_encerradas()
	if encerradas_anoche:
		for gallina in gallinas:
			gallina.bienestar = maxf(0.0, gallina.bienestar - instalacion.bienestar_baja_encerradas)
	# Mañana cuenta desde cero: si amanece abierta, ya salieron.
	abierta_de_dia = not puerta_cerrada
	pasar_dia_animales()
	var puestos := 0
	for gallina in gallinas:
		var ficha := raza_de(gallina)
		if ficha:
			puestos += gallina.producir(ficha, azar)
	_huevos_por_noche.push_front(puestos)
	_quitar_noches_vacias()
	cambio.emit()


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	var datos := guardar_base("gallinas")
	datos["huevos"] = huevos
	datos["huevos_por_noche"] = _huevos_por_noche.duplicate()
	datos["puerta_cerrada"] = puerta_cerrada
	datos["abierta_de_dia"] = abierta_de_dia
	return datos


## Una partida sin "huevos_por_noche" (de antes del nidal) los cuenta todos de anoche.
## Una de antes de la puerta carga con la puerta abierta.
func cargar(datos: Dictionary) -> void:
	puerta_cerrada = bool(datos.get("puerta_cerrada", false))
	abierta_de_dia = bool(datos.get("abierta_de_dia", not puerta_cerrada))
	encerradas_anoche = false
	cargar_base(datos, "gallinas")
	if datos.has("huevos_por_noche"):
		_huevos_por_noche.clear()
		for cuantos in datos["huevos_por_noche"]:
			_huevos_por_noche.append(maxi(0, int(cuantos)))
		_quitar_noches_vacias()
	else:
		huevos = int(datos.get("huevos", 0))
	huevos_perdidos = 0
	cambio.emit()


func _nombre_generico() -> String:
	return "Gallina"


## Quita las noches del final que ya no tienen huevos (no hace falta recordarlas).
func _quitar_noches_vacias() -> void:
	while not _huevos_por_noche.is_empty() and _huevos_por_noche[-1] <= 0:
		_huevos_por_noche.pop_back()
