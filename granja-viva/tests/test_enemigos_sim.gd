extends GutTest
## Pruebas de lo que se recuerda de los bichos: panales, humo, enjambres nuevos,
## las ratas y el zorro de la noche, y el guardado.

const DATOS := preload("res://data/enemigos/enemigos.tres")
const FINCA := "res://scenes/world/finca.tscn"
const BOSQUE := "res://scenes/world/bosque_niebla.tscn"
const GALLINERO := preload("res://data/instalaciones/gallinero.tres")

var bichos: EnemigosSim


func before_each() -> void:
	bichos = EnemigosSim.new()


func _azar(semilla: int) -> RandomNumberGenerator:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	return azar


func _gallinero_con_gallinas(n: int) -> GallineroSim:
	var gallinero := GallineroSim.new(GALLINERO)
	for i in n:
		var gallina := AnimalSim.new()
		gallina.especie = &"gallina"
		gallinero.animales.append(gallina)
	return gallinero


func test_empieza_con_panales_en_la_finca_y_el_bosque() -> void:
	bichos.iniciar(DATOS)
	var finca := bichos.en_mapa(FINCA)
	var bosque := bichos.en_mapa(BOSQUE)
	assert_eq(finca.values().count(EnemigosSim.PANAL), 2)
	assert_eq(finca.values().count(EnemigosSim.AVISPERO), 1)
	assert_eq(bosque.values().count(EnemigosSim.PANAL), 2)
	assert_eq(bosque.values().count(EnemigosSim.AVISPERO), 1)


func test_iniciar_una_sola_vez() -> void:
	bichos.iniciar(DATOS)
	bichos.quitar(EnemigosSim.clave(FINCA, "Arboles/Arbol97"))
	bichos.iniciar(DATOS)
	assert_false(bichos.tiene(EnemigosSim.clave(FINCA, "Arboles/Arbol97")), "un panal talado no vuelve")


func test_no_pone_panales_en_arboles_talados() -> void:
	var talado := func(c: String) -> bool: return c.ends_with("Arbol97")
	bichos.iniciar(DATOS, talado)
	assert_false(bichos.tiene(EnemigosSim.clave(FINCA, "Arboles/Arbol97")))
	assert_true(bichos.tiene(EnemigosSim.clave(FINCA, "Arboles/Arbol84")))


func test_avispas_en_la_vereda_y_culebras_en_el_rio() -> void:
	bichos.iniciar(DATOS)
	var vereda := "res://scenes/world/vereda.tscn"
	var en_aleros: int = DATOS.avisperos_aleros.get(vereda, {}).size()
	assert_eq(bichos.en_mapa(vereda).values().count(EnemigosSim.AVISPERO), 2 + en_aleros, "2 en árboles y los de los aleros")
	assert_eq(DATOS.zonas_culebra.get("res://scenes/world/rio.tscn", []).size(), 1)


func test_los_lugares_nuevos_de_los_datos_llegan_a_una_partida_vieja() -> void:
	var viejos: EnemigosData = DATOS.duplicate()
	viejos.avisperos_iniciales = {FINCA: PackedStringArray(["Arboles/Arbol22"])}
	bichos.iniciar(viejos)
	bichos.quitar(EnemigosSim.clave(FINCA, "Arboles/Arbol22"))
	var otro := EnemigosSim.new()
	otro.cargar(JSON.parse_string(JSON.stringify(bichos.guardar())))
	otro.iniciar(DATOS)
	assert_true(otro.tiene(EnemigosSim.clave("res://scenes/world/vereda.tscn", "Arboles/Arbol70")), "llegó el avispero nuevo")
	assert_false(otro.tiene(EnemigosSim.clave(FINCA, "Arboles/Arbol22")), "el que se taló no vuelve")


func test_el_humo_calma_un_rato() -> void:
	bichos.iniciar(DATOS)
	var c := EnemigosSim.clave(FINCA, "Arboles/Arbol97")
	var ahora := EnemigosSim.minuto_total(3, 600)
	assert_false(bichos.esta_calmado(c, ahora))
	bichos.calmar(c, ahora + DATOS.minutos_calmado)
	assert_true(bichos.esta_calmado(c, ahora + DATOS.minutos_calmado - 10))
	assert_false(bichos.esta_calmado(c, ahora + DATOS.minutos_calmado), "a los 120 minutos se despiertan")


func test_a_veces_llega_un_enjambre_nuevo_al_monte() -> void:
	bichos.iniciar(DATOS)
	var antes := bichos.panales.size()
	var llegaron := 0
	var azar := _azar(7)
	for dia in 200:
		if bichos.nuevo_dia(DATOS, azar) != "":
			llegaron += 1
	assert_gt(llegaron, 0, "en 200 días llegó alguno")
	assert_lte(bichos.en_mapa(FINCA).size(), DATOS.maximo_panales_por_mapa, "nunca más del máximo por mapa")
	assert_lte(bichos.en_mapa(BOSQUE).size(), DATOS.maximo_panales_por_mapa)
	assert_gt(bichos.panales.size(), antes)


