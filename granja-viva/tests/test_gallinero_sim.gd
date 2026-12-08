extends GutTest
## Pruebas del gallinero: comedero, bebedero, postura según la ración, huevos que
## se pierden, gallinas que enferman y se curan sin morir, y el guardado.

const MAIZ := preload("res://data/items/maiz.tres")
const CONCENTRADO := preload("res://data/items/concentrado.tres")
const HUEVO := preload("res://data/items/huevo.tres")
const CRIOLLA := preload("res://data/breeds/gallina_criolla.tres")
const INSTALACION := preload("res://data/instalaciones/gallinero.tres")

var gallinero: GallineroSim


func before_each() -> void:
	gallinero = _nuevo_gallinero(1)


func _nuevo_gallinero(semilla: int) -> GallineroSim:
	var g := GallineroSim.new(INSTALACION, func(id: StringName) -> RazaData: return CRIOLLA if id == CRIOLLA.id else null)
	g.azar.seed = semilla
	return g


func _poner_gallinas(g: GallineroSim, cuantas: int) -> void:
	for i in cuantas:
		var gallina := AnimalSim.new()
		gallina.id = "gallina_%d" % (g.gallinas.size() + 1)
		gallina.nombre = g.nombre_libre(CRIOLLA)
		gallina.especie = &"gallina"
		gallina.raza = CRIOLLA.id
		gallina.edad_dias = CRIOLLA.edad_produccion_dias
		g.agregar(gallina)


func _alimento(energia: float, proteina: float) -> ItemData:
	var item := ItemData.new()
	item.id = &"prueba"
	item.energia = energia
	item.proteina = proteina
	return item


## Pasa [param dias] noches echando una unidad de [param alimento] (si cabe) y
## llenando el bebedero cada día. Devuelve los huevos puestos y los recoge.
func _pasar_dias(g: GallineroSim, dias: int, alimento: ItemData, con_agua := true) -> int:
	var total := 0
	for i in dias:
		if alimento:
			g.echar_alimento(alimento, 1)
		if con_agua:
			g.llenar_bebedero()
		g.nuevo_dia()
		total += g.huevos
		while g.recoger_huevo():
			pass
	return total


func test_no_caben_mas_gallinas_que_la_capacidad() -> void:
	_poner_gallinas(gallinero, INSTALACION.capacidad)
	assert_eq(gallinero.espacio_libre(), 0)
	var otra := AnimalSim.new()
	assert_false(gallinero.agregar(otra))
	assert_eq(gallinero.gallinas.size(), INSTALACION.capacidad)


func test_los_nombres_salen_de_la_raza_sin_repetir() -> void:
	_poner_gallinas(gallinero, 3)
	var nombres := {}
	for gallina in gallinero.gallinas:
		assert_true(gallina.nombre in CRIOLLA.nombres, gallina.nombre)
		nombres[gallina.nombre] = true
	assert_eq(nombres.size(), 3, "no se repiten")


func test_si_se_acaban_los_nombres_se_numeran() -> void:
	var raza := RazaData.new()
	raza.nombres = PackedStringArray(["Pinta"])
	var g := GallineroSim.new(INSTALACION, func(_id: StringName) -> RazaData: return raza)
	var primera := AnimalSim.new()
	primera.nombre = g.nombre_libre(raza)
	g.agregar(primera)
	assert_eq(primera.nombre, "Pinta")
	assert_eq(g.nombre_libre(raza), "Pinta 2")


func test_el_comedero_mezcla_los_nutrientes() -> void:
	assert_eq(gallinero.echar_alimento(MAIZ), 1)
	assert_eq(gallinero.echar_alimento(CONCENTRADO), 1)
	assert_almost_eq(gallinero.alimento, 2.0, 0.001)
	assert_almost_eq(gallinero.proteina, (MAIZ.proteina + CONCENTRADO.proteina) / 2.0, 0.0001)
	assert_almost_eq(gallinero.energia, (MAIZ.energia + CONCENTRADO.energia) / 2.0, 0.0001)


