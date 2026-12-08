extends GutTest
## Pruebas de la radio comunitaria: cómo arma la emisión con radio.json (cargado
## desde texto) y qué dice cuando falta el archivo o un tipo de línea.

## El precio llega solo con el número: las líneas dicen "{precio} Duraznos".
const PRECIOS := [{"producto": "Fríjol", "precio": "15"}, {"producto": "Huevo", "precio": "12"}]
const MARCAS := {"dia": 5, "temporada": "Primeras lluvias"}

const JSON_RADIO := """{"lineas": [
	{"id": "saludo_1", "tipo": "saludo", "texto": "Buenos días, vereda. Hoy es el día {dia} de {temporada}."},
	{"id": "pron_sol", "tipo": "pronostico", "texto": "Mañana, solecito.", "cond": {"clima_manana": "sol"}},
	{"id": "pron_lluvia", "tipo": "pronostico", "texto": "Mañana llueve, guarden la ropa.", "cond": {"clima_manana": "lluvia"}},
	{"id": "pron_lluvia_lluvias", "tipo": "pronostico", "texto": "Siguen las lluvias.", "cond": {"clima_manana": "lluvia", "temporada": "segundas_lluvias"}},
	{"id": "precio_1", "tipo": "precios", "texto": "El {producto} está a {precio}."},
	{"id": "precio_2", "tipo": "precios", "texto": "Por el {producto} pagan {precio}."},
	{"id": "noticia_1", "tipo": "noticia", "texto": "La Junta se reúne el domingo.", "peso": 2},
	{"id": "cierre_1", "tipo": "cierre", "texto": "Hasta mañana, Los Chorros."}
]}"""

var radio: RadioSim
var azar: RandomNumberGenerator


func before_each() -> void:
	radio = RadioSim.new()
	azar = RandomNumberGenerator.new()
	azar.seed = 3


func _ctx(extra: Dictionary = {}) -> Dictionary:
	var ctx := {"temporada": "primeras_lluvias", "clima": "sol", "clima_manana": "sol", "hora": 7.0,
		"dia_semana": "lunes", "banderas": {}}
	ctx.merge(extra, true)
	return ctx


func test_la_emision_va_en_orden_con_un_precio_por_producto() -> void:
	assert_true(radio.cargar_texto(JSON_RADIO))
	var lineas := radio.transmision(_ctx(), PRECIOS, MARCAS, azar)
	assert_eq(lineas.size(), 3 + PRECIOS.size() + 1)
	assert_eq(lineas[0], "Buenos días, vereda. Hoy es el día 5 de Primeras lluvias.")
	assert_eq(lineas[1], "Mañana, solecito.")
	assert_true(lineas[2].contains("Fríjol") and lineas[2].contains("15"), lineas[2])
	assert_true(lineas[3].contains("Huevo") and lineas[3].contains("12"), lineas[3])
	assert_ne(lineas[2].replace("Fríjol", "").replace("15", ""), lineas[3].replace("Huevo", "").replace("12", ""), "no repite la misma frase de precios")
	assert_eq(lineas[4], "La Junta se reúne el domingo.")
	assert_eq(lineas[5], "Hasta mañana, Los Chorros.")


func test_el_pronostico_sigue_el_clima_de_mañana() -> void:
	radio.cargar_texto(JSON_RADIO)
	assert_eq(radio.transmision(_ctx({"clima_manana": "lluvia"}), [], MARCAS, azar)[1], "Mañana llueve, guarden la ropa.")
	var en_lluvias := _ctx({"clima_manana": "lluvia", "temporada": "segundas_lluvias"})
	assert_eq(radio.transmision(en_lluvias, [], MARCAS, azar)[1], "Siguen las lluvias.", "gana la más específica")


func test_condicion_clima_manana_en_los_dialogos() -> void:
	assert_true(Dialogos.cumple({"clima_manana": "lluvia"}, _ctx({"clima_manana": "lluvia"})))
	assert_false(Dialogos.cumple({"clima_manana": "lluvia"}, _ctx()))
	assert_false(Dialogos.cumple({"clima_manana": "lluvia"}, {}), "sin pronóstico no se cumple")


func test_sin_archivo_usa_las_frases_de_respaldo() -> void:
	assert_false(radio.cargar_archivo("res://data/radio/no_existe.json"))
	var lineas := radio.transmision(_ctx({"clima_manana": "lluvia"}), PRECIOS, MARCAS, azar)
	assert_eq(lineas.size(), 5 + PRECIOS.size() - 1)
	assert_eq(lineas[0], RadioSim.RESPALDO["saludo"])
	assert_eq(lineas[1], RadioSim.RESPALDO_PRONOSTICO["lluvia"])
	assert_eq(lineas[2], "Fríjol: 15 Duraznos.")
	assert_eq(lineas[-1], RadioSim.RESPALDO["cierre"])
	for linea in lineas:
		assert_false(linea.is_empty() or linea.contains("{"), "línea vacía o con marcas: '%s'" % linea)


