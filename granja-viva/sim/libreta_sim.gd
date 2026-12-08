class_name LibretaSim
extends RefCounted
## Las cuentas y los textos de la libreta de campo, sin escenas para poder
## probarlos: el estado de cada animal, la ración frente a lo que pide la raza,
## el resumen del registro por noche, lo sembrado en la huerta y las notas de la
## abuela. La pantalla (scenes/ui/libreta.gd) solo dibuja lo que sale de aquí.
##
## Ficha de diseño: docs/diseno/objetos/libreta_de_campo.md.

## Notas de la abuela: {"notas": [{"id", "titulo", "texto", "requiere_bandera"}]}.
## Las escriben los guionistas; si el archivo no existe, la pestaña sale vacía.
const ARCHIVO_NOTAS := "res://data/libreta/notas_abuela.json"

## Los estados de un animal en la lista (el ícono de 8x8 que dibuja el artista).
const BIEN := "bien"
const ATENCION := "atencion"
const ENFERMA := "enferma"

## Por debajo de esta parte de lo requerido el nutriente "falta"; por encima de
## SOBRA, "sobra". Para validar con Diana.
const FALTA := 0.9
const SOBRA := 1.25


## Cómo está el animal para la lista: ENFERMA, ATENCION (no comió, no bebió, está
## flaco o inquieto) o BIEN.
static func estado(animal: AnimalSim, ficha: RazaData) -> String:
	if animal.enfermo:
		return ENFERMA
	# La cría que lacta no bebe del bebedero: solo cuenta si le faltó leche.
	var bebio := animal.bebio_hoy or animal.es_lactante(ficha)
	if not animal.comio_hoy or not bebio or animal.bienestar < AnimalSim.MEDIO or animal.salud < AnimalSim.MEDIO:
		return ATENCION
	if ficha and animal.nutricion < ficha.nutricion_minima:
		return ATENCION
	return BIEN


## La primera cosa que necesita atención entre [param animales], en una línea
## ("Copetona no comió"), o "" si todos están bien. [param buscar_raza] recibe un
## id de raza y devuelve su RazaData.
static func atencion(animales: Array, buscar_raza: Callable) -> String:
	for animal: AnimalSim in animales:
		var ficha: RazaData = buscar_raza.call(animal.raza)
		var lactante := animal.es_lactante(ficha)
		if animal.enfermo:
			return "%s está enferma" % animal.nombre
		if not animal.comio_hoy:
			return "a %s le faltó leche" % animal.nombre if lactante else "%s no comió" % animal.nombre
		if not animal.bebio_hoy and not lactante:
			return "%s no bebió" % animal.nombre
		if estado(animal, ficha) == ATENCION:
			return "%s no está bien" % animal.nombre
	return ""


## Cómo va un nutriente del comedero frente a lo que pide la raza: "falta",
## "en su punto" o "sobra". "" si la raza no lo exige.
static func nivel_racion(hay: float, requerida: float) -> String:
	if requerida <= 0.0:
		return ""
	var parte := hay / requerida
	if parte < FALTA:
		return "falta"
	if parte > SOBRA:
		return "sobra"
	return "en su punto"


## "E en su punto · P falta · F en su punto" con lo que hay en el comedero.
## Los nutrientes que la raza no pide no salen. "Comedero vacío" si no hay nada.
static func texto_racion(lugar: InstalacionSim, ficha: RazaData) -> String:
	if lugar == null or ficha == null:
		return ""
	if lugar.alimento <= 0.0:
		return "Comedero vacío"
	var partes: PackedStringArray = []
	for par in [["E", lugar.energia, ficha.energia_requerida], ["P", lugar.proteina, ficha.proteina_requerida], ["F", lugar.fibra, ficha.fibra_requerida]]:
		var nivel := nivel_racion(par[1], par[2])
		if nivel != "":
			partes.append("%s %s" % [par[0], nivel])
	return " · ".join(partes) if not partes.is_empty() else "Cualquier ración le sirve"


