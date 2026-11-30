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

## Las gallinas del gallinero (las mismas de InstalacionSim.animales).
var gallinas: Array[AnimalSim]:
	get:
		return animales
## Huevos puestos anoche que esperan a que Diana los recoja.
var huevos: int = 0
## Huevos que se perdieron anoche por no recogerlos (para avisar).
var huevos_perdidos: int = 0


func _init(datos_instalacion: InstalacionData = null, buscar_raza := Callable()) -> void:
	super(datos_instalacion, buscar_raza)


## Diana recoge un huevo. Devuelve false si no hay.
func recoger_huevo() -> bool:
	if huevos <= 0:
		return false
	huevos -= 1
	cambio.emit()
	return true


## Pasa la noche: se pierden los huevos sin recoger, las gallinas comen y beben
## (si no alcanza, todas reciben la misma parte) y las que pueden ponen.
func nuevo_dia() -> void:
	huevos_perdidos = huevos
	huevos = 0
	pasar_dia_animales()
	for gallina in gallinas:
		var ficha := raza_de(gallina)
		if ficha:
			huevos += gallina.producir(ficha, azar)
	cambio.emit()


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	var datos := guardar_base("gallinas")
	datos["huevos"] = huevos
	return datos


func cargar(datos: Dictionary) -> void:
	cargar_base(datos, "gallinas")
	huevos = int(datos.get("huevos", 0))
	huevos_perdidos = 0
	cambio.emit()


func _nombre_generico() -> String:
	return "Gallina"
