extends GutTest
## La misión de arreglar la cerca del corral viejo y la escena en que la abuela
## regala a Lucero (docs/historia.md, Acto 1).

var _relaciones_antes: Dictionary
var _inventario_antes: Array
var _finca_antes: Dictionary


func before_each() -> void:
	_relaciones_antes = Gente.relaciones.guardar()
	_inventario_antes = Partida.inventario.guardar()
	_finca_antes = Partida.finca.guardar()
	Gente.relaciones.banderas.clear()


func after_each() -> void:
	# Las puertas de la finca esperan dos cuadros de física antes de activarse.
	await wait_physics_frames(2)
	Gente.relaciones.cargar(_relaciones_antes)
	Partida.inventario.cargar(_inventario_antes)
	Partida.finca.cargar(_finca_antes)


# --- CercaCorral (las reglas) ---------------------------------------------

func test_la_cerca_queda_arreglada_solo_con_todos_los_tramos() -> void:
	var banderas := {}
	for n in range(1, CercaCorral.TRAMOS):
		assert_false(CercaCorral.reparar(banderas, n), "el tramo %d no termina la cerca" % n)
		assert_false(CercaCorral.esta_arreglado(banderas))
	assert_true(CercaCorral.reparar(banderas, CercaCorral.TRAMOS), "el último tramo la termina")
	assert_true(banderas.has("corral_arreglado"))
	assert_eq(CercaCorral.reparados(banderas), CercaCorral.TRAMOS)


func test_un_tramo_no_se_repara_dos_veces() -> void:
	var banderas := {}
	CercaCorral.reparar(banderas, 2)
	assert_false(CercaCorral.reparar(banderas, 2))
	assert_eq(CercaCorral.reparados(banderas), 1)


func test_tramos_que_no_existen_no_cuentan() -> void:
	var banderas := {}
	assert_false(CercaCorral.reparar(banderas, 0))
	assert_false(CercaCorral.reparar(banderas, CercaCorral.TRAMOS + 1))
	assert_eq(CercaCorral.reparados(banderas), 0)


func test_la_cerca_terminada_solo_avisa_una_vez() -> void:
	var banderas := {}
	for n in range(1, CercaCorral.TRAMOS + 1):
		CercaCorral.reparar(banderas, n)
	banderas.erase(CercaCorral.bandera_tramo(1))
	assert_false(CercaCorral.reparar(banderas, 1), "ya estaba arreglada: no se vuelve a cumplir")


func test_cada_tramo_gasta_dos_cercas_y_una_fibra() -> void:
	var inventario := Inventario.new()
	inventario.agregar(&"cerca", 3)
	inventario.agregar(&"fibra", 1)
	assert_true(CercaCorral.gastar_materiales(inventario))
	assert_eq(inventario.cantidad(&"cerca"), 1)
	assert_eq(inventario.cantidad(&"fibra"), 0)


func test_sin_todos_los_materiales_no_gasta_nada() -> void:
	var inventario := Inventario.new()
	inventario.agregar(&"cerca", 5)
	assert_false(CercaCorral.gastar_materiales(inventario), "falta el fique")
	assert_eq(inventario.cantidad(&"cerca"), 5)


func test_los_materiales_existen_y_se_consiguen_al_principio() -> void:
	for id in CercaCorral.MATERIALES:
		assert_not_null(Partida.item(id), "falta %s en data/items" % id)
	var hay_receta := Partida.recetas.any(func(r: RecetaData) -> bool: return r.resultado == &"cerca" and r.ingredientes.has(&"lena"))
	assert_true(hay_receta, "las cercas se fabrican con leña")


func test_el_aviso_cuenta_el_avance() -> void:
	var banderas := {}
	assert_string_contains(CercaCorral.texto_aviso(banderas), "4 tramos de cerca caídos")
	CercaCorral.reparar(banderas, 1)
	assert_string_contains(CercaCorral.texto_aviso(banderas), "1 de 4")
	for n in range(2, 5):
		CercaCorral.reparar(banderas, n)
	assert_string_contains(CercaCorral.texto_aviso(banderas), "abuela")
	banderas["lucero_regalada"] = true
	assert_eq(CercaCorral.texto_aviso(banderas), "Corral de Lucero")


# --- Los tramos en la finca ------------------------------------------------

func _finca() -> MapaFinca:
	var finca: MapaFinca = load("res://scenes/world/finca.tscn").instantiate()
	add_child_autofree(finca)
	return finca


func _tramos(finca: MapaFinca) -> Array:
	return finca.get_node("Granja/CercaCorral").get_children().filter(func(n: Node) -> bool: return n is TramoCerca)


func test_la_finca_tiene_los_tramos_en_el_borde_del_corral() -> void:
	var finca := _finca()
	var tramos := _tramos(finca)
	assert_eq(tramos.size(), CercaCorral.TRAMOS)
	var numeros := {}
	for tramo: TramoCerca in tramos:
		numeros[tramo.numero] = true
		var celda := tramo.celda()
		assert_eq(finca.objetos.get_cell_source_id(celda), -1, "el tramo %d está en un hueco de la cerca" % tramo.numero)
	assert_eq(numeros.size(), CercaCorral.TRAMOS, "cada tramo tiene su número")