## "4 años", "8 meses", "12 días" (la edad del animal en días).
static func texto_edad(dias: int) -> String:
	if dias >= 365:
		var anos := dias / 365
		return "1 año" if anos == 1 else "%d años" % anos
	if dias >= 60:
		return "%d meses" % (dias / 30)
	return "1 día" if dias == 1 else "%d días" % dias


## "Nació anoche", "1 día de vida", "12 días de vida", "3 meses de vida".
static func texto_vida(dias: int) -> String:
	return "Nació anoche" if dias <= 0 else "%s de vida" % texto_edad(dias)


## Las líneas de la ficha de una cría (AnimalSim.es_cria): de quién es hija,
## los días de vida, si tomó el calostro, la lactancia y cuándo empieza a producir.
## [param madre] es el nombre de la madre ("" si no se sabe).
static func lineas_cria(cria: AnimalSim, ficha: RazaData, madre: String) -> PackedStringArray:
	var lineas: PackedStringArray = []
	var de_quien := "su madre" if madre == "" else madre
	lineas.append(("Hija de %s · " % madre if madre != "" else "") + texto_vida(cria.edad_dias))
	lineas.append("Tomó el calostro" if cria.tomo_calostro else "No tomó el calostro")
	var quedan := cria.dias_de_lactancia(ficha)
	if quedan > 0:
		lineas.append("Toma leche de %s: le %s" % [de_quien, "queda 1 día" if quedan == 1 else "quedan %d días" % quedan])
	else:
		lineas.append("Ya no toma leche: come del pesebre")
	if ficha and ficha.edad_produccion_dias > cria.edad_dias and ficha.producto != &"":
		var nombre := "leche" if ficha.producto == &"leche" else "huevos" if ficha.producto == &"huevo" else String(ficha.producto)
		lineas.append("Dará %s en unos %s" % [nombre, texto_edad(ficha.edad_produccion_dias - cria.edad_dias)])
	return lineas


## "Salud: sana · Bienestar: un poco intranquila" (las palabras de AnimalSim).
static func texto_salud_bienestar(animal: AnimalSim) -> String:
	return "Salud: %s · Bienestar: %s" % [AnimalSim.palabra_salud(animal.salud), AnimalSim.palabra_bienestar(animal.bienestar)]


## La unidad de lo que produce: "L" para la leche, "huevos" para los huevos.
static func unidad(ficha: RazaData) -> String:
	if ficha == null:
		return ""
	match ficha.producto:
		&"leche":
			return "L"
		&"huevo":
			return "huevos"
	return String(ficha.producto)


## "5 L en un día perfecto" o "1 huevo cada 2 días": el potencial en palabras.
static func texto_potencial(ficha: RazaData) -> String:
	if ficha == null or ficha.potencial <= 0.0:
		return ""
	if ficha.potencial >= 1.0:
		return "%s %s en un día perfecto" % [decimal(ficha.potencial), unidad(ficha)]
	var cada := roundi(1.0 / ficha.potencial)
	var nombre := "huevo" if ficha.producto == &"huevo" else String(ficha.producto)
	return "1 %s cada %d días" % [nombre, cada] if cada > 1 else "1 %s al día" % nombre


## "Hoy ≈ 2,6 L · corriente": la multiplicación del diseño (Potencial × Nutrición
## × Salud × Bienestar). La calidad solo sale para la leche.
static func texto_produccion(animal: AnimalSim, ficha: RazaData) -> String:
	if ficha == null:
		return ""
	if not animal.puede_producir(ficha):
		if animal.edad_dias < ficha.edad_produccion_dias:
			return "Todavía no está en edad de producir"
		return "Hoy no produce"
	var texto := "Hoy ≈ %s %s" % [decimal(animal.produccion_esperada(ficha)), unidad(ficha)]
	if ficha.producto == &"leche":
		texto += " · %s" % ficha.calidad(animal.indice_calidad())
	return texto


