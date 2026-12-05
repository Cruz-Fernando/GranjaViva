extends GutTest
## Pruebas del clima: cómo se sortea por temporada, el pronóstico de mañana y el guardado.

const DATOS := preload("res://data/clima/clima.tres")

var clima: ClimaSim


func before_each() -> void:
	clima = ClimaSim.new(DATOS)
	clima.azar.seed = 11


func _datos(probabilidades: Dictionary) -> ClimaData:
	var datos := ClimaData.new()
	datos.probabilidades = probabilidades
	return datos


func _contar(temporada: Calendario.Temporada, veces: int) -> Dictionary:
	var cuenta := {ClimaSim.SOL: 0, ClimaSim.NUBLADO: 0, ClimaSim.LLUVIA: 0}
	for i in veces:
		cuenta[clima.sortear(temporada)] += 1
	return cuenta


func test_el_tres_tiene_las_cuatro_temporadas_con_los_tres_climas() -> void:
	for temporada in Calendario.IDS_TEMPORADA:
		for tipo in ClimaSim.TIPOS:
			assert_gt(DATOS.peso(temporada, tipo), 0.0, "%s sin peso para %s" % [temporada, tipo])
	assert_string_contains(DATOS.notas, "validar con Diana")


func test_en_las_lluvias_llueve_mas_que_en_los_veranos() -> void:
	var verano := _contar(Calendario.Temporada.VERANO_GRANDE, 2000)
	var veranillo := _contar(Calendario.Temporada.VERANILLO, 2000)
	var primeras := _contar(Calendario.Temporada.PRIMERAS_LLUVIAS, 2000)
	var segundas := _contar(Calendario.Temporada.SEGUNDAS_LLUVIAS, 2000)
	assert_gt(primeras[ClimaSim.LLUVIA], verano[ClimaSim.LLUVIA])
	assert_gt(segundas[ClimaSim.LLUVIA], veranillo[ClimaSim.LLUVIA])
	assert_gt(verano[ClimaSim.SOL], verano[ClimaSim.LLUVIA], "el verano grande es seco y soleado")


func test_sortea_en_proporcion_a_los_pesos() -> void:
	clima.datos = _datos({"veranillo": {"sol": 3, "nublado": 0, "lluvia": 1}})
	var cuenta := _contar(Calendario.Temporada.VERANILLO, 4000)
	assert_eq(cuenta[ClimaSim.NUBLADO], 0, "con peso 0 nunca sale")
	assert_almost_eq(cuenta[ClimaSim.SOL] / 4000.0, 0.75, 0.03)


func test_sin_datos_o_sin_pesos_hace_sol() -> void:
	clima.datos = null
	assert_eq(clima.sortear(Calendario.Temporada.SEGUNDAS_LLUVIAS), ClimaSim.SOL)
	clima.datos = _datos({})
	assert_eq(clima.sortear(Calendario.Temporada.SEGUNDAS_LLUVIAS), ClimaSim.SOL)


func test_el_pronostico_de_ayer_se_cumple_al_amanecer() -> void:
	var fecha := Fecha.new(3, Calendario.Temporada.PRIMERAS_LLUVIAS, 1)
	clima.empezar(fecha)
	for i in 30:
		var pronostico := clima.manana
		fecha = fecha.siguiente()
		clima.amanecer(fecha)
		assert_eq(clima.hoy, pronostico)
		assert_true(ClimaSim.es_valido(clima.manana))


func test_la_partida_empieza_con_sol() -> void:
	clima.datos = _datos({"verano_grande": {"lluvia": 1}})
	clima.empezar(Fecha.new())
	assert_eq(clima.hoy, ClimaSim.SOL)
	assert_eq(clima.manana, ClimaSim.LLUVIA)
	assert_true(clima.llueve_manana())
	assert_false(clima.llueve_hoy())


func test_mañana_se_sortea_con_la_temporada_de_mañana() -> void:
	clima.datos = _datos({"verano_grande": {"sol": 1}, "primeras_lluvias": {"lluvia": 1}})
	# El último día del verano grande, mañana ya son las primeras lluvias.
	clima.amanecer(Fecha.new(Calendario.DIAS_POR_TEMPORADA, Calendario.Temporada.VERANO_GRANDE, 1))
	assert_eq(clima.manana, ClimaSim.LLUVIA)


func test_guardar_y_cargar_por_json() -> void:
	clima.hoy = ClimaSim.LLUVIA
	clima.manana = ClimaSim.NUBLADO
	var otro := ClimaSim.new(DATOS)
	otro.cargar(JSON.parse_string(JSON.stringify(clima.guardar())), Fecha.new())
	assert_eq(otro.hoy, ClimaSim.LLUVIA)
	assert_eq(otro.manana, ClimaSim.NUBLADO)


func test_cargar_algo_raro_o_vacio_no_falla() -> void:
	clima.datos = _datos({"verano_grande": {"nublado": 1}})
	clima.cargar({"hoy": "granizo"}, Fecha.new())
	assert_eq(clima.hoy, ClimaSim.SOL)
	assert_eq(clima.manana, ClimaSim.NUBLADO, "si falta el de mañana, se sortea")
	clima.cargar({}, Fecha.new())
	assert_eq(clima.hoy, ClimaSim.SOL)


func test_la_palabra_de_cada_clima() -> void:
	assert_eq(ClimaSim.palabra(ClimaSim.LLUVIA), "lluvioso")
	assert_eq(ClimaSim.palabra(ClimaSim.SOL), "soleado")


func test_id_de_temporada() -> void:
	assert_eq(Calendario.id_temporada(Calendario.Temporada.SEGUNDAS_LLUVIAS), "segundas_lluvias")


# --- Dónde se ve la lluvia ---

func test_la_lluvia_solo_cae_al_aire_libre() -> void:
	assert_true(Lluvia.es_al_aire_libre("res://scenes/world/finca.tscn"))
	assert_true(Lluvia.es_al_aire_libre("res://scenes/world/pueblo.tscn"))
	assert_false(Lluvia.es_al_aire_libre("res://scenes/world/casa_abuela.tscn"))
	assert_false(Lluvia.es_al_aire_libre("res://scenes/world/cueva.tscn"))
	assert_false(Lluvia.es_al_aire_libre("res://scenes/world/interiores/casa_comunal.tscn"))


# --- Guardado: versión 3 ---

const GUARDADO := preload("res://autoload/save_manager.gd")


func test_migrar_una_partida_sin_clima() -> void:
	var nuevo: Dictionary = GUARDADO.migrar({"version": 2, "partida": {"animales": {}}})
	assert_eq(nuevo["clima"], {})
	assert_eq(int(nuevo["version"]), GUARDADO.VERSION)
	assert_eq(nuevo["partida"]["animales"], {}, "lo demás queda igual")


func test_migrar_la_version_de_hoy_no_toca_el_clima() -> void:
	var hoy := {"version": GUARDADO.VERSION, "clima": {"hoy": "lluvia", "manana": "sol"}, "partida": {"animales": {}}}
	assert_eq(GUARDADO.migrar(hoy)["clima"], hoy["clima"])
