class_name GallineroSim
extends RefCounted
## El gallinero de la abuela: las gallinas, el comedero, el bebedero y los huevos
## que hay por recoger. Cada noche (nuevo_dia) las gallinas comen y beben de lo que
## Diana dejó y las que pueden ponen huevos.
##
## Huevos sin recoger: los de un día se pierden en la noche siguiente (se los comen
## los bichos o se dañan), como dice docs/historia.md en las labores ("se pierde el
## producto del día"). Así recoger es una labor diaria y nunca se amontonan.
##
## El comedero mezcla lo que se le eche: guarda cuánto alimento hay y el promedio
## de sus nutrientes. Al comer, el promedio no cambia.

## Cambió algo que se ve: gallinas, comedero, bebedero o huevos.
signal cambio

var instalacion: InstalacionData
var gallinas: Array[AnimalSim] = []
## Unidades de alimento en el comedero y sus nutrientes promedio.
var alimento: float = 0.0
var energia: float = 0.0
var proteina: float = 0.0
var fibra: float = 0.0
## Unidades de agua en el bebedero.
var agua: float = 0.0
## Huevos puestos anoche que esperan a que Diana los recoja.
var huevos: int = 0
## Huevos que se perdieron anoche por no recogerlos (para avisar).
var huevos_perdidos: int = 0
## El azar de la postura. Las pruebas le ponen una semilla para que den siempre igual.
var azar := RandomNumberGenerator.new()

## Recibe un id de raza y devuelve su RazaData (o null).
var _buscar_raza: Callable


func _init(datos_instalacion: InstalacionData = null, buscar_raza := Callable()) -> void:
	instalacion = datos_instalacion if datos_instalacion else InstalacionData.new()
	_buscar_raza = buscar_raza
	azar.randomize()


func raza_de(animal: AnimalSim) -> RazaData:
	return _buscar_raza.call(animal.raza) if _buscar_raza.is_valid() else null


func esta_vacio() -> bool:
	return gallinas.is_empty()


func espacio_libre() -> int:
	return maxi(0, instalacion.capacidad - gallinas.size())


## Mete una gallina. Devuelve false si ya no cabe.
func agregar(gallina: AnimalSim) -> bool:
	if espacio_libre() == 0:
		return false
	gallinas.append(gallina)
	cambio.emit()
	return true


func buscar(id: String) -> AnimalSim:
	for gallina in gallinas:
		if gallina.id == id:
			return gallina
	return null


## Un nombre de la lista de la raza que ninguna gallina tenga todavía.
## Si ya se usaron todos, repite con número ("Pinta 2").
func nombre_libre(ficha: RazaData) -> String:
	var usados := {}
	for gallina in gallinas:
		usados[gallina.nombre] = true
	var lista := ficha.nombres if ficha and not ficha.nombres.is_empty() else PackedStringArray(["Gallina"])
	for vuelta in range(1, 100):
		for base in lista:
			var nombre := base if vuelta == 1 else "%s %d" % [base, vuelta]
			if not usados.has(nombre):
				return nombre
	return lista[0]


## Cuánto alimento más cabe en el comedero.
func espacio_comedero() -> float:
	return maxf(0.0, instalacion.capacidad_comedero - alimento)


## Echa alimento al comedero, de a unidades enteras. Devuelve cuántas entraron
## (0 si no es alimento o si el comedero está lleno).
func echar_alimento(item: ItemData, cuantos := 1) -> int:
	if item == null or not item.es_alimento() or cuantos <= 0:
		return 0
	var entran := mini(cuantos, floori(espacio_comedero() + 0.0001))
	if entran <= 0:
		return 0
	var total := alimento + entran
	energia = (energia * alimento + item.energia * entran) / total
	proteina = (proteina * alimento + item.proteina * entran) / total
	fibra = (fibra * alimento + item.fibra * entran) / total
	alimento = total
	cambio.emit()
	return entran


func bebedero_lleno() -> bool:
	return agua >= instalacion.capacidad_bebedero


## Llena el bebedero hasta el borde. Devuelve false si ya estaba lleno.
func llenar_bebedero() -> bool:
	if bebedero_lleno():
		return false
	agua = instalacion.capacidad_bebedero
	cambio.emit()
	return true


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
	var necesita_comida := 0.0
	var necesita_agua := 0.0
	for gallina in gallinas:
		var ficha := raza_de(gallina)
		if ficha:
			necesita_comida += ficha.consumo_diario
			necesita_agua += ficha.agua_diaria
	var fraccion_comida := _fraccion(alimento, necesita_comida)
	var fraccion_agua := _fraccion(agua, necesita_agua)
	# Lo que comen tiene los nutrientes de antes de vaciarse el comedero.
	var racion := [energia, proteina, fibra]
	alimento = maxf(0.0, alimento - necesita_comida * fraccion_comida)
	agua = maxf(0.0, agua - necesita_agua * fraccion_agua)
	if alimento < 0.0001:
		_vaciar_comedero()

	for gallina in gallinas:
		var ficha := raza_de(gallina)
		if ficha == null:
			continue
		var factor := ficha.factor_racion(racion[0], racion[1], racion[2]) if fraccion_comida > 0.0 else 0.0
		gallina.pasar_dia(ficha, fraccion_comida, fraccion_agua, factor)
		huevos += gallina.producir(ficha, azar)
	cambio.emit()


## Cuántos días alcanza lo del comedero para las gallinas de ahora (0 si no hay gallinas).
func dias_de_alimento() -> float:
	var necesita := 0.0
	for gallina in gallinas:
		var ficha := raza_de(gallina)
		if ficha:
			necesita += ficha.consumo_diario
	return alimento / necesita if necesita > 0.0 else 0.0


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	var lista := []
	for gallina in gallinas:
		lista.append(gallina.guardar())
	return {
		"gallinas": lista, "alimento": alimento, "energia": energia, "proteina": proteina,
		"fibra": fibra, "agua": agua, "huevos": huevos,
	}


func cargar(datos: Dictionary) -> void:
	gallinas.clear()
	for d: Dictionary in datos.get("gallinas", []):
		gallinas.append(AnimalSim.desde(d))
	alimento = float(datos.get("alimento", 0.0))
	energia = float(datos.get("energia", 0.0))
	proteina = float(datos.get("proteina", 0.0))
	fibra = float(datos.get("fibra", 0.0))
	agua = float(datos.get("agua", 0.0))
	huevos = int(datos.get("huevos", 0))
	huevos_perdidos = 0
	cambio.emit()


func _vaciar_comedero() -> void:
	alimento = 0.0
	energia = 0.0
	proteina = 0.0
	fibra = 0.0


## Qué parte de lo que se necesita hay: 1 si alcanza (o si no se necesita nada).
static func _fraccion(hay: float, necesita: float) -> float:
	if necesita <= 0.0:
		return 1.0
	return clampf(hay / necesita, 0.0, 1.0)
