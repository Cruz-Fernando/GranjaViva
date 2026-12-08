extends GutTest
## Pruebas del guardado: cada pieza de la simulación se guarda, pasa por JSON
## (que convierte los números en decimales y las claves en texto) y vuelve igual.

const FRESA := preload("res://data/crops/fresa.tres")


func _por_json(datos: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(datos))


func test_fecha() -> void:
	var fecha := Fecha.new(17, Calendario.Temporada.VERANILLO, 2)
	var otra := Fecha.desde(_por_json(fecha.guardar()))
	assert_true(otra.es_igual(fecha))


func test_cultivos() -> void:
	var tierra := CultivosSim.new()
	tierra.arar(Vector2i(3, 4))
	tierra.arar(Vector2i(5, 6))
	tierra.sembrar(Vector2i(5, 6), FRESA)
	tierra.regar(Vector2i(5, 6))
	tierra.nuevo_dia()
	tierra.regar(Vector2i(5, 6))

	var otra := CultivosSim.new()
	otra.cargar(_por_json(tierra.guardar()), func(id: StringName) -> CultivoData: return FRESA if id == &"fresa" else null)
	assert_true(otra.esta_arada(Vector2i(3, 4)))
	assert_null(otra.parcela(Vector2i(3, 4)).cultivo)
	var p := otra.parcela(Vector2i(5, 6))
	assert_eq(p.cultivo, FRESA)
	assert_eq(p.dias, 1)
	assert_true(p.mojada)


func test_cargar_cultivos_borra_lo_que_habia() -> void:
	var tierra := CultivosSim.new()
	tierra.arar(Vector2i(1, 1))
	tierra.cargar([], func(_id: StringName) -> CultivoData: return null)
	assert_false(tierra.esta_arada(Vector2i(1, 1)))


func test_finca() -> void:
	var finca := FincaSim.new()
	finca.quitar("arbol:Arbol12")
	finca.colocar(Vector2i(8, 9), &"cerca")
	finca.golpear(FincaSim.clave_celda(Vector2i(2, 2)), 3)
	finca.desbloquear(&"terreno_norte")

	var otra := FincaSim.new()
	otra.cargar(_por_json(finca.guardar()))
	assert_true(otra.esta_quitado("arbol:Arbol12"))
	assert_eq(otra.colocado_en(Vector2i(8, 9)), &"cerca")
	assert_eq(otra.golpes(FincaSim.clave_celda(Vector2i(2, 2))), 1)
	assert_true(otra.esta_desbloqueado(&"terreno_norte"))


func test_relaciones() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 20, 10)
	rel.hablar(&"ines")
	rel.regalar(&"ines", &"hierbabuena", "ama")
	rel.relacion(&"ines").escenas_vistas["visita_1"] = true
	rel.relacion(&"ines").ultimas_lineas.append("¡Mija!")
	rel.banderas["sabe_de_lucero"] = true

	var otra := RelacionesSim.new()
	otra.agregar(&"ines", 0, 0)
	otra.cargar(_por_json(rel.guardar()))
	var r := otra.relacion(&"ines")
	assert_eq(r.carino, rel.relacion(&"ines").carino)
	assert_eq(r.confianza, 10)
	assert_eq(r.regalos_temporada.get(&"hierbabuena", 0), 1)
	assert_true(r.escenas_vistas.has("visita_1"))
	assert_eq(r.ultimas_lineas, ["¡Mija!"] as Array[String])
	assert_true(r.animos.has("gratitud"))
	assert_true(otra.banderas.get("sabe_de_lucero", false))


func test_relaciones_ignora_personajes_que_ya_no_existen() -> void:
	var otra := RelacionesSim.new()
	otra.cargar({"gente": {"fantasma": {"carino": 5}}})
	assert_null(otra.relacion(&"fantasma"))


func test_recolectables() -> void:
	var registro := RecolectablesSim.new()
	registro.cosechar("res://x.tscn:Mora", 12)
	var otro := RecolectablesSim.new()
	otro.cargar(_por_json(registro.guardar()))
	assert_false(otro.esta_lista("res://x.tscn:Mora", 13, 3))
	assert_true(otro.esta_lista("res://x.tscn:Mora", 15, 3))


# --- Animales en el guardado (versión 2) ---

const GUARDADO := preload("res://autoload/save_manager.gd")


func _partida_nueva() -> Node:
	var partida: Node = autofree(load("res://autoload/partida.gd").new())
	partida.animales.azar.seed = 7
	return partida


