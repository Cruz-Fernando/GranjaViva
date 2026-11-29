extends GutTest
## Pruebas de la tierra: arar, regar, sembrar, crecer y cosechar.

const FRIJOL := preload("res://data/crops/frijol.tres")
const PASTO := preload("res://data/crops/pasto_corte.tres")
const CELDA := Vector2i(3, 4)

var tierra: CultivosSim


func before_each() -> void:
	tierra = CultivosSim.new()


func _pasar_dias_regando(dias: int) -> void:
	for i in dias:
		tierra.regar(CELDA)
		tierra.nuevo_dia()


func test_no_se_puede_regar_ni_sembrar_sin_arar() -> void:
	assert_false(tierra.regar(CELDA))
	assert_false(tierra.sembrar(CELDA, FRIJOL))


func test_arar_dos_veces_no_hace_nada() -> void:
	assert_true(tierra.arar(CELDA))
	assert_false(tierra.arar(CELDA))


func test_no_se_siembra_encima_de_otro_cultivo() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, FRIJOL)
	assert_false(tierra.sembrar(CELDA, PASTO))


func test_solo_crece_si_se_rego() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, FRIJOL)
	tierra.nuevo_dia()
	assert_eq(tierra.parcela(CELDA).dias, 0, "sin regar no crece")
	_pasar_dias_regando(1)
	assert_eq(tierra.parcela(CELDA).dias, 1)


func test_la_lluvia_riega() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, FRIJOL)
	tierra.nuevo_dia(true)
	assert_eq(tierra.parcela(CELDA).dias, 1)
	assert_true(tierra.parcela(CELDA).mojada, "amanece mojada después de llover")


func test_la_tierra_se_seca_en_la_noche() -> void:
	tierra.arar(CELDA)
	tierra.regar(CELDA)
	tierra.nuevo_dia()
	assert_false(tierra.parcela(CELDA).mojada)


func test_el_frijol_esta_listo_a_los_10_dias_regados() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, FRIJOL)
	_pasar_dias_regando(9)
	assert_false(tierra.esta_lista(CELDA))
	_pasar_dias_regando(1)
	assert_true(tierra.esta_lista(CELDA))


func test_cosechar_frijol_deja_la_tierra_arada_y_vacia() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, FRIJOL)
	_pasar_dias_regando(10)
	assert_eq(tierra.cosechar(CELDA), FRIJOL)
	assert_true(tierra.esta_arada(CELDA))
	assert_null(tierra.parcela(CELDA).cultivo)


func test_no_se_cosecha_antes_de_tiempo() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, FRIJOL)
	_pasar_dias_regando(3)
	assert_null(tierra.cosechar(CELDA))


func test_el_pasto_rebrota_despues_de_cortarlo() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, PASTO)
	_pasar_dias_regando(PASTO.dias_a_cosecha)
	tierra.cosechar(CELDA)
	assert_eq(tierra.parcela(CELDA).cultivo, PASTO, "sigue sembrado")
	_pasar_dias_regando(PASTO.rebrota_cada - 1)
	assert_false(tierra.esta_lista(CELDA))
	_pasar_dias_regando(1)
	assert_true(tierra.esta_lista(CELDA), "rebrota en %d días" % PASTO.rebrota_cada)


func test_etapas_van_de_semilla_a_lista() -> void:
	assert_eq(FRIJOL.etapa_para(0), 0)
	assert_between(FRIJOL.etapa_para(5), 1, 3)
	assert_eq(FRIJOL.etapa_para(9), 3, "el día antes de estar lista no se ve lista")
	assert_eq(FRIJOL.etapa_para(10), 4)


func test_desarar_devuelve_la_casilla_a_pasto() -> void:
	tierra.arar(CELDA)
	assert_true(tierra.desarar(CELDA))
	assert_false(tierra.esta_arada(CELDA))


func test_no_se_desara_con_algo_sembrado() -> void:
	tierra.arar(CELDA)
	tierra.sembrar(CELDA, FRIJOL)
	assert_false(tierra.desarar(CELDA))