## Resumen del registro de un animal: noches anotadas, total, promedio por noche,
## noches de calidad excelente y noches sin comer o sin beber.
static func resumen(registro: Array) -> Dictionary:
	var total := 0
	var excelentes := 0
	var sin_comer := 0
	var sin_beber := 0
	for noche: Dictionary in registro:
		total += int(noche.get("produjo", 0))
		if noche.get("calidad", "") == "excelente":
			excelentes += 1
		if not noche.get("comio", true):
			sin_comer += 1
		if not noche.get("bebio", true):
			sin_beber += 1
	var noches := registro.size()
	return {
		"noches": noches, "total": total, "promedio": float(total) / noches if noches > 0 else 0.0,
		"excelentes": excelentes, "sin_comer": sin_comer, "sin_beber": sin_beber,
	}


## Lo producido por todo el grupo en cada una de las últimas [param noches]
## noches hasta [param hoy] (dia_total de la última noche), de la más vieja a la
## más nueva. Sirve para la gráfica de huevos del gallinero.
static func por_noche(animales: Array, hoy: int, noches: int) -> Array[int]:
	var totales: Array[int] = []
	totales.resize(noches)
	totales.fill(0)
	for animal: AnimalSim in animales:
		for noche: Dictionary in animal.registro:
			var indice := noches - 1 - (hoy - int(noche.get("dia", 0)))
			if indice >= 0 and indice < noches:
				totales[indice] += int(noche.get("produjo", 0))
	return totales


## Lo sembrado en la huerta, una fila por cultivo y en orden de nombre:
## {"nombre", "casillas", "listas", "regadas", "proxima"} (días para la próxima
## cosecha, 0 si ya hay algo listo). Las casillas aradas sin sembrar las cuenta
## casillas_vacias().
static func sembrado(cultivos: CultivosSim) -> Array:
	var filas := {}
	for celda in cultivos.celdas():
		var p := cultivos.parcela(celda)
		if p.cultivo == null:
			continue
		var id := p.cultivo.id
		if not filas.has(id):
			filas[id] = {"nombre": p.cultivo.nombre, "casillas": 0, "listas": 0, "regadas": 0, "proxima": 999}
		var fila: Dictionary = filas[id]
		fila["casillas"] += 1
		if p.mojada:
			fila["regadas"] += 1
		var faltan := maxi(0, p.cultivo.dias_a_cosecha - p.dias)
		if faltan == 0:
			fila["listas"] += 1
		fila["proxima"] = mini(fila["proxima"], faltan)
	var lista := filas.values()
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["nombre"] < b["nombre"])
	return lista


## Casillas aradas sin nada sembrado.
static func casillas_vacias(cultivos: CultivosSim) -> int:
	var vacias := 0
	for celda in cultivos.celdas():
		if cultivos.parcela(celda).cultivo == null:
			vacias += 1
	return vacias


## Cuántas casillas aradas hay en cada banda de fertilidad, en el orden de
## SueloData.Banda: [agotada, cansada, normal, rica].
static func fertilidad_huerta(cultivos: CultivosSim) -> Array[int]:
	var cuantas: Array[int] = [0, 0, 0, 0]
	for celda in cultivos.celdas():
		cuantas[cultivos.banda(celda)] += 1
	return cuantas


## "Tierra: 3 rica · 5 buena · 2 cansada" (solo las bandas que tienen casillas,
## de la mejor a la peor). Vacío si no hay tierra arada.
static func texto_fertilidad(cuantas: Array[int]) -> String:
	var nombres := ["agotada", "cansada", "buena", "rica"]
	var partes: PackedStringArray = []
	for banda in range(cuantas.size() - 1, -1, -1):
		if cuantas[banda] > 0:
			partes.append("%d %s" % [cuantas[banda], nombres[banda]])
	return "Tierra: %s" % " · ".join(partes) if not partes.is_empty() else ""


