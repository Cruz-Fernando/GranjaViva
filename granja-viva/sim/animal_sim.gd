class_name AnimalSim
extends RefCounted
## Ficha de un animal: una gallina del gallinero o Lucero en el corral.
## Cada noche su instalación le dice cuánto comió y bebió y él actualiza su
## nutrición, salud y bienestar (de 0 a 1) según su raza (RazaData).
##
## En el MVP los animales no mueren: si se descuidan enferman, dejan de producir
## y se recuperan con unos días de cuidado. La salud nunca baja de 0.
##
## No sabe de escenas ni de dibujos; la escena del animal solo lee esta ficha.

## Cuántas noches guarda el registro de la libreta de campo (una temporada).
const NOCHES_REGISTRO := 28
## Umbrales de las palabras con que se describe la salud y el bienestar (de 0 a 1):
## desde ALTO se ve "sana" y "contenta"; desde MEDIO, "algo decaída" y "un poco
## intranquila"; por debajo, "débil" e "inquieta" (ver palabra_salud y palabra_bienestar).
const ALTO := 0.8
const MEDIO := 0.5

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
## De qué está enferma: &"" si es por descuido (hambre, sed, desnutrición) o
## &"mastitis" si fue por no ordeñarla. Cambia los síntomas que se ven.
var enfermedad: StringName = &""
## Si comió y bebió en el último día que pasó (al dormir). Un animal recién
## llegado viene comido y bebido.
var comio_hoy: bool = true
var bebio_hoy: bool = true
## Días seguidos bien cuidado estando enfermo: con los de su raza se cura.
var dias_de_cuidado: int = 0
## Lo que produjo en la última noche (huevos, litros).
var produjo: int = 0
## Días de gestación: -1 si no está preñada. Sube cada noche hasta la duración de su
## raza (RazaData.dias_gestacion); esa noche pare (AnimalesSim) y vuelve a -1.
var dias_prenez: int = -1
## Registro de la libreta de campo, una entrada por noche (la más nueva al final,
## máximo NOCHES_REGISTRO; lo más viejo se borra). Cada entrada es
## {"dia": dia_total, "produjo": int, "calidad": "corriente|buena|excelente|",
## "comio": bool, "bebio": bool, "enfermo": bool}. La llena anotar_noche().
var registro: Array[Dictionary] = []
## Lo producido en cada temporada desde que empezó la partida: índice de la
## temporada (0 = la primera) en texto -> total. Para la reunión del Acto 3.
var por_temporada: Dictionary = {}
## Id de la madre si nació en la finca (vacío si llegó comprada o regalada).
var madre: String = ""
## Si tomó calostro su primer día. Los que llegan ya lo tomaron.
var tomo_calostro: bool = true


## Pasa un día de su vida. [param fraccion_comida] y [param fraccion_agua] (de 0 a 1)
## dicen qué parte de lo que necesitaba encontró en el comedero y el bebedero;
## [param factor_racion] qué tan buena era esa comida para su raza
## (ver RazaData.factor_racion). [param bienestar_extra] es lo que suman las mejoras
## de su instalación (el nidal) cada noche que esté bien cuidado y sano.
func pasar_dia(ficha: RazaData, fraccion_comida: float, fraccion_agua: float, factor_racion: float, bienestar_extra := 0.0) -> void:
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
		bienestar += ficha.bienestar_sube_con_cuidado + bienestar_extra
	salud = clampf(salud, 0.0, 1.0)
	bienestar = clampf(bienestar, 0.0, 1.0)

	# Enfermar y curarse. Nunca muere.
	if enfermo:
		dias_de_cuidado = dias_de_cuidado + 1 if cuidado else 0
		if dias_de_cuidado >= ficha.dias_para_recuperarse and salud >= ficha.umbral_enfermedad:
			enfermo = false
			enfermedad = &""
			dias_de_cuidado = 0
	elif salud < ficha.umbral_enfermedad:
		enfermar()

	# La gestación avanza sola hasta el tope; el parto lo hace AnimalesSim esa noche.
	if esta_prenada():
		dias_prenez = mini(dias_prenez + 1, ficha.dias_gestacion)


## Se enferma (si no lo estaba). [param causa]: &"" por descuido, &"mastitis"...
## Se cura igual que siempre: unos días seguidos de cuidado.
func enfermar(causa: StringName = &"") -> void:
	if enfermo:
		return
	enfermo = true
	enfermedad = causa
	dias_de_cuidado = 0