func test_el_enjambre_nuevo_es_un_panal_en_un_arbol_del_monte() -> void:
	var datos: EnemigosData = DATOS.duplicate()
	datos.probabilidad_enjambre_nuevo = 1.0
	var nuevo := bichos.nuevo_dia(datos, _azar(1))
	assert_ne(nuevo, "")
	assert_eq(bichos.tipo(nuevo), EnemigosSim.PANAL)
	var partes := nuevo.split("|")
	assert_true(partes[1] in datos.arboles_monte[partes[0]])


func test_las_ratas_llegan_mas_si_queda_comida() -> void:
	var con_comida := 0
	var sin_comida := 0
	var azar := _azar(3)
	for i in 400:
		bichos.nuevo_dia(DATOS, azar)
		bichos.sortear_noche(DATOS, azar, true, false)
		con_comida += int(bichos.ratas_esta_noche)
		bichos.nuevo_dia(DATOS, azar)
		bichos.sortear_noche(DATOS, azar, false, false)
		sin_comida += int(bichos.ratas_esta_noche)
	assert_gt(con_comida, sin_comida * 2, "con comida en el comedero llegan muchas más")


func test_se_sortea_una_vez_por_noche() -> void:
	var datos: EnemigosData = DATOS.duplicate()
	datos.probabilidad_ratas = 1.0
	bichos.sortear_noche(datos, _azar(1), false, false)
	assert_true(bichos.ratas_esta_noche)
	datos.probabilidad_ratas = 0.0
	bichos.sortear_noche(datos, _azar(1), false, false)
	assert_true(bichos.ratas_esta_noche, "no se vuelve a sortear a la hora siguiente")


func test_el_zorro_no_llega_si_el_gallinero_esta_cerrado() -> void:
	var azar := _azar(5)
	for i in 200:
		bichos.nuevo_dia(DATOS, azar)
		bichos.sortear_noche(DATOS, azar, false, true)
		assert_false(bichos.zorro_esta_noche)


func test_las_ratas_sin_ahuyentar_se_comen_el_concentrado() -> void:
	var gallinero := _gallinero_con_gallinas(2)
	gallinero.echar_alimento(load("res://data/items/concentrado.tres"), 5)
	bichos.ratas_esta_noche = true
	var avisos := bichos.pasar_noche(DATOS, gallinero)
	assert_almost_eq(gallinero.alimento, 5.0 - DATOS.comida_que_comen_ratas, 0.001)
	assert_eq(avisos.size(), 1)


func test_las_ratas_ahuyentadas_no_comen() -> void:
	var gallinero := _gallinero_con_gallinas(2)
	gallinero.echar_alimento(load("res://data/items/concentrado.tres"), 5)
	bichos.ratas_esta_noche = true
	bichos.ratas_ahuyentadas = true
	assert_true(bichos.pasar_noche(DATOS, gallinero).is_empty())
	assert_almost_eq(gallinero.alimento, 5.0, 0.001)


func test_el_zorro_asusta_a_las_gallinas_pero_no_mueren() -> void:
	var gallinero := _gallinero_con_gallinas(3)
	bichos.zorro_esta_noche = true
	bichos.pasar_noche(DATOS, gallinero)
	assert_eq(gallinero.animales.size(), 3, "ninguna muere")
	for gallina in gallinero.animales:
		assert_almost_eq(gallina.bienestar, 1.0 - DATOS.bienestar_que_quita_zorro, 0.001)


func test_con_la_puerta_cerrada_el_zorro_no_hace_dano() -> void:
	var gallinero := _gallinero_con_gallinas(3)
	bichos.zorro_esta_noche = true
	var avisos := bichos.pasar_noche(DATOS, gallinero, true)
	for gallina in gallinero.animales:
		assert_almost_eq(gallina.bienestar, 1.0, 0.001, "la puerta aguantó")
	assert_eq(avisos.size(), 1, "pero se cuenta que rondó")


func test_el_zorro_espantado_no_hace_nada() -> void:
	var gallinero := _gallinero_con_gallinas(3)
	bichos.zorro_esta_noche = true
	bichos.zorro_ahuyentado = true
	bichos.pasar_noche(DATOS, gallinero)
	assert_almost_eq(gallinero.animales[0].bienestar, 1.0, 0.001)


func test_el_amanecer_borra_lo_de_la_noche() -> void:
	bichos.ratas_esta_noche = true
	bichos.zorro_esta_noche = true
	bichos.noche_sorteada = true
	bichos.espantados_hoy["x"] = true
	bichos.nuevo_dia(DATOS, _azar(1))
	assert_false(bichos.hay_ratas())
	assert_false(bichos.hay_zorro())
	assert_false(bichos.noche_sorteada)
	assert_true(bichos.espantados_hoy.is_empty())


