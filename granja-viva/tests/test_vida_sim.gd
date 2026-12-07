extends GutTest
## Pruebas de los corazones de Diana: golpes, invulnerabilidad, curación y desmayo.

const DATOS := preload("res://data/vida/vida.tres")

var vida: VidaSim


func before_each() -> void:
	vida = VidaSim.new(DATOS)


## Pasa [param segundos] en pasos de un cuadro (60 por segundo), como en el juego.
func _pasar(segundos: float) -> void:
	var cuadros := roundi(segundos * 60.0)
	for i in cuadros:
		vida.avanzar(1.0 / 60.0)


func test_los_numeros_decididos_por_el_usuario() -> void:
	assert_eq(DATOS.corazones, 5)
	assert_almost_eq(DATOS.segundos_primera_cura, 15.0, 0.001)
	assert_almost_eq(DATOS.segundos_entre_curas, 1.3, 0.001)
	assert_eq(DATOS.cobro_desmayo, 50)
	assert_almost_eq(DATOS.fraccion_energia_desmayo, 0.5, 0.001)


func test_empieza_con_cinco_corazones() -> void:
	assert_eq(vida.actual, 5)
	assert_eq(vida.maximo, 5)
	assert_true(vida.esta_llena())


func test_un_golpe_quita_un_corazon() -> void:
	watch_signals(vida)
	assert_true(vida.recibir_golpe())
	assert_eq(vida.actual, 4)
	assert_signal_emitted_with_parameters(vida, "cambio", [4, 5])
	assert_signal_emitted(vida, "golpeada")


func test_despues_de_un_golpe_no_recibe_otro_enseguida() -> void:
	vida.recibir_golpe()
	assert_true(vida.es_invulnerable())
	assert_false(vida.recibir_golpe(), "a los 0 s todavía es invulnerable")
	_pasar(0.5)
	assert_false(vida.recibir_golpe(), "a los 0,5 s todavía es invulnerable")
	_pasar(0.35)
	assert_false(vida.es_invulnerable())
	assert_true(vida.recibir_golpe(), "a los 0,85 s ya la pueden golpear")
	assert_eq(vida.actual, 3)


func test_el_primer_corazon_vuelve_a_los_15_segundos() -> void:
	vida.recibir_golpe()
	_pasar(14.9)
	assert_eq(vida.actual, 4, "a los 14,9 s todavía no se cura")
	_pasar(0.2)
	assert_eq(vida.actual, 5, "a los 15,1 s ya volvió el corazón")


func test_despues_del_primero_uno_cada_1_3_segundos() -> void:
	for i in 4:
		if i > 0:
			_pasar(0.9)
		vida.recibir_golpe()
	assert_eq(vida.actual, 1)
	_pasar(14.9)
	assert_eq(vida.actual, 1)
	_pasar(0.2)
	assert_eq(vida.actual, 2, "el primero a los 15 s del último golpe")
	_pasar(1.1)
	assert_eq(vida.actual, 2, "a los 1,2 s del primero todavía no")
	_pasar(0.15)
	assert_eq(vida.actual, 3, "a los 1,3 s, el segundo")
	_pasar(1.3)
	assert_eq(vida.actual, 4)
	_pasar(1.3)
	assert_eq(vida.actual, 5)
	_pasar(10.0)
	assert_eq(vida.actual, 5, "no pasa del máximo")


func test_un_golpe_reinicia_la_cuenta() -> void:
	vida.recibir_golpe()
	_pasar(14.0)
	vida.recibir_golpe()
	assert_eq(vida.actual, 3)
	_pasar(14.0)
	assert_eq(vida.actual, 3, "la cuenta volvió a empezar con el segundo golpe")
	_pasar(1.1)
	assert_eq(vida.actual, 4)


func test_un_golpe_en_plena_racha_vuelve_a_pedir_15_segundos() -> void:
	vida.recibir_golpe()
	_pasar(0.9)
	vida.recibir_golpe()
	_pasar(0.9)
	vida.recibir_golpe()
	_pasar(15.1)
	assert_eq(vida.actual, 3, "curó el primero")
	vida.recibir_golpe()
	assert_eq(vida.actual, 2)
	_pasar(1.4)
	assert_eq(vida.actual, 2, "la racha se cortó: no cura a los 1,3 s")
	_pasar(13.8)
	assert_eq(vida.actual, 3)


func test_un_paso_largo_cura_lo_que_corresponde() -> void:
	vida.recibir_golpe()
	_pasar(0.9)
	vida.recibir_golpe()
	vida.avanzar(15.5)
	assert_eq(vida.actual, 4, "a los 15 s el primero; el segundo todavía no")
	vida.avanzar(10.0)
	assert_eq(vida.actual, 5)


func test_con_cero_corazones_se_desmaya() -> void:
	watch_signals(vida)
	for i in 5:
		vida.recibir_golpe()
		_pasar(0.9)
	assert_eq(vida.actual, 0)
	assert_true(vida.desmayo)
	assert_signal_emit_count(vida, "desmayada", 1)


func test_desmayada_no_se_cura_ni_recibe_golpes() -> void:
	for i in 5:
		vida.recibir_golpe()
		_pasar(0.9)
	assert_false(vida.recibir_golpe())
	_pasar(30.0)
	assert_eq(vida.actual, 0, "despierta curada en la cama, no en el suelo")


func test_llenar_la_cura_toda() -> void:
	for i in 5:
		vida.recibir_golpe()
		_pasar(0.9)
	vida.llenar()
	assert_eq(vida.actual, 5)
	assert_false(vida.desmayo)
	assert_true(vida.recibir_golpe())


func test_el_dibujo_curandose() -> void:
	assert_false(vida.curandose(), "llena no se cura nada")
	vida.recibir_golpe()
	assert_false(vida.curandose())
	_pasar(14.2)
	assert_true(vida.curandose(), "el último segundo antes del primero")
	assert_almost_eq(vida.falta_para_curar(), 0.8, 0.05)
