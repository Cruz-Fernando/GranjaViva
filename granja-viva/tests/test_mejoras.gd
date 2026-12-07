extends GutTest
## Pruebas de las mejoras de animales: nidal, comedero de tolva y kit de flotador
## (docs/diseno/mejoras/).

const CONCENTRADO := preload("res://data/items/concentrado.tres")
const CRIOLLA := preload("res://data/breeds/gallina_criolla.tres")
const BLANCO := preload("res://data/breeds/blanco_orejinegro.tres")
const GALLINERO := preload("res://data/instalaciones/gallinero.tres")
const CORRAL := preload("res://data/instalaciones/corral.tres")

var gallinero: GallineroSim


func before_each() -> void:
	gallinero = GallineroSim.new(GALLINERO, func(id: StringName) -> RazaData: return CRIOLLA if id == CRIOLLA.id else null)
	gallinero.azar.seed = 7


func _mejora(id: StringName) -> MejoraData:
	return MejoraData.por_id(id)


func _poner_gallinas(cuantas: int) -> void:
	for i in cuantas:
		var gallina := AnimalSim.new()
		gallina.id = "gallina_%d" % (i + 1)
		gallina.nombre = "Pinta %d" % i
		gallina.especie = &"gallina"
		gallina.raza = CRIOLLA.id
		gallina.edad_dias = CRIOLLA.edad_produccion_dias
		gallinero.agregar(gallina)


# --- Las fichas

func test_las_tres_mejoras_existen_con_su_objeto() -> void:
	for id in [&"nidal", &"comedero_tolva", &"kit_flotador"]:
		var ficha := _mejora(id)
		assert_not_null(ficha, "falta data/mejoras/%s.tres" % id)
		var objeto: ItemData = load("res://data/items/%s.tres" % id)
		assert_eq(objeto.mejora, ficha, "el objeto %s trae su mejora" % id)
	assert_eq(load("res://data/items/comedero_tolva.tres").precio_compra, 300)
	assert_eq(load("res://data/items/kit_flotador.tres").precio_compra, 400)


func test_el_nidal_se_fabrica_con_lena_y_fique_desde_la_primera_gallina() -> void:
	var receta: RecetaData = load("res://data/recetas/nidal.tres")
	assert_eq(receta.resultado, &"nidal")
	assert_eq(receta.ingredientes, {&"lena": 3, &"fibra": 4})
	assert_false(receta.disponible({}), "sin gallinas no se ve")
	assert_true(receta.disponible({"primera_gallina": true}))


func test_la_tolva_se_vende_desde_la_primera_gallina_y_el_flotador_siempre() -> void:
	assert_false(load("res://data/items/comedero_tolva.tres").disponible({}))
	assert_true(load("res://data/items/comedero_tolva.tres").disponible({"primera_gallina": true}))
	assert_true(load("res://data/items/kit_flotador.tres").disponible({}))


# --- Poner mejoras

func test_va_una_de_cada_una_y_solo_donde_sirve() -> void:
	assert_true(gallinero.poner_mejora(_mejora(&"nidal")))
	assert_false(gallinero.poner_mejora(_mejora(&"nidal")), "un nidal por gallinero")
	assert_true(gallinero.tiene(&"nidal"))
	var corral := CorralSim.new(CORRAL)
	assert_false(corral.poner_mejora(_mejora(&"comedero_tolva")), "Lucero no tiene tolva")
	assert_false(corral.poner_mejora(_mejora(&"nidal")))
	assert_true(corral.poner_mejora(_mejora(&"kit_flotador")), "el flotador sirve en el corral")


# --- Tolva

func test_sin_tolva_caben_5_y_con_tolva_20() -> void:
	assert_eq(gallinero.echar_alimento(CONCENTRADO, 30), 5)
	gallinero.poner_mejora(_mejora(&"comedero_tolva"))
	assert_almost_eq(gallinero.capacidad_comedero(), 20.0, 0.001)
	assert_eq(gallinero.echar_alimento(CONCENTRADO, 30), 15)


# --- Flotador

func test_sin_flotador_pasan_sed() -> void:
	_poner_gallinas(2)
	gallinero.echar_alimento(CONCENTRADO, 5)
	gallinero.nuevo_dia()
	assert_false(gallinero.gallinas[0].bebio_hoy)


func test_con_flotador_beben_aunque_el_bebedero_este_vacio() -> void:
	_poner_gallinas(2)
	gallinero.poner_mejora(_mejora(&"kit_flotador"))
	gallinero.echar_alimento(CONCENTRADO, 5)
	gallinero.nuevo_dia()
	assert_true(gallinero.gallinas[0].bebio_hoy)
	assert_gt(gallinero.agua, 0.0, "amanece con agua")


