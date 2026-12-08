extends GutTest
## Pruebas de las charlas: lo que contesta Diana según lo que dijo el vecino, las
## réplicas, las despedidas y la memoria para no repetir.

const BANCO := """{
	"personaje": "diana",
	"tratos": {"ines": "abuela"},
	"respuestas": {
		"_": {"amable": ["General amable, {trato}."], "seria": ["General seria."]},
		"consejo": {
			"amable": ["Gracias por el consejo, {trato}.", "Lo anoto en la libreta."],
			"curiosa": [{"texto": "¿Y eso quién se lo enseñó?", "replica": "La vida, {diana}."}],
			"chistosa": ["Le voy a pagar matrícula."]
		}
	},
	"despedidas": [
		"Me voy yendo.",
		{"texto": "Que descanse, {trato}.", "cond": {"hora": [18, 24]}},
		{"texto": "No se moje.", "cond": {"clima": "lluvia"}}
	],
	"replicas": {
		"_": {"amable": ["Gracias a usted."], "chistosa": ["¡Ja!"]},
		"consejo": {"chistosa": ["La primera clase es gratis."]}
	},
	"comunes": []
}"""

var charla: CharlaSim
var azar: RandomNumberGenerator


func before_each() -> void:
	charla = CharlaSim.new()
	assert_true(charla.cargar_texto(BANCO))
	azar = RandomNumberGenerator.new()
	azar.seed = 3


func _ctx(extra: Dictionary = {}) -> Dictionary:
	var ctx := {"corazones": 5, "confianza": 50, "animos": {}, "romance": "amigos", "temporada": "verano_grande",
		"clima": "sol", "hora": 9.0, "lugar": "casa_ines", "dia_semana": "lunes", "banderas": {}}
	ctx.merge(extra, true)
	return ctx


func _textos(opciones: Array) -> Array:
	return opciones.map(func(o: Dictionary) -> String: return o["texto"])


func test_sin_respuestas_propias_usa_el_banco_del_tema() -> void:
	var opciones := charla.opciones({"tema": "consejo", "texto": "Riegue temprano."}, _ctx(), [], azar, "abuela")
	assert_eq(opciones.size(), 2)
	assert_eq(opciones[0]["tono"], "amable", "la primera siempre es la amable")
	assert_true(opciones[0]["texto"] in ["Gracias por el consejo, abuela.", "Lo anoto en la libreta."], "cambia {trato}: " + opciones[0]["texto"])
	assert_ne(opciones[1]["tono"], "amable", "la segunda es de otro tono")
	assert_true(opciones[1]["texto"] in ["¿Y eso quién se lo enseñó?", "Le voy a pagar matrícula."])
	for opcion: Dictionary in opciones:
		assert_eq(opcion["tema"], "consejo")
		assert_eq(opcion["accion"], "responder")


func test_la_respuesta_curiosa_trae_su_replica() -> void:
	for i in 20:
		var opciones := charla.opciones({"tema": "consejo"}, _ctx(), [], azar)
		if opciones[1]["tono"] == "curiosa":
			assert_eq(opciones[1].get("replica"), "La vida, {diana}.")
			return
	fail_test("nunca salió la curiosa")


func test_las_respuestas_propias_de_la_linea_ganan() -> void:
	var linea := {"tema": "pregunta", "texto": "¿Ya desayunó?", "respuestas": [
		{"texto": "Sí, abuela, un caldito.", "tono": "amable", "replica": "Así me gusta."},
		{"texto": "Todavía no, ¿me invita?", "tono": "chistosa", "efectos": {"carino": 1}},
	]}
	var opciones := charla.opciones(linea, _ctx(), [], azar)
	assert_eq(_textos(opciones), ["Sí, abuela, un caldito.", "Todavía no, ¿me invita?"])
	assert_eq(opciones[0]["replica"], "Así me gusta.")
	assert_eq(opciones[1]["efectos"], {"carino": 1}, "los efectos pasan a la opción")


func test_no_repite_lo_que_ya_dijo_hoy() -> void:
	var linea := {"tema": "consejo", "respuestas": [{"texto": "Propia amable.", "tono": "amable"}]}
	var opciones := charla.opciones(linea, _ctx(), ["Propia amable.", "Gracias por el consejo, abuela."], azar, "abuela")
	assert_eq(opciones[0]["texto"], "Lo anoto en la libreta.", "si ya la dijo, busca otra amable del tema")
	var todas := ["Gracias por el consejo.", "Lo anoto en la libreta.", "General amable."]
	opciones = charla.opciones({"tema": "consejo"}, _ctx(), todas, azar)
	assert_true(opciones[0]["texto"] in todas, "si no hay otra, repite antes que quedarse sin respuesta")
	assert_ne(opciones[0]["texto"], opciones[1]["texto"])


