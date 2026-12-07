extends GutTest
## Pruebas del cariño, la confianza y los ánimos.

var rel: RelacionesSim


func before_each() -> void:
	rel = RelacionesSim.new()
	rel.agregar(&"ines", 80, 70, 2.0)
	rel.agregar(&"julian", 0, 10, 0.5)


func test_corazones_salen_de_los_puntos() -> void:
	assert_eq(rel.corazones(&"ines"), 8)
	rel.relacion(&"julian").carino = -5
	assert_eq(rel.corazones(&"julian"), -1, "con puntos negativos el corazón está roto")


func test_hablar_suma_solo_la_primera_vez_del_dia() -> void:
	assert_true(rel.hablar(&"julian"))
	assert_false(rel.hablar(&"julian"))
	assert_eq(rel.relacion(&"julian").carino, 2)
	rel.nuevo_dia()
	assert_true(rel.hablar(&"julian"), "al otro día vuelve a contar")


func test_categoria_del_regalo() -> void:
	var gustos := {"ama": ["hierbabuena"], "gusta": ["durazno"], "odia": ["plantula_de_pino"]}
	assert_eq(RelacionesSim.categoria_de(gustos, &"hierbabuena"), "ama")
	assert_eq(RelacionesSim.categoria_de(gustos, &"durazno"), "gusta")
	assert_eq(RelacionesSim.categoria_de(gustos, &"piedra"), "neutro")


func test_regalo_que_ama_suma_8_y_da_gratitud() -> void:
	assert_eq(rel.regalar(&"julian", &"cafe", "ama"), 8)
	assert_eq(rel.relacion(&"julian").animos.get("gratitud"), 1.0)


func test_un_solo_regalo_al_dia() -> void:
	rel.regalar(&"julian", &"maiz", "gusta")
	assert_null(rel.regalar(&"julian", &"maiz", "gusta"))


func test_el_mismo_regalo_repetido_vale_la_mitad() -> void:
	rel.regalar(&"julian", &"maiz", "gusta")
	rel.nuevo_dia()
	assert_eq(rel.regalar(&"julian", &"maiz", "gusta"), 2)
	rel.nuevo_dia()
	rel.nueva_temporada()
	assert_eq(rel.regalar(&"julian", &"maiz", "gusta"), 4, "en otra temporada vuelve a valer completo")


func test_en_el_cumpleanos_vale_el_doble() -> void:
	assert_eq(rel.regalar(&"julian", &"maiz", "gusta", true), 8)


func test_el_regalo_que_odia_resta_y_molesta() -> void:
	assert_eq(rel.regalar(&"ines", &"plantula_de_pino", "odia"), -8)
	assert_eq(rel.relacion(&"ines").animos.get("molestia"), 2.0)


func test_el_animo_baja_segun_el_perdon() -> void:
	rel.regalar(&"ines", &"pino", "odia")
	rel.regalar(&"julian", &"pino", "odia")
	rel.nuevo_dia()
	assert_false(rel.relacion(&"ines").animos.has("molestia"), "la abuela perdona rápido")
	assert_eq(rel.relacion(&"julian").animos.get("molestia"), 1.5, "Julián perdona lento")


func test_el_carino_tiene_limites() -> void:
	rel.aplicar_efectos(&"ines", {"carino": 500})
	assert_eq(rel.relacion(&"ines").carino, 100)
	rel.aplicar_efectos(&"julian", {"carino": -500})
	assert_eq(rel.relacion(&"julian").carino, -30)


func test_efectos_de_escena() -> void:
	var aparte := rel.aplicar_efectos(&"ines", {"carino": 5, "confianza": 5, "bandera": "prologo_visto", "da_objeto": "sombrero_abuelo", "abre_mision": "receta_perdida"})
	assert_eq(rel.relacion(&"ines").carino, 85)
	assert_eq(rel.relacion(&"ines").confianza, 75)
	assert_true(rel.banderas.has("prologo_visto"))
	assert_true(rel.banderas.has("mision_receta_perdida_abierta"))
	assert_eq(aparte.get("da_objeto"), "sombrero_abuelo", "lo que no es de la relación se devuelve")


