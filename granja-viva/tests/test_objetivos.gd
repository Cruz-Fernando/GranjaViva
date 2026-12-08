extends GutTest
## Los objetivos de la historia (ObjetivosSim) y su aviso al cumplirse (Metas).

const JSON_PRUEBA := '{"objetivos": [
	{"id": "a", "texto": "Visite a la abuela", "hecho": {"bandera": "prologo_visto"}},
	{"id": "b", "texto": "Arregle la cerca ({tramos}/4)", "cuando": {"bandera": "mision_cerca_corral_abierta"}, "hecho": {"bandera": "corral_arreglado"}},
	{"id": "c", "texto": "Coseche algo", "hecho": {"conoce_alguno": ["frijol", "maiz"]}},
	{"id": "d", "texto": "Compre una gallina", "cuando": {"bandera": ["prologo_visto"]}, "hecho": {"bandera": "primera_gallina"}},
	{"id": "e", "texto": "Otro", "cuando": {"sin_bandera": "nunca"}, "hecho": {"bandera": "x"}}
]}'

var obj: ObjetivosSim
var _gente: Dictionary
var _partida: Dictionary


func before_each() -> void:
	obj = ObjetivosSim.new()
	obj.cargar_texto(JSON_PRUEBA)
	_gente = Gente.guardar()
	_partida = Partida.guardar()


func after_each() -> void:
	Gente.cargar(_gente)
	Partida.cargar(_partida)
	Metas.revisar_objetivos(false)


func _ids(estado: Dictionary) -> Array:
	return obj.pendientes(estado).map(func(o: Dictionary) -> String: return o["id"])


func test_al_empezar_se_ven_los_que_no_piden_nada() -> void:
	assert_eq(_ids({}), ["a", "c", "e"], "máximo 3, en el orden del archivo")


func test_se_abren_y_se_cumplen_con_banderas() -> void:
	var estado := {"banderas": {"prologo_visto": true, "mision_cerca_corral_abierta": true}}
	assert_eq(_ids(estado), ["b", "c", "d"])
	estado["banderas"]["corral_arreglado"] = true
	assert_eq(_ids(estado), ["c", "d", "e"])


func test_conoce_alguno() -> void:
	assert_true(ObjetivosSim.cumple({"conoce_alguno": ["frijol", "maiz"]}, {"conocidos": {"maiz": true}}))
	assert_false(ObjetivosSim.cumple({"conoce_alguno": ["frijol"]}, {"conocidos": {"huevo": true}}))


func test_condicion_desconocida_no_se_cumple() -> void:
	assert_false(ObjetivosSim.cumple({"lo_que_sea": 1}, {}))


func test_tramos_en_el_texto() -> void:
	var estado := {"banderas": {"cerca_corral_tramo_1": true, "cerca_corral_tramo_3": true}}
	assert_eq(ObjetivosSim.texto(obj.por_id("b"), estado), "Arregle la cerca (2/4)")


func test_el_archivo_de_la_historia() -> void:
	var historia := ObjetivosSim.new()
	assert_true(historia.cargar_archivo())
	assert_gte(historia.lista.size(), 8)
	var ids := {}
	for o in historia.lista:
		assert_false(ids.has(o["id"]), "id repetido %s" % o["id"])
		ids[o["id"]] = true
		assert_true(o.has("hecho"), "%s: sin 'hecho' nunca se cumple" % o["id"])
		assert_lte(String(o["texto"]).length(), 60, "%s: el texto no cabe bien en el panel" % o["id"])
	# Partida nueva: lo primero es ir donde la abuela.
	assert_eq(String(historia.pendientes({})[0]["id"]), "visitar_abuela")


func test_mal_escrito_no_rompe() -> void:
	assert_false(obj.cargar_texto("esto no es json"))
	assert_eq(obj.lista.size(), 0)


func test_metas_avisa_al_cumplir_uno_a_la_vista() -> void:
	Gente.relaciones.banderas.erase("prologo_visto")
	Metas.revisar_objetivos(false)
	assert_true(Metas.textos_objetivos().has("Visite a la abuela Inés en su casa azul del pueblo"))
	watch_signals(EventBus)
	Gente.relaciones.banderas["prologo_visto"] = true
	Metas.revisar_objetivos()
	assert_signal_emitted_with_parameters(EventBus, "mensaje_importante", ["¡Objetivo cumplido! Ya saludó a la abuela Inés."])
	assert_false(Metas.textos_objetivos().has("Visite a la abuela Inés en su casa azul del pueblo"))


func test_al_cargar_no_se_avisa_nada() -> void:
	Gente.relaciones.banderas.erase("prologo_visto")
	Metas.revisar_objetivos(false)
	watch_signals(EventBus)
	Gente.relaciones.banderas["prologo_visto"] = true
	Metas.cargar(Metas.guardar())
	assert_signal_not_emitted(EventBus, "mensaje_importante")