func test_un_tema_sin_banco_usa_el_general() -> void:
	var opciones := charla.opciones({"tema": "chisme"}, _ctx(), [], azar)
	assert_eq(_textos(opciones), ["General amable.", "General seria."], "sin trato se quita con su coma")


func test_tema_por_tipo() -> void:
	assert_eq(CharlaSim.tema_de({"tipo": "regalo_odia"}), "rechazo")
	assert_eq(CharlaSim.tema_de({"tipo": "saludo"}), "saludo")
	assert_eq(CharlaSim.tema_de({"tipo": "charla"}), "_")
	assert_eq(CharlaSim.tema_de({"tipo": "charla", "tema": "broma"}), "broma")


func test_despedida_segun_el_momento() -> void:
	assert_eq(charla.despedida(_ctx({"hora": 20.0}), [], azar, "abuela")["texto"], "Que descanse, abuela.")
	assert_eq(charla.despedida(_ctx({"clima": "lluvia"}), [], azar)["texto"], "No se moje.")
	assert_eq(charla.despedida(_ctx(), [], azar)["texto"], "Me voy yendo.")
	assert_eq(charla.despedida(_ctx({"clima": "lluvia"}), ["No se moje."], azar)["texto"], "Me voy yendo.", "no la repite el mismo día")
	assert_eq(charla.despedida(_ctx(), [], azar)["accion"], "adios")


func test_replica_general_por_tema_y_tono() -> void:
	assert_eq(charla.replica_general("consejo", "chistosa", _ctx(), [], azar), "La primera clase es gratis.")
	assert_eq(charla.replica_general("consejo", "chistosa", _ctx(), ["La primera clase es gratis."], azar), "¡Ja!", "si ya la dijo, la general")
	assert_eq(charla.replica_general("consejo", "amable", _ctx(), [], azar, true), "", "solo del tema: no hay")
	assert_eq(charla.replica_general("broma", "seria", _ctx(), [], azar), "")


func test_condiciones_de_tono_y_tema() -> void:
	assert_true(Dialogos.cumple({"tono": "chistosa", "tema": "broma"}, _ctx({"tono": "chistosa", "tema": "broma"})))
	assert_false(Dialogos.cumple({"tono": "chistosa"}, _ctx({"tono": "amable"})))
	assert_false(Dialogos.cumple({"tema": "broma"}, _ctx()), "fuera de una réplica no hay tema")


# --- Rotación de las líneas de un vecino

const VECINO := """{"personaje": "pepe", "lineas": [
	{"id": "pepe_charla_1", "tipo": "charla", "texto": "Uno."},
	{"id": "pepe_charla_2", "tipo": "charla", "texto": "Dos."},
	{"id": "pepe_charla_3", "tipo": "charla", "texto": "Tres.", "cond": {"hora": [6, 12]}},
	{"id": "pepe_saludo", "tipo": "saludo", "texto": "Hola."},
	{"id": "pepe_saludo_lluvia", "tipo": "saludo", "texto": "Qué aguacero.", "cond": {"clima": "lluvia"}}
]}"""


func _dialogos() -> Dialogos:
	var d := Dialogos.new()
	d.cargar_texto(&"pepe", VECINO)
	return d


func test_no_repite_una_charla_hasta_decir_las_demas() -> void:
	var d := _dialogos()
	var dichas := {}
	var vistas := []
	for dia in 3:
		var linea := d.elegir_linea(&"pepe", "charla", _ctx(), [], azar, dichas, 10 + dia)
		assert_false(linea["id"] in vistas, "día %d repitió %s" % [dia, linea["id"]])
		vistas.append(linea["id"])
		dichas[linea["id"]] = 10 + dia
	assert_eq(vistas.size(), 3, "dijo las tres, aunque la de la hora es más específica")
	var cuarta := d.elegir_linea(&"pepe", "charla", _ctx(), [], azar, dichas, 13)
	assert_eq(cuarta["id"], vistas[0], "cuando ya dijo todas, vuelve la que hace más tiempo no dice")


func test_despues_de_unos_dias_una_charla_vuelve_a_ser_nueva() -> void:
	var dichas := {"pepe_charla_1": 1, "pepe_charla_2": 20, "pepe_charla_3": 20}
	var nuevas := Dialogos.menos_recientes(_dialogos().lineas_que_cumplen(&"pepe", "charla", _ctx()), dichas, 1 + Dialogos.DIAS_SIN_REPETIR)
	assert_eq(nuevas.map(func(l: Dictionary) -> String: return l["id"]), ["pepe_charla_1"])


func test_en_el_saludo_manda_el_momento() -> void:
	var d := _dialogos()
	var lluvia := _ctx({"clima": "lluvia"})
	var dichas := {"pepe_saludo_lluvia": 5}
	assert_eq(d.elegir_linea(&"pepe", "saludo", lluvia, [], azar, dichas, 6)["id"], "pepe_saludo_lluvia", "aunque lo dijo ayer, con lluvia gana el de lluvia")