func test_reconciliar() -> void:
	rel.relacion(&"julian").carino = -20
	rel.relacion(&"julian").animos["molestia"] = 3.0
	rel.aplicar_efectos(&"julian", {"reconcilia": true})
	assert_eq(rel.corazones(&"julian"), 0)
	assert_false(rel.relacion(&"julian").animos.has("molestia"))


func test_una_escena_por_dia() -> void:
	rel.relacion(&"ines").escena_hoy = true
	rel.nuevo_dia()
	assert_false(rel.relacion(&"ines").escena_hoy, "al otro día puede tener otra escena")


func test_responder_amable_suma_una_vez_al_dia() -> void:
	assert_true(rel.responder_amable(&"julian"))
	assert_false(rel.responder_amable(&"julian"))
	assert_eq(rel.relacion(&"julian").carino, 1)
	rel.nuevo_dia()
	assert_true(rel.responder_amable(&"julian"), "al otro día vuelve a contar")


# --- Efectos nuevos de las escenas ---

func test_carino_a_da_carino_a_otro_vecino() -> void:
	var antes := rel.relacion(&"ines").carino
	rel.aplicar_efectos(&"ines", {"carino_a": {"julian": 3}})
	assert_eq(rel.relacion(&"julian").carino, 3)
	assert_eq(rel.relacion(&"ines").carino, antes, "al que habla no le cambia")


func test_carino_a_ignora_vecinos_que_no_existen_y_respeta_el_tope() -> void:
	rel.aplicar_efectos(&"ines", {"carino_a": {"nadie": 5, "ines": 500}})
	assert_eq(rel.relacion(&"ines").carino, RelacionesSim.CARINO_MAX)


func test_la_cantidad_del_objeto_queda_aparte() -> void:
	var aparte := rel.aplicar_efectos(&"ines", {"da_objeto": "colino_platano", "cantidad": 2, "carino": 4})
	assert_eq(aparte, {"da_objeto": "colino_platano", "cantidad": 2})


func test_cantidad_de_un_da_objeto() -> void:
	var gente := preload("res://autoload/gente.gd")
	assert_eq(gente.cantidad_de({"da_objeto": "colino_platano", "cantidad": 2.0}), 2, "del JSON llega decimal")
	assert_eq(gente.cantidad_de({"da_objeto": "colino_platano"}), 1, "sin cantidad es 1")
	assert_eq(gente.cantidad_de({"cantidad": 0}), 1)
	assert_eq(gente.cantidad_de({"cantidad": "dos"}), 1)


# --- Gustos de personajes.json con los ids de los objetos ---

func _gustos(id: String) -> Dictionary:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/personajes/personajes.json"))
	return datos[id]["regalos"]


func test_los_gustos_usan_los_ids_de_los_objetos() -> void:
	assert_eq(RelacionesSim.categoria_de(_gustos("ines"), &"huevo"), "gusta", "huevos -> huevo")
	for leche in [&"leche_corriente", &"leche_buena", &"leche_excelente"]:
		assert_eq(RelacionesSim.categoria_de(_gustos("ines"), leche), "gusta", "la leche son tres calidades")
		assert_eq(RelacionesSim.categoria_de(_gustos("yeison"), leche), "odia")
	assert_eq(RelacionesSim.categoria_de(_gustos("ruperta"), &"leche_excelente"), "ama")
	assert_eq(RelacionesSim.categoria_de(_gustos("saldana"), &"compost"), "odia")
	assert_eq(RelacionesSim.categoria_de(_gustos("ruperta"), &"cuajada"), "gusta")
	assert_eq(RelacionesSim.categoria_de(_gustos("lucia"), &"platano"), "gusta")
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/personajes/personajes.json"))
	for id in datos:
		for categoria in datos[id]["regalos"]:
			for viejo in ["huevos", "leche", "abono_o_compost"]:
				assert_false(viejo in datos[id]["regalos"][categoria], "%s todavía tiene '%s'" % [id, viejo])