func test_solo_entra_lo_que_es_alimento_y_cabe() -> void:
	assert_eq(gallinero.echar_alimento(HUEVO), 0, "un huevo no es alimento")
	assert_eq(gallinero.echar_alimento(null), 0)
	var cabe := floori(INSTALACION.capacidad_comedero)
	assert_eq(gallinero.echar_alimento(MAIZ, 99), cabe, "no pasa del borde")
	assert_eq(gallinero.echar_alimento(MAIZ), 0, "lleno")


func test_el_bebedero_se_llena_hasta_el_borde() -> void:
	assert_eq(gallinero.llenar_bebedero(), 4)
	assert_almost_eq(gallinero.agua, INSTALACION.capacidad_bebedero, 0.001)
	assert_eq(gallinero.llenar_bebedero(), 0, "ya estaba lleno")


func test_el_bebedero_solo_gasta_lo_que_le_falta() -> void:
	gallinero.agua = 2.5
	assert_eq(gallinero.agua_que_falta(), 2, "1,5 que faltan son 2 cargas")
	assert_eq(gallinero.llenar_bebedero(12), 2)
	assert_almost_eq(gallinero.agua, INSTALACION.capacidad_bebedero, 0.001, "no se pasa del borde")
	gallinero.agua = 0.0
	assert_eq(gallinero.llenar_bebedero(1), 1, "con poca agua echa lo que hay")
	assert_almost_eq(gallinero.agua, 1.0, 0.001)
	assert_eq(gallinero.llenar_bebedero(0), 0)


func test_comen_y_beben_lo_que_necesitan() -> void:
	_poner_gallinas(gallinero, 4)
	gallinero.echar_alimento(CONCENTRADO, 2)
	gallinero.llenar_bebedero()
	gallinero.nuevo_dia()
	assert_almost_eq(gallinero.alimento, 2.0 - 4 * CRIOLLA.consumo_diario, 0.0001)
	assert_almost_eq(gallinero.agua, INSTALACION.capacidad_bebedero - 4 * CRIOLLA.agua_diaria, 0.0001)
	for gallina in gallinero.gallinas:
		assert_true(gallina.comio_hoy and gallina.bebio_hoy)


func test_sin_comida_no_ponen() -> void:
	_poner_gallinas(gallinero, 6)
	assert_eq(_pasar_dias(gallinero, 10, null), 0)


func test_sin_agua_no_ponen() -> void:
	_poner_gallinas(gallinero, 6)
	assert_eq(_pasar_dias(gallinero, 10, CONCENTRADO, false), 0)


func test_sin_proteina_dejan_de_poner() -> void:
	_poner_gallinas(gallinero, 6)
	var sin_proteina := _alimento(3.3, 0.0)
	_pasar_dias(gallinero, 20, sin_proteina)
	assert_eq(_pasar_dias(gallinero, 10, sin_proteina), 0)


func test_con_buena_racion_ponen_mas_que_con_solo_maiz() -> void:
	var con_concentrado := _nuevo_gallinero(42)
	var con_maiz := _nuevo_gallinero(42)
	_poner_gallinas(con_concentrado, 6)
	_poner_gallinas(con_maiz, 6)
	var huevos_concentrado := _pasar_dias(con_concentrado, 40, CONCENTRADO)
	var huevos_maiz := _pasar_dias(con_maiz, 40, MAIZ)
	assert_gt(huevos_maiz, 0, "con maíz algo ponen")
	assert_gt(huevos_concentrado, huevos_maiz, "%d con concentrado, %d con maíz" % [huevos_concentrado, huevos_maiz])


func test_la_misma_semilla_da_los_mismos_huevos() -> void:
	var a := _nuevo_gallinero(9)
	var b := _nuevo_gallinero(9)
	_poner_gallinas(a, 5)
	_poner_gallinas(b, 5)
	assert_eq(_pasar_dias(a, 20, CONCENTRADO), _pasar_dias(b, 20, CONCENTRADO))


