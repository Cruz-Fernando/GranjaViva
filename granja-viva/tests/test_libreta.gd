extends GutTest
## Pruebas de la libreta de campo: el registro por noche de cada animal, los
## regalos descubiertos de los vecinos y las cuentas de LibretaSim.

const PASTO := preload("res://data/items/pasto_corte.tres")
const MAIZ := preload("res://data/items/maiz.tres")
const ORE := preload("res://data/breeds/blanco_orejinegro.tres")
const GALLINA := preload("res://data/breeds/gallina_criolla.tres")
const FRIJOL := preload("res://data/crops/frijol.tres")


func _animal(nombre := "Pinta") -> AnimalSim:
	var animal := AnimalSim.new()
	animal.nombre = nombre
	animal.especie = &"gallina"
	animal.raza = GALLINA.id
	animal.edad_dias = GALLINA.edad_produccion_dias
	return animal


# --- Registro por noche ---

func test_el_registro_guarda_28_noches_y_borra_lo_viejo() -> void:
	var animal := _animal()
	for dia in range(1, 41):
		animal.produjo = dia % 2
		animal.anotar_noche(dia)
	assert_eq(animal.registro.size(), AnimalSim.NOCHES_REGISTRO)
	assert_eq(int(animal.registro[0]["dia"]), 13, "las 12 noches más viejas se borraron")
	assert_eq(int(animal.registro[-1]["dia"]), 40)


func test_cada_noche_anota_lo_que_produjo_comio_y_bebio() -> void:
	var animal := _animal()
	animal.produjo = 3
	animal.comio_hoy = false
	animal.anotar_noche(5, "buena")
	var noche: Dictionary = animal.registro[0]
	assert_eq(noche["produjo"], 3)
	assert_eq(noche["calidad"], "buena")
	assert_false(noche["comio"])
	assert_true(noche["bebio"])
	assert_false(noche["enfermo"])


func test_el_total_por_temporada_no_se_borra_con_el_registro() -> void:
	var animal := _animal()
	animal.produjo = 1
	for dia in range(1, 31):
		animal.anotar_noche(dia)
	assert_eq(animal.por_temporada.get("0"), 28, "la primera temporada son los días 1 a 28")
	assert_eq(animal.por_temporada.get("1"), 2)


func test_ultimas_noches() -> void:
	var animal := _animal()
	for dia in range(1, 6):
		animal.anotar_noche(dia)
	var ultimas := animal.ultimas_noches(3)
	assert_eq(ultimas.size(), 3)
	assert_eq(int(ultimas[0]["dia"]), 3)
	assert_eq(animal.ultimas_noches(14).size(), 5, "si no hay tantas, da las que hay")


func test_el_registro_se_guarda_y_se_carga() -> void:
	var animal := _animal()
	animal.produjo = 2
	animal.anotar_noche(7, "excelente")
	# Pasa por JSON como en el guardado de verdad: los números vuelven decimales.
	var copia := AnimalSim.desde(JSON.parse_string(JSON.stringify(animal.guardar())))
	assert_eq(copia.registro.size(), 1)
	assert_eq(copia.registro[0]["dia"], 7)
	assert_typeof(copia.registro[0]["dia"], TYPE_INT)
	assert_eq(copia.registro[0]["calidad"], "excelente")
	assert_eq(copia.por_temporada, {"0": 2})


func test_un_animal_de_una_partida_vieja_carga_sin_registro() -> void:
	var viejo := _animal().guardar()
	viejo.erase("registro")
	viejo.erase("por_temporada")
	var animal := AnimalSim.desde(viejo)
	assert_eq(animal.registro.size(), 0)
	assert_eq(animal.por_temporada, {})


func test_la_condicion_corporal_provisional() -> void:
	var animal := _animal()
	animal.nutricion = 1.0
	assert_eq(animal.condicion_corporal(), 3.5)
	animal.nutricion = 0.72
	assert_eq(animal.condicion_corporal(), 2.75, "en pasos de 0,25")
	animal.nutricion = 0.0
	assert_eq(animal.condicion_corporal(), 1.0)


