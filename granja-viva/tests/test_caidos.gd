extends GutTest
## Lo que no cabe en la mochila cae al suelo (CaidosSim) y se recoge después.

const FINCA := "res://scenes/world/finca.tscn"
const RIO := "res://scenes/world/rio.tscn"

var caidos: CaidosSim
var _mochila_antes: Array
var _caidos_antes: Array
var _mapa_antes: String


func before_each() -> void:
	caidos = CaidosSim.new()
	_mochila_antes = Partida.inventario.guardar()
	_caidos_antes = Partida.caidos.guardar()
	_mapa_antes = Partida.mapa_actual


func after_each() -> void:
	Partida.inventario.cargar(_mochila_antes)
	Partida.caidos.cargar(_caidos_antes)
	Partida.mapa_actual = _mapa_antes


## Una Diana de mentiras en el grupo "jugador", en [param donde].
func _diana(donde: Vector2) -> Node2D:
	var diana := Node2D.new()
	diana.add_to_group(&"jugador")
	add_child_autofree(diana)
	diana.global_position = donde
	return diana


func _llenar_mochila() -> void:
	Partida.inventario.agregar(&"piedra", Inventario.ESPACIOS * Inventario.PILA_MAXIMA)


func test_soltar_deja_un_montoncito_junto_a_diana() -> void:
	watch_signals(caidos)
	var uid := caidos.soltar(FINCA, Vector2(100, 100), &"lena", 3)
	var m := caidos.buscar(uid)
	assert_eq(m["item"], "lena")
	assert_eq(m["cantidad"], 3)
	assert_eq(m["mapa"], FINCA)
	var donde := CaidosSim.posicion(m)
	assert_lt(donde.distance_to(Vector2(100, 100)), 30.0, "cae junto a Diana")
	assert_ne(donde, Vector2(100, 100), "y no justo debajo de ella")
	assert_signal_emitted_with_parameters(caidos, "cambio", [uid])


func test_lo_mismo_cerca_se_junta_y_lo_distinto_no_se_encima() -> void:
	var a := caidos.soltar(FINCA, Vector2(100, 100), &"lena", 3)
	var b := caidos.soltar(FINCA, Vector2(104, 100), &"lena", 2)
	assert_eq(a, b, "la leña se suma al montoncito de leña")
	assert_eq(caidos.buscar(a)["cantidad"], 5)
	var c := caidos.soltar(FINCA, Vector2(100, 100), &"piedra", 2)
	assert_ne(c, a)
	assert_gte(CaidosSim.posicion(caidos.buscar(a)).distance_to(CaidosSim.posicion(caidos.buscar(c))), CaidosSim.SEPARACION)
	var d := caidos.soltar(RIO, Vector2(100, 100), &"lena", 1)
	assert_ne(d, a, "en otro mapa es otro montoncito")
	assert_eq(caidos.en_mapa(FINCA).size(), 2)
	assert_eq(caidos.en_mapa(RIO).size(), 1)
	assert_eq(caidos.cantidad(&"lena"), 6)


func test_recoger_saca_lo_que_se_pida_y_al_final_lo_borra() -> void:
	var uid := caidos.soltar(FINCA, Vector2.ZERO, &"miel", 4)
	watch_signals(caidos)
	assert_eq(caidos.recoger(uid, 3), 3)
	assert_eq(caidos.buscar(uid)["cantidad"], 1)
	assert_eq(caidos.recoger(uid, 5), 1, "no saca más de lo que hay")
	assert_true(caidos.buscar(uid).is_empty())
	assert_signal_emitted_with_parameters(caidos, "recogido", [uid])
	assert_eq(caidos.recoger(uid, 1), 0)


func test_se_guarda_y_se_carga() -> void:
	caidos.soltar(FINCA, Vector2(40, 60), &"colino_platano", 2)
	caidos.soltar(RIO, Vector2(10, 20), &"trucha", 1)
	var datos: Variant = JSON.parse_string(JSON.stringify(caidos.guardar()))
	var otro := CaidosSim.new()
	otro.cargar(datos)
	assert_eq(otro.todos().size(), 2)
	var m: Dictionary = otro.en_mapa(FINCA)[0]
	assert_eq(m["item"], "colino_platano")
	assert_eq(m["cantidad"], 2)
	assert_typeof(m["cantidad"], TYPE_INT)
	assert_almost_eq(CaidosSim.posicion(m), CaidosSim.posicion(caidos.en_mapa(FINCA)[0]), Vector2.ONE * 0.01)