func test_mal_escrito_tambien_usa_el_respaldo() -> void:
	assert_false(radio.cargar_texto("{esto no es json"))
	assert_false(radio.cargar_texto("[1, 2]"))
	assert_false(radio.cargar_texto("{\"otra\": []}"))
	assert_eq(radio.transmision(_ctx(), [], MARCAS, azar)[0], RadioSim.RESPALDO["saludo"])


func test_si_falta_un_tipo_solo_ese_usa_el_respaldo() -> void:
	radio.cargar_texto("""{"lineas": [{"id": "s", "tipo": "saludo", "texto": "¡Arriba, Los Chorros!"}]}""")
	var lineas := radio.transmision(_ctx({"clima_manana": "nublado"}), [], MARCAS, azar)
	assert_eq(lineas[0], "¡Arriba, Los Chorros!")
	assert_eq(lineas[1], RadioSim.RESPALDO_PRONOSTICO["nublado"])
	assert_eq(lineas[-2], RadioSim.RESPALDO["noticia"])
	assert_false(radio.tiene_tipo("noticia", _ctx()))
	assert_true(radio.tiene_tipo("saludo", _ctx()))


func test_la_misma_semilla_da_la_misma_emision() -> void:
	radio.cargar_texto(JSON_RADIO)
	var otro := RandomNumberGenerator.new()
	otro.seed = 3
	assert_eq(radio.transmision(_ctx(), PRECIOS, MARCAS, azar), radio.transmision(_ctx(), PRECIOS, MARCAS, otro))


func test_preparar_cambia_las_marcas() -> void:
	var texto := RadioSim.preparar("{producto} a {precio}, día {dia} de {temporada}. {diana}", {"producto": "Papa", "precio": "9 Dz", "dia": 3, "temporada": "Veranillo"})
	assert_eq(texto, "Papa a 9 Dz, día 3 de Veranillo. {diana}")


# --- Precios de data/items ---

func _items() -> Array:
	var lista := []
	for archivo in ResourceLoader.list_directory("res://data/items/"):
		if archivo.ends_with(".tres"):
			lista.append(load("res://data/items/" + archivo))
	return lista


func test_elige_de_2_a_3_productos_con_su_precio_de_venta() -> void:
	var items := _items()
	for i in 30:
		var precios := RadioSim.elegir_precios(items, azar)
		assert_between(precios.size(), RadioSim.MIN_PRECIOS, RadioSim.MAX_PRECIOS)
		var ids := []
		for p: Dictionary in precios:
			var ficha: ItemData = load("res://data/items/%s.tres" % p["id"])
			assert_eq(ficha.tipo, ItemData.Tipo.PRODUCTO, "%s no es un producto" % p["id"])
			assert_eq(p["precio"], ficha.precio_venta)
			assert_eq(p["producto"], ficha.nombre)
			assert_does_not_have(ids, p["id"], "repite %s" % p["id"])
			ids.append(p["id"])


func test_sin_productos_no_hay_precios() -> void:
	assert_eq(RadioSim.elegir_precios([], azar), [])


func test_el_radio_json_del_juego_se_lee_si_ya_existe() -> void:
	if not FileAccess.file_exists(RadioSim.ARCHIVO):
		pass_test("data/radio/radio.json todavía no existe: la radio usa el respaldo")
		return
	assert_true(radio.cargar_archivo(), "radio.json está mal escrito")
	for linea in radio.transmision(_ctx(), PRECIOS, MARCAS, azar):
		assert_false(linea.is_empty(), "una línea quedó vacía")


# --- Rotación: que no repita siempre lo mismo ---

const JSON_ROTACION := """{"lineas": [
	{"id": "saludo_1", "tipo": "saludo", "texto": "Buenos días."},
	{"id": "saludo_2", "tipo": "saludo", "texto": "Arriba, vereda."},
	{"id": "noticia_a", "tipo": "noticia", "texto": "A"},
	{"id": "noticia_b", "tipo": "noticia", "texto": "B"},
	{"id": "noticia_c", "tipo": "noticia", "texto": "C"},
	{"id": "noticia_lucero", "tipo": "noticia", "texto": "Llegó Lucero.", "cond": {"bandera": "lucero_regalada"}},
	{"id": "cierre_1", "tipo": "cierre", "texto": "Chao."}
]}"""


## La noticia de cada uno de [param dias] días seguidos (empezando en el 10).
## Es la penúltima línea: sin precios, antes va la de relleno.
func _noticias(dias: int, ctx: Dictionary, desde := 10) -> Array:
	var dichas := []
	for dia in range(desde, desde + dias):
		dichas.append(radio.transmision(ctx, [], MARCAS, azar, dia)[-2])
	return dichas


func test_las_noticias_rotan_sin_repetir_hasta_oirlas_todas() -> void:
	radio.cargar_texto(JSON_ROTACION)
	var noticias := _noticias(3, _ctx())
	noticias.sort()
	assert_eq(noticias, ["A", "B", "C"], "tres días, tres noticias distintas")
	var cuarta: String = radio.transmision(_ctx(), [], MARCAS, azar, 13)[-2]
	assert_true(cuarta in ["A", "B", "C"], "después vuelve a empezar")
	assert_ne(_noticias(1, _ctx(), 14)[0], cuarta, "y no repite la de ayer")


