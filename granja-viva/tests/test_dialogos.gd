extends GutTest
## Pruebas de cómo se elige lo que dice cada personaje.

var dialogos: Dialogos
var azar: RandomNumberGenerator


func before_each() -> void:
	dialogos = Dialogos.new()
	dialogos.cargar_carpeta("res://data/dialogos/")
	azar = RandomNumberGenerator.new()
	azar.seed = 7


func _ctx(extra: Dictionary = {}) -> Dictionary:
	var ctx := {"corazones": 8, "confianza": 70, "animos": {}, "romance": "amigos", "temporada": "verano_grande",
		"clima": "sol", "hora": 9.0, "lugar": "casa_ines", "dia_semana": "lunes", "banderas": {"prologo_visto": true}}
	ctx.merge(extra, true)
	return ctx


func test_carga_los_dialogos_del_chat_de_personajes() -> void:
	for id in [&"ines", &"camila", &"aurelio"]:
		assert_true(dialogos.tiene(id), "falta %s" % id)


func test_condiciones() -> void:
	assert_true(Dialogos.cumple({"hora": [6, 12]}, _ctx()))
	assert_false(Dialogos.cumple({"hora": [12, 18]}, _ctx()))
	assert_true(Dialogos.cumple({"corazones_min": 8}, _ctx()))
	assert_false(Dialogos.cumple({"corazones_max": 4}, _ctx()))
	assert_true(Dialogos.cumple({"bandera": "prologo_visto"}, _ctx()))
	assert_false(Dialogos.cumple({"sin_bandera": "prologo_visto"}, _ctx()))
	assert_true(Dialogos.cumple({"animo": "molestia"}, _ctx({"animos": {"molestia": 1.0}})))
	assert_false(Dialogos.cumple({"condicion_rara": 1}, _ctx()), "una condición desconocida no se cumple")


func test_saludo_de_la_manana() -> void:
	var linea := dialogos.elegir_linea(&"ines", "saludo", _ctx(), [], azar)
	assert_eq(linea.get("id"), "ines_saludo_manana")


func test_gana_la_mas_especifica() -> void:
	var ctx := _ctx({"lugar": "plaza", "hora": 11.5})
	var linea := dialogos.elegir_linea(&"ines", "saludo", ctx, [], azar)
	assert_eq(linea.get("id"), "ines_saludo_banca", "la de la banca tiene lugar y hora")


func test_no_repite_las_ultimas() -> void:
	var dichas: Array = []
	for i in 3:
		var linea := dialogos.elegir_linea(&"ines", "charla", _ctx(), dichas, azar)
		assert_false(linea.get("id") in dichas)
		dichas.append(linea.get("id"))


func test_la_primera_escena_de_la_abuela_es_la_llegada() -> void:
	var escena := dialogos.escena_para(&"ines", _ctx({"banderas": {}}))
	assert_eq(escena.get("id"), "ines_llegada")
	# El encargo de la cerca es de la historia: no depende del cariño.
	var poco_carino := _ctx({"corazones": 2, "confianza": 10})
	assert_eq(dialogos.escena_para(&"ines", poco_carino).get("id"), "ines_encargo_corral")
	assert_true(dialogos.escena_para(&"ines", poco_carino, {"ines_encargo_corral": true}).is_empty(), "con el prólogo visto y poco cariño no hay escena de corazones")


func test_las_escenas_sin_condicion_no_se_abren_solas() -> void:
	var ctx := _ctx({"corazones": 10, "confianza": 100})
	var escena := dialogos.escena_para(&"aurelio", ctx, {"aurelio_primera_compra": true})
	assert_ne(escena.get("id"), "aurelio_primera_regateo")


func test_buscar_escena_por_id() -> void:
	assert_eq(dialogos.escena(&"aurelio", "aurelio_primera_regateo").get("id"), "aurelio_primera_regateo")


func test_todos_los_vecinos_tienen_lo_basico() -> void:
	var fichas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/personajes/personajes.json"))
	var tipos := ["saludo", "charla", "regalo_ama", "regalo_gusta", "regalo_neutro", "regalo_disgusta", "regalo_odia", "cumpleanos"]
	for clave in fichas:
		var id := StringName(clave)
		assert_true(dialogos.tiene(id), "%s no tiene diálogos" % id)
		for tipo in tipos:
			assert_false(dialogos.elegir_linea(id, tipo, _ctx({"corazones": 2}), [], azar).is_empty(), "%s no tiene %s" % [id, tipo])


func test_condicion_tiene_objeto() -> void:
	var con_leche := _ctx({"objetos": {"leche_buena": 3}})
	assert_true(Dialogos.cumple({"tiene_objeto": "leche_buena", "cantidad": 3}, con_leche))
	assert_true(Dialogos.cumple({"tiene_objeto": "leche_buena", "cantidad": 3.0}, con_leche), "el JSON trae decimales")
	assert_false(Dialogos.cumple({"tiene_objeto": "leche_buena", "cantidad": 4}, con_leche))
	assert_true(Dialogos.cumple({"tiene_objeto": "leche_buena"}, con_leche), "sin cantidad basta uno")
	assert_false(Dialogos.cumple({"tiene_objeto": "cuajo"}, con_leche))
	assert_false(Dialogos.cumple({"tiene_objeto": "leche_buena"}, _ctx()), "sin objetos en el contexto no se cumple")
	assert_false(Dialogos.cumple({"cantidad": 1}, con_leche), "cantidad sola no es una condición")


func test_ruperta_ensena_la_cuajada_cuando_le_llevan_tres_litros() -> void:
	var ctx := _ctx({"corazones": 3, "banderas": {"ruperta_lucero_vista": true}, "objetos": {"leche_buena": 2}})
	assert_ne(dialogos.escena_para(&"ruperta", ctx).get("id"), "ruperta_cuajada", "con 2 litros todavía no")
	ctx["objetos"] = {"leche_buena": 3}
	var escena := dialogos.escena_para(&"ruperta", ctx)
	assert_eq(escena.get("id"), "ruperta_cuajada")
	var quita: Dictionary = escena["pasos"][0].get("efectos", {})
	assert_eq(quita.get("quita_objeto"), "leche_buena", "se queda con la leche")
	assert_eq(Dialogos.cantidad_de(quita), 3)


func test_quitar_objetos_con_una_escena() -> void:
	var antes := Partida.inventario.guardar()
	Partida.inventario.agregar(&"leche_buena", 5)
	var tenia := Partida.inventario.cantidad(&"leche_buena")
	assert_eq(int(Gente.contexto_general()["objetos"].get("leche_buena", 0)), tenia, "el contexto sabe qué lleva Diana")
	Gente.aplicar_efectos(&"ruperta", {"quita_objeto": "leche_buena", "cantidad": 3.0})
	assert_eq(Partida.inventario.cantidad(&"leche_buena"), tenia - 3)
	Partida.inventario.cargar(antes)
