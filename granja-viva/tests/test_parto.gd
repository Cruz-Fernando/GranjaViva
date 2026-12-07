extends GutTest
## Pruebas del parto de Lucero (docs/historia.md, Acto 1): nace la ternera Aurora,
## necesita calostro el primer día, lacta y el corral tiene sitio para las dos.

const PASTO := preload("res://data/items/pasto_corte.tres")

var animales: AnimalesSim
var lucero: AnimalSim


func before_each() -> void:
	animales = AnimalesSim.new()
	animales.azar.seed = 3
	lucero = animales.recibir(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 26})


## Una noche con el pesebre lleno y el bebedero lleno.
func _noche() -> void:
	var corral := animales.corral
	corral.echar_alimento(PASTO, 9)
	corral.llenar_bebedero()
	animales.nuevo_dia()


func _ficha() -> RazaData:
	return animales.raza(&"blanco_orejinegro")


func test_la_raza_tiene_los_numeros_del_parto() -> void:
	var ficha := _ficha()
	assert_eq(ficha.dias_gestacion, 28)
	assert_eq(ficha.nombres_crias[0], "Aurora")
	assert_gt(ficha.dias_lactancia, 0)
	assert_gt(ficha.salud_baja_sin_calostro, 0.0)


func test_cuando_cumple_la_gestacion_nace_aurora() -> void:
	watch_signals(animales)
	_noche()
	assert_eq(animales.corral.animales.size(), 1, "a los 27 días todavía no")
	_noche()
	assert_eq(animales.corral.animales.size(), 2, "a los 28 pare")
	var aurora: AnimalSim = animales.corral.crias()[0]
	assert_eq(aurora.nombre, "Aurora")
	assert_eq(aurora.madre, lucero.id)
	assert_eq(aurora.edad_dias, 0)
	assert_eq(aurora.raza, lucero.raza)
	assert_ne(aurora.id, lucero.id)
	assert_false(lucero.esta_prenada(), "Lucero ya no está preñada")
	assert_eq(animales.corral.vaca(), lucero, "la vaca del corral sigue siendo Lucero")
	assert_signal_emitted(animales, "nacio")


func test_el_corral_tiene_sitio_para_las_dos_pero_no_para_otra_vaca() -> void:
	_noche()
	_noche()
	assert_eq(animales.corral.animales.size(), 2)
	assert_false(animales.cabe(&"vaca"), "Aurora no ocupa el puesto de una adulta, pero Lucero sí")


func test_el_primer_dia_la_leche_es_calostro_para_aurora() -> void:
	_noche()
	_noche()
	var corral := animales.corral
	var aurora := corral.crias()[0]
	assert_true(corral.hay_calostro())
	assert_eq(corral.cria_sin_calostro(), aurora)
	assert_eq(corral.ordenar(), 0, "el calostro no se ordeña para la mochila")
	assert_true(corral.dar_calostro())
	assert_true(aurora.tomo_calostro)
	assert_false(corral.hay_leche(), "cuenta como el ordeño del día")
	_noche()
	assert_false(corral.calostro, "al otro día ya es leche")
	assert_almost_eq(aurora.salud, 1.0, 0.001, "con calostro amanece sana")
	assert_false(aurora.enfermo)


func test_sin_calostro_la_ternera_enferma() -> void:
	_noche()
	_noche()
	var aurora := animales.corral.crias()[0]
	_noche()
	assert_false(aurora.tomo_calostro)
	assert_true(aurora.enfermo, "sin calostro amanece débil y enferma")
	assert_true(animales.corral.cria_sin_calostro_anoche)
	for i in 6:
		_noche()
		animales.corral.ordenar()
	assert_false(aurora.enfermo, "con cuidado se recupera: los animales no mueren")


func test_la_ternera_lacta_no_come_del_pesebre_y_se_toma_parte_de_la_leche() -> void:
	_noche()
	_noche()
	var corral := animales.corral
	corral.dar_calostro()
	var aurora := corral.crias()[0]
	assert_true(aurora.es_lactante(_ficha()))
	assert_false(corral.come_del_comedero(aurora, _ficha()))
	corral.echar_alimento(PASTO, 9)
	corral.llenar_bebedero()
	var antes := corral.alimento
	animales.nuevo_dia()
	assert_true(lucero.comio_hoy and aurora.comio_hoy)
	assert_almost_eq(antes - corral.alimento, _ficha().consumo_diario, 0.001, "del pesebre solo come Lucero")
	assert_eq(aurora.produjo, 0, "la ternera no da leche")
	assert_lte(corral.leche, int(ceil(_ficha().potencial)) - _ficha().leche_para_cria, "Aurora se toma su litro")


func test_la_ternera_se_guarda_y_se_carga() -> void:
	_noche()
	_noche()
	var datos: Dictionary = JSON.parse_string(JSON.stringify(animales.guardar()))
	var otro := AnimalesSim.new()
	otro.cargar(datos)
	assert_eq(otro.corral.animales.size(), 2)
	var aurora := otro.corral.crias()[0]
	assert_eq(aurora.nombre, "Aurora")
	assert_eq(aurora.madre, lucero.id)
	assert_false(aurora.tomo_calostro)
	assert_true(otro.corral.hay_calostro(), "el calostro también se guarda")
	assert_eq(otro.corral.vaca().nombre, "Lucero")


func test_una_partida_vieja_carga_sin_crias_y_con_lucero_a_punto() -> void:
	var otro := AnimalesSim.new()
	otro.cargar({"corral": {"vacas": [{"id": "vaca_1", "nombre": "Lucero", "especie": "vaca", "raza": "blanco_orejinegro", "edad_dias": 900, "dias_prenez": 28}]}})
	assert_true(otro.corral.crias().is_empty())
	assert_true(otro.corral.vaca().tomo_calostro, "las que llegaron ya lo tomaron")
	otro.corral.echar_alimento(PASTO, 9)
	otro.corral.llenar_bebedero()
	otro.nuevo_dia()
	assert_eq(otro.corral.crias().size(), 1, "la Lucero que se había quedado en el tope pare esa noche")