func test_animales_anota_la_noche_de_todos_con_la_calidad_de_la_leche() -> void:
	var animales := AnimalesSim.new()
	animales.azar.seed = 1
	var lucero := animales.recibir(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero"})
	var pinta := animales.recibir(&"gallina")
	animales.corral.echar_alimento(PASTO, 50)
	animales.corral.llenar_bebedero()
	animales.gallinero.echar_alimento(MAIZ, 10)
	animales.gallinero.llenar_bebedero()
	animales.nuevo_dia()
	animales.anotar_noche(9)
	assert_eq(lucero.registro.size(), 1)
	assert_eq(int(lucero.registro[0]["dia"]), 9)
	assert_eq(lucero.registro[0]["produjo"], animales.corral.leche)
	assert_eq(lucero.registro[0]["calidad"], String(animales.corral.calidad))
	assert_eq(pinta.registro.size(), 1)
	assert_eq(pinta.registro[0]["calidad"], "", "los huevos no tienen calidad todavía")
	assert_eq(animales.todos(), [lucero, pinta] as Array[AnimalSim], "Lucero primero")
	assert_eq(animales.instalacion_del_animal(pinta), animales.gallinero)


# --- Regalos descubiertos ---

func test_regalar_descubre_la_categoria() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 80, 70)
	rel.regalar(&"ines", &"hierbabuena", "ama")
	rel.nuevo_dia()
	rel.regalar(&"ines", &"piedra", "neutro")
	var grupos := rel.descubiertos(&"ines")
	assert_eq(grupos["ama"], [&"hierbabuena"])
	assert_eq(grupos["neutro"], [&"piedra"])
	assert_eq(grupos["odia"], [], "siempre trae las cinco categorías")


func test_los_descubiertos_no_se_borran_con_la_temporada() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 80, 70)
	rel.regalar(&"ines", &"huevo", "gusta")
	rel.nueva_temporada()
	assert_eq(rel.descubiertos(&"ines")["gusta"], [&"huevo"])


func test_un_regalo_rechazado_no_descubre_nada() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 80, 70)
	rel.regalar(&"ines", &"huevo", "gusta")
	rel.regalar(&"ines", &"piedra", "odia")
	assert_eq(rel.descubiertos(&"ines")["odia"], [], "ya había recibido uno hoy")


func test_los_descubiertos_se_guardan_y_las_partidas_viejas_cargan_sin_ellos() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 80, 70)
	rel.regalar(&"ines", &"hierbabuena", "ama")
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(rel.guardar()))
	var otra := RelacionesSim.new()
	otra.agregar(&"ines", 0, 0)
	otra.cargar(guardado)
	assert_eq(otra.descubiertos(&"ines")["ama"], [&"hierbabuena"])

	guardado["gente"]["ines"].erase("descubiertos")
	var vieja := RelacionesSim.new()
	vieja.agregar(&"ines", 0, 0)
	vieja.cargar(guardado)
	assert_eq(vieja.relacion(&"ines").descubiertos, {})


func test_vecinos_conocidos() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 80, 70)
	rel.agregar(&"julian", 0, 10)
	rel.agregar(&"lucia", 0, 10)
	rel.relacion(&"ines").ultimas_lineas.append("ines_saludo_1")
	rel.regalar(&"lucia", &"guayaba", "gusta")
	assert_eq(LibretaSim.vecinos_conocidos(rel, ["ines", "julian", "lucia"]), ["ines", "lucia"])


# --- Cuentas de la libreta ---

func test_estado_del_animal() -> void:
	var animal := _animal()
	assert_eq(LibretaSim.estado(animal, GALLINA), LibretaSim.BIEN)
	animal.bebio_hoy = false
	assert_eq(LibretaSim.estado(animal, GALLINA), LibretaSim.ATENCION)
	animal.enfermar()
	assert_eq(LibretaSim.estado(animal, GALLINA), LibretaSim.ENFERMA)


func test_atencion_dice_quien_necesita_algo() -> void:
	var pinta := _animal("Pinta")
	var copetona := _animal("Copetona")
	copetona.comio_hoy = false
	var buscar := func(_id: StringName) -> RazaData: return GALLINA
	assert_eq(LibretaSim.atencion([pinta, copetona], buscar), "Copetona no comió")
	assert_eq(LibretaSim.atencion([pinta], buscar), "")