func test_partida_guarda_y_carga_los_animales() -> void:
	var partida := _partida_nueva()
	partida.animales.recibir(&"gallina", {"nombre": "Pinta"})
	partida.animales.recibir(&"gallina", {"nombre": "Copetona"})
	partida.animales.recibir(&"vaca", GUARDADO.LUCERO_REGALADA)
	partida.animales.gallinero.huevos = 2
	partida.animales.gallinero.agua = 3.0
	partida.animales.corral.leche = 5
	partida.animales.corral.calidad = &"buena"
	partida.animales.corral.vaca().salud = 0.75

	var otra := _partida_nueva()
	otra.cargar(_por_json(partida.guardar()))
	var gallinas: Array = otra.animales.gallinero.gallinas
	assert_eq(gallinas.size(), 2)
	assert_eq(gallinas[0].nombre, "Pinta")
	assert_eq(otra.animales.gallinero.huevos, 2)
	assert_almost_eq(otra.animales.gallinero.agua, 3.0, 0.001)
	var lucero: AnimalSim = otra.animales.corral.vaca()
	assert_not_null(lucero)
	assert_eq(lucero.nombre, "Lucero")
	assert_eq(lucero.dias_prenez, 7)
	assert_almost_eq(lucero.salud, 0.75, 0.001)
	assert_eq(otra.animales.corral.leche, 5)
	assert_eq(otra.animales.corral.calidad, &"buena")
	var nueva: AnimalSim = otra.animales.recibir(&"gallina")
	for animal in gallinas.slice(0, 2) + [lucero]:
		assert_ne(nueva.id, animal.id, "después de cargar no repite ids")


func test_cargar_partida_sin_animales_vacia_la_finca() -> void:
	var partida := _partida_nueva()
	partida.animales.recibir(&"gallina")
	partida.cargar({})
	assert_true(partida.animales.gallinero.esta_vacio())
	assert_null(partida.animales.corral.vaca())


func _guardado_v1(banderas := {}) -> Dictionary:
	return {
		"version": 1,
		"tiempo": {"fecha": {"dia": 3, "temporada": 0, "año": 1}, "minuto": 360},
		"partida": {"dinero": 800, "inventario": []},
		"gente": {"relaciones": {"banderas": banderas, "gente": {}}},
	}


func test_migrar_v1_sin_lucero_queda_sin_animales() -> void:
	var viejo := _guardado_v1()
	var nuevo: Dictionary = GUARDADO.migrar(viejo)
	assert_eq(int(nuevo["version"]), GUARDADO.VERSION)
	assert_eq(nuevo["partida"]["animales"], {})
	assert_eq(int(nuevo["partida"]["dinero"]), 800, "lo demás queda igual")
	assert_false(viejo["partida"].has("animales"), "no cambia el diccionario que recibe")

	var partida := _partida_nueva()
	partida.animales.recibir(&"gallina")
	partida.cargar(_por_json(nuevo["partida"]))
	assert_true(partida.animales.gallinero.esta_vacio())
	assert_null(partida.animales.corral.vaca())


func test_migrar_v1_con_lucero_regalada_la_devuelve_al_corral() -> void:
	var banderas := {CercaCorral.BANDERA_ARREGLADO: true, CercaCorral.BANDERA_LUCERO: true}
	var nuevo: Dictionary = GUARDADO.migrar(_por_json(_guardado_v1(banderas)))
	var partida := _partida_nueva()
	partida.cargar(_por_json(nuevo["partida"]))
	var lucero: AnimalSim = partida.animales.corral.vaca()
	assert_not_null(lucero, "la escena de la abuela no se repite: Lucero tiene que volver")
	assert_eq(lucero.nombre, "Lucero")
	assert_eq(lucero.raza, &"blanco_orejinegro")
	assert_true(lucero.esta_prenada())
	assert_eq(lucero.edad_dias, partida.animales.raza(&"blanco_orejinegro").edad_produccion_dias)
	assert_true(partida.animales.gallinero.esta_vacio())


func test_migrar_v1_sin_partida_no_falla() -> void:
	var nuevo: Dictionary = GUARDADO.migrar({"version": 1, "tiempo": {}})
	assert_eq(nuevo["partida"]["animales"], {})


func test_migrar_la_version_de_hoy_no_cambia_los_animales() -> void:
	var partida := _partida_nueva()
	partida.animales.recibir(&"gallina", {"nombre": "Pinta"})
	var hoy := {
		"version": GUARDADO.VERSION, "partida": _por_json(partida.guardar()),
		"gente": {"relaciones": {"banderas": {CercaCorral.BANDERA_LUCERO: true}}},
	}
	var nuevo: Dictionary = GUARDADO.migrar(hoy)
	assert_eq(nuevo["partida"]["animales"], hoy["partida"]["animales"])


func test_una_ranura_de_la_barra_vieja_carga_en_la_primera() -> void:
	var antes := Partida.guardar()
	var vieja: Dictionary = _por_json(antes)
	vieja["ranura"] = 9  # cuando la barra tenía 12 ranuras
	Partida.cargar(vieja)
	assert_eq(Partida.ranura, 0, "la ranura 10 ya no existe: queda la 1")
	vieja["ranura"] = Inventario.ESPACIOS_BARRA - 1
	Partida.cargar(vieja)
	assert_eq(Partida.ranura, Inventario.ESPACIOS_BARRA - 1, "la 5 sí se respeta")
	Partida.cargar(_por_json(antes))