func test_los_huevos_sin_recoger_se_pierden_en_la_noche() -> void:
	_poner_gallinas(gallinero, 8)
	var puestos := 0
	for i in 10:
		gallinero.echar_alimento(CONCENTRADO, 2)
		gallinero.llenar_bebedero()
		gallinero.nuevo_dia()
		puestos = gallinero.huevos
		if puestos > 0:
			break
	assert_gt(puestos, 0, "en diez días alguna puso")
	gallinero.nuevo_dia()
	assert_eq(gallinero.huevos_perdidos, puestos, "los de ayer se perdieron")
	assert_lte(gallinero.huevos, gallinero.gallinas.size(), "no se amontonan")


func test_recoger_un_huevo() -> void:
	gallinero.huevos = 2
	assert_true(gallinero.recoger_huevo())
	assert_eq(gallinero.huevos, 1)
	assert_true(gallinero.recoger_huevo())
	assert_false(gallinero.recoger_huevo(), "ya no hay")


func test_si_no_alcanza_la_comida_se_reparte() -> void:
	_poner_gallinas(gallinero, 4)
	gallinero.alimento = 2 * CRIOLLA.consumo_diario
	gallinero.proteina = CONCENTRADO.proteina
	gallinero.energia = CONCENTRADO.energia
	gallinero.llenar_bebedero()
	gallinero.nuevo_dia()
	assert_almost_eq(gallinero.alimento, 0.0, 0.0001, "se lo comieron todo")
	for gallina in gallinero.gallinas:
		assert_true(gallina.comio_hoy, "todas comieron algo")
		assert_almost_eq(gallina.nutricion, lerpf(1.0, 0.5, CRIOLLA.ajuste_nutricion), 0.001, "media ración")


func test_enferman_sin_cuidado_y_se_recuperan_sin_morir() -> void:
	_poner_gallinas(gallinero, 5)
	_pasar_dias(gallinero, 8, null, false)
	assert_eq(gallinero.gallinas.size(), 5, "ninguna se muere")
	for gallina in gallinero.gallinas:
		assert_true(gallina.enfermo, "%s enfermó" % gallina.nombre)
	assert_eq(_pasar_dias(gallinero, 1, CONCENTRADO), 0, "enfermas no ponen")
	_pasar_dias(gallinero, 15, CONCENTRADO)
	for gallina in gallinero.gallinas:
		assert_false(gallina.enfermo, "%s se curó" % gallina.nombre)
	assert_gt(_pasar_dias(gallinero, 20, CONCENTRADO), 0, "y vuelven a poner")


func test_guardar_y_cargar_ida_y_vuelta() -> void:
	_poner_gallinas(gallinero, 3)
	gallinero.echar_alimento(MAIZ, 2)
	gallinero.echar_alimento(CONCENTRADO, 1)
	gallinero.llenar_bebedero()
	gallinero.nuevo_dia()
	gallinero.huevos = 2
	var otro := _nuevo_gallinero(1)
	otro.cargar(JSON.parse_string(JSON.stringify(gallinero.guardar())))
	assert_eq(otro.gallinas.size(), 3)
	for i in 3:
		assert_eq(otro.gallinas[i].nombre, gallinero.gallinas[i].nombre)
		assert_eq(otro.gallinas[i].id, gallinero.gallinas[i].id)
		assert_almost_eq(otro.gallinas[i].nutricion, gallinero.gallinas[i].nutricion, 0.0001)
	assert_almost_eq(otro.alimento, gallinero.alimento, 0.0001)
	assert_almost_eq(otro.proteina, gallinero.proteina, 0.0001)
	assert_almost_eq(otro.energia, gallinero.energia, 0.0001)
	assert_almost_eq(otro.agua, gallinero.agua, 0.0001)
	assert_eq(otro.huevos, 2)
	assert_typeof(otro.huevos, TYPE_INT)