func test_nivel_de_la_racion() -> void:
	assert_eq(LibretaSim.nivel_racion(0.05, 0.16), "falta")
	assert_eq(LibretaSim.nivel_racion(0.16, 0.16), "en su punto")
	assert_eq(LibretaSim.nivel_racion(0.4, 0.16), "sobra")
	assert_eq(LibretaSim.nivel_racion(1.0, 0.0), "", "si la raza no lo pide, no sale")


func test_texto_de_la_racion_con_el_comedero() -> void:
	var gallinero := GallineroSim.new(load("res://data/instalaciones/gallinero.tres"))
	assert_eq(LibretaSim.texto_racion(gallinero, GALLINA), "Comedero vacío")
	gallinero.echar_alimento(MAIZ, 2)
	var texto := LibretaSim.texto_racion(gallinero, GALLINA)
	assert_string_contains(texto, "E ")
	assert_string_contains(texto, "P ")
	assert_false(texto.contains("F "), "la gallina no exige fibra")


func test_textos_de_edad_potencial_y_decimales() -> void:
	assert_eq(LibretaSim.texto_edad(1460), "4 años")
	assert_eq(LibretaSim.texto_edad(240), "8 meses")
	assert_eq(LibretaSim.texto_edad(12), "12 días")
	assert_eq(LibretaSim.texto_potencial(ORE), "5 L en un día perfecto")
	assert_eq(LibretaSim.texto_potencial(GALLINA), "1 huevo cada 2 días")
	assert_eq(LibretaSim.decimal(2.64), "2,6")
	assert_eq(LibretaSim.decimal(0.72, 2), "0,72")
	assert_eq(LibretaSim.decimal(5.0), "5")


func test_texto_de_la_produccion_de_hoy() -> void:
	var lucero := AnimalSim.new()
	lucero.raza = ORE.id
	lucero.edad_dias = ORE.edad_produccion_dias
	assert_eq(LibretaSim.texto_produccion(lucero, ORE), "Hoy ≈ 5 L · excelente")
	lucero.nutricion = 0.5
	assert_string_starts_with(LibretaSim.texto_produccion(lucero, ORE), "Hoy ≈ 2,5 L")
	lucero.enfermar()
	assert_eq(LibretaSim.texto_produccion(lucero, ORE), "Hoy no produce")


func test_resumen_del_registro() -> void:
	var registro := [
		{"dia": 1, "produjo": 4, "calidad": "excelente", "comio": true, "bebio": true},
		{"dia": 2, "produjo": 2, "calidad": "buena", "comio": false, "bebio": true},
	]
	var resumen := LibretaSim.resumen(registro)
	assert_eq(resumen["total"], 6)
	assert_eq(resumen["promedio"], 3.0)
	assert_eq(resumen["excelentes"], 1)
	assert_eq(resumen["sin_comer"], 1)
	assert_eq(LibretaSim.resumen([])["promedio"], 0.0)


func test_huevos_por_noche_del_gallinero() -> void:
	var pinta := _animal("Pinta")
	var copetona := _animal("Copetona")
	pinta.produjo = 1
	pinta.anotar_noche(9)
	pinta.anotar_noche(10)
	copetona.produjo = 1
	copetona.anotar_noche(10)
	assert_eq(LibretaSim.por_noche([pinta, copetona], 10, 3), [0, 1, 2] as Array[int])


func test_lo_sembrado_por_cultivo() -> void:
	var cultivos := CultivosSim.new()
	for x in 3:
		cultivos.arar(Vector2i(x, 0))
	cultivos.arar(Vector2i(0, 1))
	cultivos.sembrar(Vector2i(0, 0), FRIJOL)
	cultivos.sembrar(Vector2i(1, 0), FRIJOL)
	cultivos.regar(Vector2i(0, 0))
	cultivos.parcela(Vector2i(1, 0)).dias = FRIJOL.dias_a_cosecha
	var filas := LibretaSim.sembrado(cultivos)
	assert_eq(filas.size(), 1)
	assert_eq(filas[0]["casillas"], 2)
	assert_eq(filas[0]["listas"], 1)
	assert_eq(filas[0]["regadas"], 1)
	assert_eq(filas[0]["proxima"], 0)
	assert_eq(LibretaSim.casillas_vacias(cultivos), 2)
	assert_string_contains(LibretaSim.saber_de(FRIJOL), FRIJOL.nombre)