## La leche de ayer se quedó sin ordeñar [param noches_seguidas] noches: baja la
## salud y puede darle mastitis, con más probabilidad cuantas más noches seguidas.
## Devuelve true si le dio mastitis esta noche.
func quedar_sin_ordenar(ficha: RazaData, noches_seguidas: int, azar: RandomNumberGenerator) -> bool:
	if ficha == null or noches_seguidas <= 0:
		return false
	salud = clampf(salud - ficha.salud_baja_sin_ordeno, 0.0, 1.0)
	if enfermo:
		return false
	if azar.randf() < ficha.riesgo_mastitis_por_dia * noches_seguidas:
		enfermar(&"mastitis")
		return true
	return false


func esta_prenada() -> bool:
	return dias_prenez >= 0


## Nació en la finca y todavía no tiene edad de producir (Aurora, la ternera).
func es_cria(ficha: RazaData) -> bool:
	return madre != "" and ficha != null and edad_dias < ficha.edad_produccion_dias


## Días que le quedan tomando leche de la madre (0 si ya no lacta o no nació en la finca).
func dias_de_lactancia(ficha: RazaData) -> int:
	if madre == "" or ficha == null:
		return 0
	return maxi(0, ficha.dias_lactancia - edad_dias)


## "sana", "algo decaída" o "débil", según la salud (ALTO y MEDIO).
static func palabra_salud(valor: float) -> String:
	if valor >= ALTO:
		return "sana"
	return "algo decaída" if valor >= MEDIO else "débil"


## "contenta", "un poco intranquila" o "inquieta", según el bienestar (ALTO y MEDIO).
static func palabra_bienestar(valor: float) -> String:
	if valor >= ALTO:
		return "contenta"
	return "un poco intranquila" if valor >= MEDIO else "inquieta"


## Ya cumplió la gestación de su raza: pare esta noche.
func cumplio_gestacion(ficha: RazaData) -> bool:
	return esta_prenada() and ficha != null and ficha.dias_gestacion > 0 and dias_prenez >= ficha.dias_gestacion


## Nació en la finca y todavía toma solo leche de la madre (RazaData.dias_lactancia).
func es_lactante(ficha: RazaData) -> bool:
	return madre != "" and ficha != null and edad_dias < ficha.dias_lactancia


## Días que le faltan para cumplir la gestación (0 si ya cumplió o no está preñada).
func dias_para_parto(ficha: RazaData) -> int:
	if not esta_prenada() or ficha == null:
		return 0
	return maxi(0, ficha.dias_gestacion - dias_prenez)


## Qué tan bien está para la calidad de lo que produce (de 0 a 1): la misma
## fórmula del diseño sin el potencial (nutrición × salud × bienestar).
func indice_calidad() -> float:
	return nutricion * salud * bienestar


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


## Anota la noche [param dia] (Fecha.dia_total()) en el registro: lo que produjo,
## la calidad (vacía si no aplica, como en los huevos), si comió, bebió y si está
## enferma. Se llama después de pasar_dia() y producir().
func anotar_noche(dia: int, calidad := "") -> void:
	registro.append({
		"dia": dia, "produjo": produjo, "calidad": calidad,
		"comio": comio_hoy, "bebio": bebio_hoy, "enfermo": enfermo,
	})
	while registro.size() > NOCHES_REGISTRO:
		registro.pop_front()
	if produjo > 0:
		var clave := str(maxi(0, dia - 1) / Calendario.DIAS_POR_TEMPORADA)
		por_temporada[clave] = int(por_temporada.get(clave, 0)) + produjo


## Las últimas [param noches] entradas del registro (o menos si no hay tantas).
func ultimas_noches(noches: int) -> Array[Dictionary]:
	return registro.slice(maxi(0, registro.size() - noches))


## Condición corporal de 1 a 5 en pasos de 0,25. Provisional mientras Diana da el
## modelo: 1 + 2,5 × nutrición (con nutrición 1 da 3,5, la ideal para una vaca de leche).
func condicion_corporal() -> float:
	return snappedf(1.0 + 2.5 * nutricion, 0.25)