func test_una_partida_vieja_carga_con_el_suelo_limpio() -> void:
	caidos.soltar(FINCA, Vector2.ZERO, &"lena", 1)
	caidos.cargar(null)
	assert_true(caidos.todos().is_empty())
	caidos.cargar([{"item": "", "cantidad": 2}, {"item": "lena", "cantidad": 0}, "basura"])
	assert_true(caidos.todos().is_empty(), "lo dañado se ignora")


func test_partida_los_guarda() -> void:
	Partida.caidos.cargar([])
	Partida.caidos.soltar(FINCA, Vector2.ZERO, &"lena", 2)
	var guardado: Dictionary = Partida.guardar()
	assert_true(guardado.has("caidos"))
	assert_eq(guardado["caidos"].size(), 1)
	assert_eq(guardado["caidos"][0]["item"], "lena")


func test_dar_con_la_mochila_llena_lo_deja_en_el_suelo() -> void:
	Partida.mapa_actual = FINCA
	_diana(Vector2(200, 200))
	_llenar_mochila()
	var mensajes: Array[String] = []
	var anotar := func(texto: String) -> void: mensajes.append(texto)
	EventBus.mensaje.connect(anotar)
	var sobran := Partida.dar(&"colino_platano", 2)
	EventBus.mensaje.disconnect(anotar)
	assert_eq(sobran, 2, "no cupo en la mochila")
	assert_eq(Partida.caidos.cantidad(&"colino_platano"), 2, "pero no se perdió")
	var m: Dictionary = Partida.caidos.en_mapa(FINCA)[0]
	assert_lt(CaidosSim.posicion(m).distance_to(Vector2(200, 200)), 30.0)
	assert_has(mensajes, Partida.MENSAJE_AL_SUELO)
	assert_true(Partida.cabe_o_cae(&"huevo", 5), "con Diana en un mapa todo cabe o cae")


func test_recoger_del_suelo_mete_lo_que_quepa() -> void:
	Partida.mapa_actual = FINCA
	_diana(Vector2(200, 200))
	_llenar_mochila()
	Partida.dar(&"lena", 3)
	var uid: int = Partida.caidos.en_mapa(FINCA)[0]["uid"]
	assert_eq(Partida.recoger_del_suelo(uid), 0, "con la mochila llena no recoge nada")
	# Se hace espacio para dos leñas: una pila de piedras queda en 97.
	Partida.inventario.quitar(&"piedra", 2)
	Partida.inventario.agregar(&"lena", 0)
	var antes := Partida.inventario.cantidad(&"lena")
	var recogidos := Partida.recoger_del_suelo(uid)
	assert_eq(Partida.inventario.cantidad(&"lena") - antes, recogidos)
	assert_eq(Partida.caidos.cantidad(&"lena"), 3 - recogidos, "lo demás se queda en el suelo")


func test_fuera_de_un_mapa_no_hay_suelo() -> void:
	Partida.mapa_actual = ""
	_llenar_mochila()
	assert_false(Partida.cabe_o_cae(&"huevo"))
	Partida.dar(&"lena", 1)
	assert_eq(Partida.caidos.cantidad(&"lena"), 0)


func test_el_objeto_en_el_suelo_se_recoge_al_pasar_encima() -> void:
	Partida.caidos.cargar([{"mapa": FINCA, "x": 10, "y": 10, "item": "piedra", "cantidad": 1}])
	var en_mapa := CaidosEnMapa.new()
	en_mapa.ruta_mapa = FINCA
	add_child_autofree(en_mapa)
	assert_eq(en_mapa.objetos().size(), 1, "dibuja lo que ya estaba al cargar el mapa")
	assert_true(en_mapa.objetos()[0].armado, "lo que ya estaba se recoge al pasar encima")
	var uid := Partida.caidos.soltar(FINCA, Vector2(50, 50), &"lena", 2)
	assert_eq(en_mapa.objetos().size(), 2)
	var objeto: ObjetoCaido = en_mapa.objetos()[1]
	assert_eq(objeto.uid, uid)
	assert_false(objeto.armado, "recién caído espera a que Diana se aleje")
	var antes := Partida.inventario.cantidad(&"lena")
	assert_eq(objeto.recoger(), 2)
	assert_eq(Partida.inventario.cantidad(&"lena"), antes + 2)
	await wait_process_frames(1)
	assert_eq(en_mapa.objetos().size(), 1, "se borra al recogerlo")