func test_la_fertilidad_de_la_huerta_por_banda() -> void:
	var cultivos := CultivosSim.new()
	assert_eq(LibretaSim.texto_fertilidad(LibretaSim.fertilidad_huerta(cultivos)), "")
	for x in 4:
		cultivos.arar(Vector2i(x, 0))
	cultivos.parcela(Vector2i(0, 0)).fertilidad = 90
	cultivos.parcela(Vector2i(1, 0)).fertilidad = 30
	cultivos.parcela(Vector2i(2, 0)).fertilidad = 5
	var cuantas := LibretaSim.fertilidad_huerta(cultivos)
	assert_eq(cuantas, [1, 1, 1, 1] as Array[int])
	assert_eq(LibretaSim.texto_fertilidad(cuantas), "Tierra: 1 rica · 1 buena · 1 cansada · 1 agotada")


func test_notas_que_se_abren_con_banderas() -> void:
	var notas := [
		{"id": "chorrita", "titulo": "La Chorrita", "texto": "...", "requiere_bandera": "chorritas_vistas"},
		{"id": "agua", "titulo": "El agua", "texto": "..."},
		"mal escrita",
	]
	assert_eq(LibretaSim.notas_visibles(notas, {}).size(), 1)
	assert_eq(LibretaSim.notas_visibles(notas, {"chorritas_vistas": true}).size(), 2)
	assert_eq(LibretaSim.cargar_notas("res://no_existe.json"), [])


func test_las_notas_nuevas_suenan_una_vez() -> void:
	var banderas := {}
	var nota := {"id": "agua", "titulo": "El agua", "texto": "..."}
	assert_true(LibretaSim.es_nueva(nota, banderas))
	assert_true(LibretaSim.leer(nota, banderas), "la primera vez es nueva")
	assert_false(LibretaSim.es_nueva(nota, banderas))
	assert_false(LibretaSim.leer(nota, banderas), "la segunda ya no")
	assert_true(banderas.has("nota_leida_agua"))


func test_los_retratos_de_los_animales_y_los_vecinos() -> void:
	var gallina := _animal()
	gallina.id = "gallina_3"
	var pelaje := LibretaSim.retrato_animal(gallina)
	assert_eq(pelaje, LibretaSim.PELAJES_GALLINA[posmod(hash("gallina_3"), 3)], "el mismo color que en el mapa")
	assert_ne(LibretaSim.ruta_retrato(pelaje), "")
	var vaca := AnimalSim.new()
	vaca.especie = &"vaca"
	assert_eq(LibretaSim.retrato_animal(vaca), "lucero")
	assert_ne(LibretaSim.ruta_retrato("lucero"), "")
	for id in ["aurelio", "ines", "ruperta", "yeison"]:
		assert_ne(LibretaSim.ruta_retrato(id), "", "retrato de " + id)
	assert_eq(LibretaSim.ruta_retrato("nadie"), "")
	assert_eq(LibretaSim.ruta_retrato(""), "")


# --- La cría (Aurora) y las palabras de salud y bienestar ---

func _aurora(dias := 3) -> AnimalSim:
	var cria := AnimalSim.new()
	cria.nombre = "Aurora"
	cria.especie = &"vaca"
	cria.raza = ORE.id
	cria.madre = "vaca_1"
	cria.edad_dias = dias
	return cria


func test_la_cria_es_cria_hasta_la_edad_de_producir() -> void:
	var aurora := _aurora()
	assert_true(aurora.es_cria(ORE))
	aurora.edad_dias = ORE.edad_produccion_dias
	assert_false(aurora.es_cria(ORE))
	var lucero := AnimalSim.new()
	lucero.edad_dias = 10
	assert_false(lucero.es_cria(ORE), "una vaca que llegó comprada o regalada no es cría")