func test_las_lineas_comunes() -> void:
	var d := _dialogos()
	d.cargar_comunes("""{"comunes": [
		{"id": "comun_reencuentro", "tipo": "reencuentro", "texto": "¿Otra vez?"},
		{"id": "comun_saludo_cualquiera", "tipo": "saludo", "texto": "Buenas."},
		{"id": "comun_saludo_noche", "tipo": "saludo", "texto": "Buenas noches.", "cond": {"hora": [18, 24]}}
	]}""")
	assert_eq(d.elegir_linea(&"pepe", "reencuentro", _ctx(), [], azar)["id"], "comun_reencuentro", "si el vecino no tiene, dice la común")
	assert_eq(d.elegir_linea(&"nadie", "reencuentro", _ctx(), [], azar)["id"], "comun_reencuentro", "un vecino sin archivo también")
	assert_eq(d.elegir_linea(&"pepe", "saludo", _ctx({"hora": 20.0}), [], azar)["id"], "comun_saludo_noche", "la común más específica le gana a su saludo sin condiciones")
	for i in 10:
		assert_ne(d.elegir_linea(&"pepe", "saludo", _ctx(), [], azar)["id"], "comun_saludo_cualquiera", "la común sin condiciones no le quita el saludo")


func test_el_banco_de_diana_de_verdad() -> void:
	var real := CharlaSim.new()
	assert_true(real.cargar_archivo(), "diana.json se lee")
	assert_eq(real.trato(&"ines"), "abuela")
	var fichas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/personajes/personajes.json"))
	for id in fichas:
		assert_ne(real.trato(StringName(id)), "", "falta el trato de %s" % id)
	for tema in CharlaSim.TEMAS:
		var opciones := real.opciones({"tema": tema}, _ctx(), [], azar, "abuela")
		assert_eq(opciones.size(), 2, tema)
		assert_eq(opciones[0]["tono"], "amable", tema)
		assert_ne(opciones[1]["tono"], "amable", tema)
		assert_false(opciones[0]["texto"].contains("{"), "%s quedó con una marca: %s" % [tema, opciones[0]["texto"]])


# --- La memoria en la relación

func test_la_memoria_se_guarda_y_se_borra_la_del_dia() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 80, 70)
	var r := rel.relacion(&"ines")
	r.lineas_dichas["ines_charla_libreta"] = 12
	r.frases_hoy.append("Gracias, abuela.")
	var otra := RelacionesSim.new()
	otra.agregar(&"ines", 0, 0)
	otra.cargar(JSON.parse_string(JSON.stringify(rel.guardar())))
	assert_eq(otra.relacion(&"ines").lineas_dichas, {"ines_charla_libreta": 12}, "el JSON trae decimales: vuelven a int")
	assert_eq(otra.relacion(&"ines").frases_hoy, ["Gracias, abuela."] as Array[String])
	rel.nuevo_dia()
	assert_true(r.frases_hoy.is_empty(), "al otro día puede volver a decir lo mismo")
	assert_false(r.lineas_dichas.is_empty(), "pero las charlas se siguen recordando")


func test_una_partida_vieja_carga_sin_memoria() -> void:
	var rel := RelacionesSim.new()
	rel.agregar(&"ines", 80, 70)
	var vieja := rel.guardar()
	vieja["gente"]["ines"].erase("lineas_dichas")
	vieja["gente"]["ines"].erase("frases_hoy")
	rel.relacion(&"ines").lineas_dichas["x"] = 1
	rel.cargar(vieja)
	assert_true(rel.relacion(&"ines").lineas_dichas.is_empty())
	assert_true(rel.relacion(&"ines").frases_hoy.is_empty())


# --- Con el autoload Gente (los datos de verdad)

func test_responder_amable_suma_carino_una_vez_y_el_vecino_contesta() -> void:
	var antes := Gente.relaciones.guardar()
	var r := Gente.relaciones.relacion(&"camila")
	r.amable_hoy = false
	var carino := r.carino
	var linea := Gente.decir_linea(&"camila", "charla")
	var opciones := Gente.respuestas_de_diana(&"camila", linea)
	assert_eq(opciones.size(), 3, "la doctora no tiene tienda: amable, otra y despedirse")
	assert_eq(opciones[2]["accion"], "adios", "despedirse siempre está")
	var replica := Gente.responder(&"camila", opciones[0])
	assert_ne(replica, "", "el vecino contesta algo")
	assert_false(replica.contains("{diana}"))
	assert_eq(r.carino, carino + RelacionesSim.POR_AMABILIDAD, "la amable suma cariño")
	assert_true(opciones[0]["texto"] in r.frases_hoy, "Diana recuerda lo que dijo hoy")
	Gente.responder(&"camila", Gente.respuestas_de_diana(&"camila", linea)[0])
	assert_eq(r.carino, carino + RelacionesSim.POR_AMABILIDAD, "solo una vez al día")
	var otra := Gente.respuestas_de_diana(&"camila", linea)
	assert_false(opciones[0]["texto"] == otra[0]["texto"] and opciones[1]["texto"] == otra[1]["texto"], "no le ofrece lo mismo otra vez")
	Gente.relaciones.cargar(antes)