## Lo que sabe Diana de un cultivo, en una o dos frases.
static func saber_de(cultivo: CultivoData) -> String:
	var texto := "%s: %d días regados hasta la cosecha, da %d." % [cultivo.nombre, cultivo.dias_a_cosecha, cultivo.cantidad_cosecha]
	if cultivo.rebrota_cada > 0:
		texto += " Rebrota: vuelve a dar cada %d días." % cultivo.rebrota_cada
	return texto


## Bandera que queda puesta cuando Diana lee una nota por primera vez (suena el lápiz).
const BANDERA_NOTA_LEIDA := "nota_leida_%s"
## Carpeta de los retratos de 16x16 (vecinos por su id, animales por su pelaje).
const CARPETA_RETRATOS := "res://assets/sprites/temporal/retratos/"
## Los pelajes de las gallinas, en el orden de las filas de gallinas.png.
const PELAJES_GALLINA: Array[String] = ["gallina_colorada", "gallina_negra", "gallina_blanca"]


## La nota todavía no se ha leído.
static func es_nueva(nota: Dictionary, banderas: Dictionary) -> bool:
	return not banderas.has(BANDERA_NOTA_LEIDA % String(nota.get("id", "")))


## La marca como leída. Devuelve true si era nueva.
static func leer(nota: Dictionary, banderas: Dictionary) -> bool:
	if not es_nueva(nota, banderas):
		return false
	banderas[BANDERA_NOTA_LEIDA % String(nota.get("id", ""))] = true
	return true


## El nombre del retrato de un animal: el pelaje de la gallina (el mismo que usa
## gallina.gd para su color), "lucero" para la vaca y el nombre de la cría si tiene retrato.
static func retrato_animal(animal: AnimalSim) -> String:
	if animal.especie == &"gallina":
		return PELAJES_GALLINA[posmod(hash(animal.id), PELAJES_GALLINA.size())]
	if animal.especie == &"vaca":
		# La cría tiene su retrato (aurora.png); si no existe, usa el de la madre.
		if animal.madre != "" and ruta_retrato(String(animal.nombre).to_lower()) != "":
			return String(animal.nombre).to_lower()
		return "lucero"
	return ""


## La ruta del retrato, o "" si no existe.
static func ruta_retrato(nombre: String) -> String:
	var ruta := CARPETA_RETRATOS + nombre + ".png"
	return ruta if nombre != "" and ResourceLoader.exists(ruta) else ""


## Las notas de la abuela que ya se abrieron con las banderas de la historia,
## en el orden del archivo. [param notas] es la lista "notas" de notas_abuela.json.
static func notas_visibles(notas: Array, banderas: Dictionary) -> Array:
	return notas.filter(func(nota: Variant) -> bool:
		if not nota is Dictionary:
			return false
		var bandera := String(nota.get("requiere_bandera", ""))
		return bandera == "" or banderas.has(bandera))


## Lee las notas de la abuela (lista vacía si el archivo no existe o está mal escrito).
static func cargar_notas(ruta := ARCHIVO_NOTAS) -> Array:
	if not FileAccess.file_exists(ruta):
		return []
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if datos is Dictionary and datos.get("notas") is Array:
		return datos["notas"]
	push_warning("Las notas de la libreta (%s) están mal escritas." % ruta)
	return []


## Los vecinos que Diana ya conoce: le han hablado, tuvieron una escena o les dio
## un regalo. En el orden de [param ids].
static func vecinos_conocidos(relaciones: RelacionesSim, ids: Array) -> Array:
	return ids.filter(func(id: Variant) -> bool:
		var r := relaciones.relacion(StringName(id))
		return r != null and (r.hablo_hoy or not r.ultimas_lineas.is_empty() \
			or not r.escenas_vistas.is_empty() or not r.descubiertos.is_empty()))


## Un número con coma decimal y un decimal como mucho: 2,6 · 5 · 0,72 con [param cifras].
static func decimal(valor: float, cifras := 1) -> String:
	var texto := String.num(snappedf(valor, pow(10.0, -cifras)), cifras)
	if texto.contains("."):
		texto = texto.rstrip("0").trim_suffix(".")
	return texto.replace(".", ",")