func test_dias_de_lactancia_que_le_quedan() -> void:
	assert_eq(_aurora(0).dias_de_lactancia(ORE), ORE.dias_lactancia)
	assert_eq(_aurora(10).dias_de_lactancia(ORE), ORE.dias_lactancia - 10)
	assert_eq(_aurora(ORE.dias_lactancia + 3).dias_de_lactancia(ORE), 0)


func test_lineas_de_la_ficha_de_la_cria() -> void:
	var aurora := _aurora(3)
	var lineas := LibretaSim.lineas_cria(aurora, ORE, "Lucero")
	assert_eq(lineas[0], "Hija de Lucero · 3 días de vida")
	assert_eq(lineas[1], "Tomó el calostro")
	assert_eq(lineas[2], "Toma leche de Lucero: le quedan %d días" % (ORE.dias_lactancia - 3))
	assert_string_contains(lineas[3], "Dará leche en unos")
	aurora.tomo_calostro = false
	aurora.edad_dias = 0
	lineas = LibretaSim.lineas_cria(aurora, ORE, "Lucero")
	assert_eq(lineas[0], "Hija de Lucero · Nació anoche")
	assert_eq(lineas[1], "No tomó el calostro")
	aurora.edad_dias = ORE.dias_lactancia
	assert_eq(LibretaSim.lineas_cria(aurora, ORE, "")[2], "Ya no toma leche: come del pesebre")


func test_sana_y_contenta_solo_con_valores_altos() -> void:
	var aurora := _aurora()
	assert_string_contains(aurora.descripcion(ORE), "sana y contenta")
	# Lo que encontró el tester: bienestar 0,5 y decía "sana y contenta".
	aurora.bienestar = 0.5
	var texto := aurora.descripcion(ORE)
	assert_false(texto.contains("contenta"), texto)
	assert_string_contains(texto, "un poco intranquila")
	aurora.bienestar = 0.4
	assert_string_contains(aurora.descripcion(ORE), "anda inquieta")
	aurora.bienestar = 1.0
	aurora.salud = 0.6
	assert_string_contains(aurora.descripcion(ORE), "algo decaída")
	aurora.salud = 0.45
	assert_string_contains(aurora.descripcion(ORE), "se ve débil")


func test_palabras_de_salud_y_bienestar() -> void:
	assert_eq(AnimalSim.palabra_salud(0.9), "sana")
	assert_eq(AnimalSim.palabra_salud(0.6), "algo decaída")
	assert_eq(AnimalSim.palabra_salud(0.2), "débil")
	assert_eq(AnimalSim.palabra_bienestar(0.8), "contenta")
	assert_eq(AnimalSim.palabra_bienestar(0.5), "un poco intranquila")
	assert_eq(AnimalSim.palabra_bienestar(0.1), "inquieta")
	assert_eq(LibretaSim.texto_salud_bienestar(_aurora()), "Salud: sana · Bienestar: contenta")


func test_a_la_cria_que_lacta_le_falta_leche_no_tiene_hambre_ni_sed() -> void:
	var aurora := _aurora()
	aurora.comio_hoy = false
	aurora.bebio_hoy = false
	var texto := aurora.descripcion(ORE)
	assert_string_contains(texto, "le faltó leche")
	assert_false(texto.contains("sed"), texto)
	assert_eq(LibretaSim.atencion([aurora], func(_id: StringName) -> RazaData: return ORE), "a Aurora le faltó leche")
	aurora.comio_hoy = true
	assert_eq(LibretaSim.estado(aurora, ORE), LibretaSim.BIEN, "no beber del bebedero no la pone en atención")
	aurora.nutricion = 0.7
	assert_string_contains(aurora.descripcion(ORE), "si a su madre le alcanzara la comida")


func test_la_adulta_con_poca_racion_rendiria_mas() -> void:
	var pinta := _animal()
	pinta.nutricion = 0.7
	assert_string_contains(pinta.descripcion(GALLINA), "sana y contenta; con mejor ración rendiría más")