func test_cargar_borra_lo_que_habia() -> void:
	_poner_gallinas(gallinero, 2)
	gallinero.cargar({})
	assert_true(gallinero.esta_vacio())
	assert_eq(gallinero.huevos, 0)


# ---------------------------------------------------------------- puerta

func test_la_puerta_empieza_abierta() -> void:
	assert_false(gallinero.puerta_cerrada)
	assert_true(gallinero.abierta_de_dia)


func test_cambiar_puerta_la_abre_y_la_cierra() -> void:
	assert_true(gallinero.cambiar_puerta(), "quedó cerrada")
	assert_false(gallinero.cerrar_puerta(), "ya estaba cerrada")
	assert_false(gallinero.cambiar_puerta(), "quedó abierta")
	assert_false(gallinero.abrir_puerta(), "ya estaba abierta")


func test_todo_el_dia_encerradas_baja_el_bienestar() -> void:
	var salieron := _nuevo_gallinero(7)
	var encerradas := _nuevo_gallinero(7)
	for g in [salieron, encerradas]:
		_poner_gallinas(g, 2)
		g.cerrar_puerta()
	salieron.abierta_de_dia = true
	encerradas.abierta_de_dia = false
	salieron.nuevo_dia()
	encerradas.nuevo_dia()
	assert_false(salieron.encerradas_anoche)
	assert_true(encerradas.encerradas_anoche)
	assert_almost_eq(encerradas.gallinas[0].bienestar, salieron.gallinas[0].bienestar - INSTALACION.bienestar_baja_encerradas, 0.001,
		"baja lo del .tres")


func test_cerrada_al_amanecer_hay_que_abrirla_para_que_salgan() -> void:
	_poner_gallinas(gallinero, 1)
	gallinero.cerrar_puerta()
	gallinero.nuevo_dia()
	assert_false(gallinero.encerradas_anoche, "ayer sí salieron")
	assert_false(gallinero.abierta_de_dia, "hoy amaneció cerrada")
	gallinero.nuevo_dia()
	assert_true(gallinero.encerradas_anoche, "hoy nadie la abrió")


func test_abrirla_de_dia_cuenta_como_que_salieron() -> void:
	_poner_gallinas(gallinero, 1)
	gallinero.cerrar_puerta()
	gallinero.nuevo_dia()
	gallinero.abrir_puerta(true)
	gallinero.cerrar_puerta()
	gallinero.nuevo_dia()
	assert_false(gallinero.encerradas_anoche, "salieron un rato")


func test_abrirla_de_noche_no_cuenta() -> void:
	_poner_gallinas(gallinero, 1)
	gallinero.cerrar_puerta()
	gallinero.nuevo_dia()
	gallinero.abrir_puerta(false)
	gallinero.cerrar_puerta()
	gallinero.nuevo_dia()
	assert_true(gallinero.encerradas_anoche)


func test_sin_gallinas_no_hay_encierro() -> void:
	gallinero.cerrar_puerta()
	gallinero.nuevo_dia()
	gallinero.nuevo_dia()
	assert_false(gallinero.encerradas_anoche)


func test_el_bienestar_por_encierro_esta_en_el_tres() -> void:
	assert_gt(INSTALACION.bienestar_baja_encerradas, 0.0)
	assert_lt(INSTALACION.bienestar_baja_encerradas, 0.15, "un poco: menos que el susto del zorro")


func test_la_puerta_se_guarda() -> void:
	gallinero.cerrar_puerta()
	var otro := _nuevo_gallinero(2)
	otro.cargar(gallinero.guardar())
	assert_true(otro.puerta_cerrada)
	var viejo := gallinero.guardar()
	viejo.erase("puerta_cerrada")
	viejo.erase("abierta_de_dia")
	otro.cargar(viejo)
	assert_false(otro.puerta_cerrada, "una partida vieja carga con la puerta abierta")
	assert_true(otro.abierta_de_dia)