func test_guardar_y_cargar() -> void:
	bichos.iniciar(DATOS)
	var c := EnemigosSim.clave(FINCA, "Arboles/Arbol97")
	bichos.calmar(c, 5000)
	bichos.quitar(EnemigosSim.clave(FINCA, "Arboles/Arbol84"))
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(bichos.guardar()))
	var otro := EnemigosSim.new()
	otro.cargar(guardado)
	assert_true(otro.iniciado)
	assert_eq(otro.panales.size(), bichos.panales.size())
	assert_true(otro.esta_calmado(c, 4999))
	assert_false(otro.tiene(EnemigosSim.clave(FINCA, "Arboles/Arbol84")))


func test_una_partida_vieja_carga_sin_panales_y_se_inician() -> void:
	bichos.cargar({})
	assert_false(bichos.iniciado)
	bichos.iniciar(DATOS)
	assert_gt(bichos.panales.size(), 0)


func test_la_miel_y_el_ahumador() -> void:
	var miel: ItemData = load("res://data/items/miel.tres")
	var ahumador: ItemData = load("res://data/items/ahumador.tres")
	var receta: RecetaData = load("res://data/recetas/ahumador.tres")
	assert_eq(miel.tipo, ItemData.Tipo.PRODUCTO)
	assert_gt(miel.precio_venta, 0, "la miel se vende")
	assert_eq(ahumador.tipo, ItemData.Tipo.HERRAMIENTA)
	assert_eq(receta.resultado, &"ahumador")
	assert_true(receta.ingredientes.has(&"fibra") and receta.ingredientes.has(&"lena"), "fique y leña")
	assert_eq(receta.requiere_bandera, "receta_ahumador")
	assert_false(receta.disponible({}), "la enseña Efraín")


func test_los_avisperos_de_los_aleros_se_ponen_al_empezar() -> void:
	bichos.iniciar(DATOS)
	assert_false(DATOS.avisperos_aleros.is_empty(), "hay avisperos en las casas")
	for ruta: String in DATOS.avisperos_aleros:
		for nodo: String in DATOS.avisperos_aleros[ruta]:
			var c := EnemigosSim.clave(ruta, nodo)
			assert_eq(bichos.tipo(c), EnemigosSim.AVISPERO, c)
			assert_eq(DATOS.colgado_en(ruta, nodo, Vector2.ZERO), DATOS.avisperos_aleros[ruta][nodo])


func test_en_un_arbol_cuelga_debajo_de_la_copa() -> void:
	assert_eq(DATOS.colgado_en(FINCA, "Arboles/Arbol97", Panal.COLGADO), Panal.COLGADO)


func test_las_casas_de_los_aleros_existen_en_su_mapa() -> void:
	for ruta: String in DATOS.avisperos_aleros:
		var mapa: Node = load(ruta).instantiate()
		for nodo: String in DATOS.avisperos_aleros[ruta]:
			assert_true(mapa.has_node(nodo), "%s no tiene %s" % [ruta, nodo])
		mapa.free()


func test_la_miel_sin_talar_sale_una_vez_cada_tantos_dias() -> void:
	bichos.iniciar(DATOS)
	var c := EnemigosSim.clave(FINCA, "Arboles/Arbol97")
	assert_eq(bichos.dias_para_miel(c, 10, DATOS), 0, "nunca se le ha sacado")
	assert_eq(bichos.sacar_miel(c, 10, DATOS), DATOS.miel_sin_talar)
	assert_eq(bichos.sacar_miel(c, 10, DATOS), 0, "el mismo día no")
	assert_eq(bichos.dias_para_miel(c, 11, DATOS), DATOS.dias_entre_miel - 1)
	assert_eq(bichos.sacar_miel(c, 10 + DATOS.dias_entre_miel, DATOS), DATOS.miel_sin_talar, "a los días vuelve a dar")
	assert_true(bichos.tiene(c), "el panal sigue ahí")


func test_el_avispero_no_da_miel() -> void:
	bichos.iniciar(DATOS)
	var c := EnemigosSim.clave(FINCA, "Arboles/Arbol22")
	assert_eq(bichos.dias_para_miel(c, 5, DATOS), -1)
	assert_eq(bichos.sacar_miel(c, 5, DATOS), 0)


func test_la_ultima_miel_se_guarda() -> void:
	bichos.iniciar(DATOS)
	var c := EnemigosSim.clave(FINCA, "Arboles/Arbol97")
	bichos.sacar_miel(c, 7, DATOS)
	var otro := EnemigosSim.new()
	otro.cargar(JSON.parse_string(JSON.stringify(bichos.guardar())))
	assert_eq(otro.dias_para_miel(c, 8, DATOS), DATOS.dias_entre_miel - 1)


func test_la_miel_sin_talar_es_menos_que_talar() -> void:
	assert_gt(DATOS.miel_sin_talar, 0)
	assert_lt(DATOS.miel_sin_talar, DATOS.miel_por_panal, "talar da más de una vez, pero se acaba el árbol")
