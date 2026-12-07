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


## Pasa la noche: se pierden los huevos que ya no aguantan otra noche (1 sin nidal,
## 2 con nidal), las gallinas comen y beben (si no alcanza, todas reciben la misma
## parte) y las que pueden ponen.
func nuevo_dia() -> void:
	var noches := noches_huevos()
	huevos_perdidos = 0
	while _huevos_por_noche.size() >= noches:
		huevos_perdidos += _huevos_por_noche.pop_back()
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
	return datos


## Una partida sin "huevos_por_noche" (de antes del nidal) los cuenta todos de anoche.
func cargar(datos: Dictionary) -> void:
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