func test_el_flotador_llena_el_bebedero_de_lucero() -> void:
	var corral := CorralSim.new(CORRAL, func(id: StringName) -> RazaData: return BLANCO if id == BLANCO.id else null)
	var lucero := AnimalSim.new()
	lucero.id = "vaca_1"
	lucero.especie = &"vaca"
	lucero.raza = BLANCO.id
	lucero.edad_dias = BLANCO.edad_produccion_dias
	corral.agregar(lucero)
	corral.poner_mejora(_mejora(&"kit_flotador"))
	corral.nuevo_dia()
	assert_true(lucero.bebio_hoy)


# --- Nidal

func test_sin_nidal_los_huevos_se_pierden_la_noche_siguiente() -> void:
	gallinero.huevos = 3
	gallinero.nuevo_dia()
	assert_eq(gallinero.huevos_perdidos, 3)


func test_con_nidal_los_huevos_aguantan_dos_noches() -> void:
	gallinero.poner_mejora(_mejora(&"nidal"))
	gallinero.huevos = 3
	gallinero.nuevo_dia()
	assert_eq(gallinero.huevos_perdidos, 0, "la primera noche no se pierde ninguno")
	assert_eq(gallinero.huevos, 3)
	gallinero.nuevo_dia()
	assert_eq(gallinero.huevos_perdidos, 3, "la segunda noche sí")
	assert_eq(gallinero.huevos, 0)


func test_recoger_huevos_de_una_vez_empieza_por_los_viejos() -> void:
	gallinero.poner_mejora(_mejora(&"nidal"))
	_poner_gallinas(8)
	gallinero.huevos = 2
	gallinero.echar_alimento(CONCENTRADO, 5)
	gallinero.llenar_bebedero()
	gallinero.nuevo_dia()
	var nuevos := gallinero.huevos - 2
	assert_gt(nuevos, 0, "pusieron anoche")
	assert_eq(gallinero.recoger_huevos(2), 2, "recoge los 2 viejos")
	assert_eq(gallinero.huevos, nuevos, "quedan los de anoche")
	gallinero.nuevo_dia()
	assert_eq(gallinero.huevos_perdidos, 0, "los de anoche aguantan otra noche")
	gallinero.nuevo_dia()
	assert_eq(gallinero.huevos_perdidos, nuevos, "a la segunda noche se pierden")


func test_el_nidal_sube_el_bienestar_de_las_gallinas_bien_cuidadas() -> void:
	_poner_gallinas(1)
	var otra := GallineroSim.new(GALLINERO, func(id: StringName) -> RazaData: return CRIOLLA if id == CRIOLLA.id else null)
	var gallina := AnimalSim.new()
	gallina.id = "gallina_1"
	gallina.especie = &"gallina"
	gallina.raza = CRIOLLA.id
	gallina.edad_dias = CRIOLLA.edad_produccion_dias
	otra.agregar(gallina)
	gallinero.poner_mejora(_mejora(&"nidal"))
	for g: GallineroSim in [gallinero, otra]:
		g.gallinas[0].bienestar = 0.5
		g.echar_alimento(CONCENTRADO, 1)
		g.llenar_bebedero()
		g.nuevo_dia()
	assert_almost_eq(gallinero.gallinas[0].bienestar - otra.gallinas[0].bienestar, 0.02, 0.0001)


# --- Guardado

func test_las_mejoras_y_los_huevos_de_cada_noche_se_guardan() -> void:
	gallinero.poner_mejora(_mejora(&"nidal"))
	gallinero.poner_mejora(_mejora(&"comedero_tolva"))
	gallinero.huevos = 3
	gallinero.nuevo_dia()
	var otro := GallineroSim.new(GALLINERO)
	otro.cargar(JSON.parse_string(JSON.stringify(gallinero.guardar())))
	assert_true(otro.tiene(&"nidal") and otro.tiene(&"comedero_tolva"))
	assert_almost_eq(otro.capacidad_comedero(), 20.0, 0.001)
	otro.nuevo_dia()
	assert_eq(otro.huevos_perdidos, 3, "los huevos de antenoche siguen siendo de antenoche")


func test_una_partida_vieja_carga_sin_mejoras() -> void:
	var otro := GallineroSim.new(GALLINERO)
	otro.cargar({"gallinas": [], "huevos": 4})
	assert_true(otro.mejoras.is_empty())
	assert_eq(otro.huevos, 4)
	otro.nuevo_dia()
	assert_eq(otro.huevos_perdidos, 4)
