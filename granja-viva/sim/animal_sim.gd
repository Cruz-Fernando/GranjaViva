class_name AnimalSim
extends RefCounted
## Ficha de un animal: una gallina del gallinero o, después, Lucero en el corral.
## Cada noche su instalación le dice cuánto comió y bebió y él actualiza su
## nutrición, salud y bienestar (de 0 a 1) según su raza (RazaData).
##
## En el MVP los animales no mueren: si se descuidan enferman, dejan de producir
## y se recuperan con unos días de cuidado. La salud nunca baja de 0.
##
## No sabe de escenas ni de dibujos; la escena del animal solo lee esta ficha.

var id: String = ""
var nombre: String = ""
var especie: StringName = &""
## Id de su raza (RazaData.id).
var raza: StringName = &""
var edad_dias: int = 0
var salud: float = 1.0
var bienestar: float = 1.0
## Qué tan bien alimentado está (sube y baja despacio según la ración).
var nutricion: float = 1.0
var enfermo: bool = false
## Si comió y bebió en el último día que pasó (al dormir). Un animal recién
## llegado viene comido y bebido.
var comio_hoy: bool = true
var bebio_hoy: bool = true
## Días seguidos bien cuidado estando enfermo: con los de su raza se cura.
var dias_de_cuidado: int = 0
## Lo que produjo en la última noche (huevos, litros).
var produjo: int = 0


## Pasa un día de su vida. [param fraccion_comida] y [param fraccion_agua] (de 0 a 1)
## dicen qué parte de lo que necesitaba encontró en el comedero y el bebedero;
## [param factor_racion] qué tan buena era esa comida para su raza
## (ver RazaData.factor_racion).
func pasar_dia(ficha: RazaData, fraccion_comida: float, fraccion_agua: float, factor_racion: float) -> void:
	edad_dias += 1
	comio_hoy = fraccion_comida > 0.0
	bebio_hoy = fraccion_agua > 0.0

	# Nutrición: se acerca a lo que de verdad aprovechó hoy. Con poca agua come menos.
	var aprovechado := clampf(fraccion_comida, 0.0, 1.0) * clampf(fraccion_agua, 0.0, 1.0) * clampf(factor_racion, 0.0, 1.0)
	nutricion = clampf(lerpf(nutricion, aprovechado, ficha.ajuste_nutricion), 0.0, 1.0)
	var desnutrido := nutricion < ficha.nutricion_minima

	# Salud y bienestar: el hambre, la sed y la desnutrición los bajan.
	if not comio_hoy:
		salud -= ficha.salud_baja_sin_comida
		bienestar -= ficha.bienestar_baja_sin_comida
	if not bebio_hoy:
		salud -= ficha.salud_baja_sin_agua
		bienestar -= ficha.bienestar_baja_sin_agua
	if desnutrido:
		salud -= ficha.salud_baja_desnutricion
	var cuidado := comio_hoy and bebio_hoy and not desnutrido
	if cuidado:
		salud += ficha.salud_sube_con_cuidado
	if enfermo:
		bienestar -= ficha.bienestar_baja_enfermo
	elif cuidado:
		bienestar += ficha.bienestar_sube_con_cuidado
	salud = clampf(salud, 0.0, 1.0)
	bienestar = clampf(bienestar, 0.0, 1.0)

	# Enfermar y curarse. Nunca muere.
	if enfermo:
		dias_de_cuidado = dias_de_cuidado + 1 if cuidado else 0
		if dias_de_cuidado >= ficha.dias_para_recuperarse and salud >= ficha.umbral_enfermedad:
			enfermo = false
			dias_de_cuidado = 0
	elif salud < ficha.umbral_enfermedad:
		enfermo = true
		dias_de_cuidado = 0


## Puede producir hoy: ya tiene la edad, no está enfermo, comió y bebió.
func puede_producir(ficha: RazaData) -> bool:
	return edad_dias >= ficha.edad_produccion_dias and not enfermo and comio_hoy and bebio_hoy


## Lo que se espera que produzca: Potencial × Nutrición × Salud × Bienestar.
func produccion_esperada(ficha: RazaData) -> float:
	if not puede_producir(ficha):
		return 0.0
	return ficha.potencial * nutricion * salud * bienestar


## Cuánto produce esta noche. La parte entera de lo esperado es segura y la
## fracción es la probabilidad de una unidad más (0,4 huevos = 40 % de poner uno).
func producir(ficha: RazaData, azar: RandomNumberGenerator) -> int:
	var esperado := produccion_esperada(ficha)
	var unidades := floori(esperado)
	if azar.randf() < esperado - unidades:
		unidades += 1
	produjo = unidades
	return unidades


## Cómo se ve, en palabras: el diseño pide síntomas y no barras de vida.
func descripcion(ficha: RazaData) -> String:
	var sintomas: PackedStringArray = []
	if enfermo:
		sintomas.append("está decaída, con las plumas esponjadas" if especie == &"gallina" else "está decaída y sin apetito")
	if not comio_hoy:
		sintomas.append("tiene hambre")
	if not bebio_hoy:
		sintomas.append("tiene sed")
	if ficha and nutricion < ficha.nutricion_minima:
		sintomas.append("se ve flaca")
	if bienestar < 0.5 and not enfermo:
		sintomas.append("anda inquieta")
	if sintomas.is_empty():
		var animo := "se ve sana y contenta" if nutricion >= 0.8 else "se ve sana; con mejor ración rendiría más"
		return "%s %s." % [nombre, animo]
	var texto := "%s %s." % [nombre, ", ".join(sintomas)]
	if enfermo:
		texto += " Necesita comida, agua y unos días de cuidado."
	return texto


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	return {
		"id": id, "nombre": nombre, "especie": String(especie), "raza": String(raza),
		"edad_dias": edad_dias, "salud": salud, "bienestar": bienestar, "nutricion": nutricion,
		"enfermo": enfermo, "comio_hoy": comio_hoy, "bebio_hoy": bebio_hoy,
		"dias_de_cuidado": dias_de_cuidado, "produjo": produjo,
	}


## JSON devuelve los números como decimales: los enteros pasan por int().
static func desde(datos: Dictionary) -> AnimalSim:
	var animal := AnimalSim.new()
	animal.cargar(datos)
	return animal


func cargar(datos: Dictionary) -> void:
	id = String(datos.get("id", ""))
	nombre = String(datos.get("nombre", ""))
	especie = StringName(datos.get("especie", ""))
	raza = StringName(datos.get("raza", ""))
	edad_dias = int(datos.get("edad_dias", 0))
	salud = clampf(float(datos.get("salud", 1.0)), 0.0, 1.0)
	bienestar = clampf(float(datos.get("bienestar", 1.0)), 0.0, 1.0)
	nutricion = clampf(float(datos.get("nutricion", 1.0)), 0.0, 1.0)
	enfermo = bool(datos.get("enfermo", false))
	comio_hoy = bool(datos.get("comio_hoy", true))
	bebio_hoy = bool(datos.get("bebio_hoy", true))
	dias_de_cuidado = int(datos.get("dias_de_cuidado", 0))
	produjo = int(datos.get("produjo", 0))