func test_reparar_todos_los_tramos_cumple_la_mision() -> void:
	var finca := _finca()
	Partida.inventario.agregar(&"cerca", 2 * CercaCorral.TRAMOS)
	Partida.inventario.agregar(&"fibra", CercaCorral.TRAMOS)
	var cercas_antes := Partida.inventario.cantidad(&"cerca")
	watch_signals(EventBus)
	var celdas := []
	for tramo: TramoCerca in _tramos(finca):
		celdas.append(tramo.celda())
		assert_true(tramo.reparar())
	assert_true(Gente.relaciones.banderas.has("corral_arreglado"))
	assert_signal_emitted_with_parameters(EventBus, "mision_cumplida", [&"cerca_corral"])
	assert_signal_emit_count(EventBus, "mision_cumplida", 1)
	assert_eq(Partida.inventario.cantidad(&"cerca"), cercas_antes - 2 * CercaCorral.TRAMOS)
	for celda: Vector2i in celdas:
		assert_eq(Partida.finca.colocado_en(celda), &"cerca", "el tramo queda como cerca guardada")
		assert_ne(finca.objetos.get_cell_source_id(celda), -1, "y se ve la cerca en el mapa")
	assert_string_contains(finca.get_node("Granja/AvisoCorral").texto, "abuela")


func test_sin_materiales_el_tramo_sigue_caido() -> void:
	var finca := _finca()
	Partida.inventario.quitar(&"cerca", Partida.inventario.cantidad(&"cerca"))
	var tramo: TramoCerca = _tramos(finca)[0]
	assert_false(tramo.reparar())
	assert_false(CercaCorral.tramo_reparado(Gente.relaciones.banderas, tramo.numero))


func test_un_tramo_ya_reparado_no_aparece_al_volver() -> void:
	Gente.relaciones.banderas[CercaCorral.bandera_tramo(1)] = true
	var finca := _finca()
	await wait_physics_frames(1)
	var numeros := _tramos(finca).filter(func(t: TramoCerca) -> bool: return not t.is_queued_for_deletion()).map(func(t: TramoCerca) -> int: return t.numero)
	assert_false(1 in numeros)
	assert_eq(numeros.size(), CercaCorral.TRAMOS - 1)


# --- La escena de la abuela y el efecto da_animal ----------------------------

func _contexto(banderas: Dictionary) -> Dictionary:
	return {"corazones": 8, "confianza": 70, "banderas": banderas}


func test_la_abuela_encarga_la_cerca_despues_del_prologo() -> void:
	var escena := Gente.dialogos.escena_para(&"ines", _contexto({"prologo_visto": true}), {})
	assert_eq(escena.get("id"), "ines_encargo_corral")


func test_la_abuela_regala_a_lucero_con_la_cerca_arreglada() -> void:
	var escena := Gente.dialogos.escena_para(&"ines", _contexto({"prologo_visto": true, "corral_arreglado": true}), {})
	assert_eq(escena.get("id"), "ines_regala_lucero")


func test_sin_la_cerca_no_hay_lucero() -> void:
	var escena := Gente.dialogos.escena_para(&"ines", _contexto({"prologo_visto": true}), {"ines_encargo_corral": true})
	assert_ne(escena.get("id"), "ines_regala_lucero")


func test_lucero_se_regala_una_sola_vez() -> void:
	var banderas := {"prologo_visto": true, "corral_arreglado": true, "lucero_regalada": true}
	assert_ne(Gente.dialogos.escena_para(&"ines", _contexto(banderas), {}).get("id"), "ines_regala_lucero")
	banderas.erase("lucero_regalada")
	assert_ne(Gente.dialogos.escena_para(&"ines", _contexto(banderas), {"ines_regala_lucero": true}).get("id"), "ines_regala_lucero")


func test_da_animal_separa_la_especie_y_deja_enteros() -> void:
	var animal := Gente.datos_de_animal({"especie": "vaca", "raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7.0})
	assert_eq(animal["especie"], "vaca")
	assert_eq(animal["datos"], {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7})
	assert_typeof(animal["datos"]["dias_prenez"], TYPE_INT)


func test_la_escena_de_lucero_hace_llegar_la_vaca() -> void:
	var escena := Gente.dialogos.escena(&"ines", "ines_regala_lucero")
	var efectos := {}
	for paso: Dictionary in escena["pasos"]:
		if paso.has("efectos") and paso["efectos"].has("da_animal"):
			efectos = paso["efectos"]
	assert_false(efectos.is_empty(), "un paso de la escena da el animal")
	watch_signals(EventBus)
	Gente.aplicar_efectos(&"ines", efectos)
	assert_signal_emitted(EventBus, "animal_llega")
	var parametros: Array = get_signal_parameters(EventBus, "animal_llega")
	assert_eq(parametros[0], &"vaca")
	var datos: Dictionary = parametros[1]
	assert_eq(datos.get("raza"), "blanco_orejinegro")
	assert_eq(datos.get("nombre"), "Lucero")
	assert_typeof(datos.get("dias_prenez"), TYPE_INT)
	assert_between(int(datos.get("dias_prenez")), 1, Calendario.DIAS_POR_TEMPORADA - 7, "preñada, pero lejos del parto")
	assert_true(Gente.relaciones.banderas.has("lucero_regalada"), "la escena deja la bandera para no repetirse")