func test_decir_linea_recuerda_el_dia() -> void:
	var antes := Gente.relaciones.guardar()
	var linea := Gente.decir_linea(&"efrain", "charla")
	assert_true(linea.has("id"))
	assert_eq(Gente.relaciones.relacion(&"efrain").lineas_dichas.get(linea["id"]), TimeManager.fecha.dia_total())
	Gente.relaciones.cargar(antes)


# --- Saludos y despedidas según cómo está Diana y el día del vecino

func test_condiciones_de_diana_y_del_cumpleanos() -> void:
	assert_true(Dialogos.cumple({"energia_max": 0.25}, _ctx({"energia": 0.2})))
	assert_false(Dialogos.cumple({"energia_max": 0.25}, _ctx({"energia": 0.8})))
	assert_false(Dialogos.cumple({"energia_max": 0.25}, _ctx()), "sin dato, Diana está descansada")
	assert_true(Dialogos.cumple({"vida_max": 0.5}, _ctx({"vida": 0.4})))
	assert_false(Dialogos.cumple({"vida_max": 0.5}, _ctx({"vida": 1.0})))
	assert_true(Dialogos.cumple({"cumpleanos": true}, _ctx({"cumpleanos": true})))
	assert_false(Dialogos.cumple({"cumpleanos": true}, _ctx()))
	assert_true(Dialogos.cumple({"cumpleanos": false}, _ctx()))


func test_el_cumpleanos_y_el_cansancio_mandan_en_el_saludo() -> void:
	var d := Dialogos.new()
	d.cargar_texto(&"pepe", """{"personaje": "pepe", "lineas": [
		{"id": "pepe_saludo_tejo", "tipo": "saludo", "texto": "Al tejo.", "cond": {"lugar": "cancha_tejo", "hora": [18, 22]}},
		{"id": "pepe_saludo_noche", "tipo": "saludo", "texto": "Buenas noches.", "cond": {"hora": [18, 24]}},
		{"id": "pepe_saludo_cansada", "tipo": "saludo", "texto": "¿Y esa cara?", "cond": {"energia_max": 0.25}},
		{"id": "pepe_saludo_cumple", "tipo": "saludo", "texto": "¡Hoy cumplo!", "cond": {"cumpleanos": true}}
	]}""")
	var noche := {"hora": 20.0}
	assert_eq(d.elegir_linea(&"pepe", "saludo", _ctx(noche.merged({"energia": 0.1})), [], azar)["id"], "pepe_saludo_cansada", "cansada le gana a la hora")
	var tejo := _ctx({"hora": 20.0, "lugar": "cancha_tejo", "cumpleanos": true, "energia": 0.1})
	assert_eq(d.elegir_linea(&"pepe", "saludo", tejo, [], azar)["id"], "pepe_saludo_cumple", "el cumpleaños le gana a todo")


func test_diana_se_despide_segun_como_esta() -> void:
	var real := CharlaSim.new()
	assert_true(real.cargar_archivo())
	for i in 5:
		var cansada: String = real.despedida(_ctx({"hora": 20.0, "energia": 0.1}), [], azar, "abuela")["texto"]
		assert_true(cansada.contains("descansar") or cansada.contains("revivo"), "cansada: " + cansada)
		var cumple: String = real.despedida(_ctx({"cumpleanos": true}), [], azar, "abuela")["texto"]
		assert_true(cumple.contains("cumpleaños"), "cumpleaños: " + cumple)
	var saludo := real.opciones({"tema": "saludo"}, _ctx({"cumpleanos": true}), [], azar, "abuela")
	assert_eq(saludo[0]["texto"], "¡Feliz cumpleaños, abuela! Que cumpla muchos más.", "el día del cumpleaños Diana lo felicita")


func test_el_contexto_sabe_como_esta_diana() -> void:
	var ctx := Gente.contexto(&"ines")
	assert_true(ctx.has("energia") and ctx.has("vida") and ctx.has("cumpleanos"))
	assert_between(float(ctx["energia"]), 0.0, 1.0)
	assert_between(float(ctx["vida"]), 0.0, 1.0)
	assert_eq(ctx["cumpleanos"], Gente.es_cumpleanos(&"ines"))