func test_los_saludos_tambien_rotan() -> void:
	radio.cargar_texto(JSON_ROTACION)
	var lunes := radio.transmision(_ctx(), [], MARCAS, azar, 1)[0]
	var martes := radio.transmision(_ctx(), [], MARCAS, azar, 2)[0]
	assert_ne(lunes, martes)


func test_una_noticia_nueva_sale_primero_y_respeta_su_bandera() -> void:
	radio.cargar_texto(JSON_ROTACION)
	assert_false("Llegó Lucero." in _noticias(3, _ctx()), "sin la bandera no se dice")
	var con_lucero := _ctx({"banderas": {"lucero_regalada": true}})
	assert_eq(_noticias(1, con_lucero, 13)[0], "Llegó Lucero.", "la noticia nueva sale apenas se cumple")
	assert_ne(_noticias(1, con_lucero, 14)[0], "Llegó Lucero.", "y al otro día rota con las demás")


func test_sin_dia_no_recuerda_nada() -> void:
	radio.cargar_texto(JSON_ROTACION)
	radio.transmision(_ctx(), [], MARCAS, azar)
	assert_eq(radio.escuchadas, {})


func test_la_emision_del_dia_es_la_misma_todo_el_dia() -> void:
	radio.cargar_texto(JSON_ROTACION)
	var manana := radio.emision_del_dia(5, _ctx(), [], MARCAS, azar)
	var tarde := radio.emision_del_dia(5, _ctx({"banderas": {"lucero_regalada": true}}), [], MARCAS, azar)
	assert_eq(tarde, manana, "aunque cambie algo en el día, la emisión no cambia")
	assert_ne(radio.emision_del_dia(6, _ctx(), [], MARCAS, azar)[-2], manana[-2], "al otro día hay otra noticia")


func test_lo_escuchado_se_guarda_y_una_partida_vieja_empieza_en_blanco() -> void:
	radio.cargar_texto(JSON_ROTACION)
	radio.transmision(_ctx(), [], MARCAS, azar, 4)
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(radio.guardar()))
	var otra := RadioSim.new()
	otra.cargar(guardado)
	assert_eq(otra.escuchadas, radio.escuchadas)
	assert_typeof(otra.escuchadas.values()[0], TYPE_INT)
	otra.cargar({})
	assert_eq(otra.escuchadas, {})


func test_en_el_radio_json_del_juego_las_noticias_de_una_semana_no_se_repiten() -> void:
	if not FileAccess.file_exists(RadioSim.ARCHIVO):
		pass_test("data/radio/radio.json todavía no existe")
		return
	radio.cargar_archivo()
	var noticias := _noticias(7, _ctx({"temporada": "veranillo"}))
	var distintas := {}
	for n in noticias:
		distintas[n] = true
	assert_eq(distintas.size(), 7, "siete días, siete noticias distintas")


# --- Solo lo que Diana conoce y no es baratísimo ---

func test_solo_anuncia_lo_que_diana_conoce() -> void:
	var items := _items()
	var conocidos := {"frijol": true, "huevo": true}
	for i in 20:
		for p: Dictionary in RadioSim.elegir_precios(items, azar, conocidos, 5):
			assert_has(["frijol", "huevo"], String(p["id"]))
	assert_eq(RadioSim.elegir_precios(items, azar, {}, 5), [], "si no conoce nada, no hay precios")


func test_nunca_anuncia_lo_baratisimo() -> void:
	var items := _items()
	var todos := {}
	for ficha: ItemData in items:
		todos[String(ficha.id)] = true
	for i in 30:
		for p: Dictionary in RadioSim.elegir_precios(items, azar, todos, 5):
			assert_gte(int(p["precio"]), 5, "%s vale menos de 5" % p["id"])
	var economia: EconomiaData = load("res://data/economia/economia.tres")
	assert_eq(economia.precio_minimo_radio, 5, "el umbral está en economia.tres")


func test_sin_precios_dice_la_linea_de_relleno() -> void:
	assert_true(radio.cargar_texto(JSON_RADIO))
	var lineas := radio.transmision(_ctx(), [], MARCAS, azar)
	assert_eq(lineas.size(), 5, "saludo, pronóstico, relleno, noticia y cierre")
	assert_eq(lineas[2], RadioSim.RESPALDO[RadioSim.SIN_PRECIOS], "sin línea en el archivo usa la de respaldo")
	radio.cargar_texto(JSON_RADIO.replace('{"id": "cierre_1"', '{"id": "relleno_1", "tipo": "sin_precios", "texto": "Hoy no hay precios."},\n\t{"id": "cierre_1"'))
	assert_eq(radio.transmision(_ctx(), [], MARCAS, azar)[2], "Hoy no hay precios.")


func test_el_radio_json_del_juego_trae_relleno_para_cuando_no_hay_precios() -> void:
	assert_true(radio.cargar_archivo())
	assert_true(radio.tiene_tipo(RadioSim.SIN_PRECIOS, _ctx()))