## Cómo se ve, en palabras: el diseño pide síntomas y no barras de vida.
## "Sana y contenta" solo con salud, bienestar y nutrición altos (ALTO).
func descripcion(ficha: RazaData) -> String:
	var sintomas: PackedStringArray = []
	# La cría que lacta no come del pesebre: si la madre no comió, le faltó leche.
	var lactante := es_lactante(ficha)
	if enfermo and enfermedad == &"mastitis":
		sintomas.append("tiene la ubre hinchada, caliente y le duele al tocarla")
	elif enfermo:
		sintomas.append("está decaída, con las plumas esponjadas" if especie == &"gallina" else "está decaída y sin apetito")
	if not comio_hoy:
		sintomas.append("le faltó leche" if lactante else "tiene hambre")
	if not bebio_hoy and not lactante:
		sintomas.append("tiene sed")
	if ficha and nutricion < ficha.nutricion_minima:
		sintomas.append("se ve flaca")
	if salud < MEDIO and not enfermo:
		sintomas.append("se ve débil")
	if bienestar < MEDIO and not enfermo:
		sintomas.append("anda inquieta")
	var texto := ""
	if sintomas.is_empty():
		var animo := "se ve %s y %s" % [palabra_salud(salud), palabra_bienestar(bienestar)]
		if nutricion < ALTO:
			if lactante:
				animo += "; si a su madre le alcanzara la comida, crecería mejor"
			elif es_cria(ficha):
				animo += "; con mejor ración crecería mejor"
			else:
				animo += "; con mejor ración rendiría más"
		texto = "%s %s." % [nombre, animo]
	else:
		texto = "%s %s." % [nombre, ", ".join(sintomas)]
		if enfermo:
			texto += " Necesita comida, agua y unos días de cuidado."
	return texto + _texto_prenez(ficha)


## "Está preñada: le faltan 12 días para el parto." (vacío si no está preñada).
func _texto_prenez(ficha: RazaData) -> String:
	if not esta_prenada() or ficha == null or ficha.dias_gestacion <= 0:
		return ""
	var faltan := dias_para_parto(ficha)
	if faltan == 0:
		return " Ya cumplió el tiempo de preñez: el parto puede venir cualquier día."
	if faltan == 1:
		return " Está preñada: le falta 1 día para el parto."
	return " Está preñada: le faltan %d días para el parto." % faltan


## Para el guardado: solo tipos de JSON.
func guardar() -> Dictionary:
	return {
		"id": id, "nombre": nombre, "especie": String(especie), "raza": String(raza),
		"edad_dias": edad_dias, "salud": salud, "bienestar": bienestar, "nutricion": nutricion,
		"enfermo": enfermo, "enfermedad": String(enfermedad), "comio_hoy": comio_hoy,
		"bebio_hoy": bebio_hoy, "dias_de_cuidado": dias_de_cuidado, "produjo": produjo,
		"dias_prenez": dias_prenez, "registro": registro.duplicate(true),
		"por_temporada": por_temporada.duplicate(),
		"madre": madre, "tomo_calostro": tomo_calostro,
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
	enfermedad = StringName(datos.get("enfermedad", "")) if enfermo else &""
	comio_hoy = bool(datos.get("comio_hoy", true))
	bebio_hoy = bool(datos.get("bebio_hoy", true))
	dias_de_cuidado = int(datos.get("dias_de_cuidado", 0))
	produjo = int(datos.get("produjo", 0))
	dias_prenez = maxi(-1, int(datos.get("dias_prenez", -1)))
	# El registro llegó después: las partidas viejas empiezan con la libreta en blanco.
	registro.clear()
	for d: Variant in datos.get("registro", []):
		if d is Dictionary:
			registro.append({
				"dia": int(d.get("dia", 0)), "produjo": int(d.get("produjo", 0)),
				"calidad": String(d.get("calidad", "")), "comio": bool(d.get("comio", true)),
				"bebio": bool(d.get("bebio", true)), "enfermo": bool(d.get("enfermo", false)),
			})
	while registro.size() > NOCHES_REGISTRO:
		registro.pop_front()
	por_temporada.clear()
	var totales: Variant = datos.get("por_temporada", {})
	if totales is Dictionary:
		for clave in totales:
			por_temporada[String(clave)] = int(totales[clave])
	madre = String(datos.get("madre", ""))
	tomo_calostro = bool(datos.get("tomo_calostro", true))
