extends GutTest
## Pruebas de la fila de avisos del HUD (ColaMensajes) y de que el HUD de verdad
## muestra uno tras otro los avisos que llegan juntos, como los del amanecer.

const HUD := preload("res://scenes/ui/hud.tscn")

var cola: ColaMensajes


func before_each() -> void:
	cola = ColaMensajes.new()


## Pasa el tiempo en cuadros de 1/60 s y devuelve los textos distintos que se vieron.
func _ver(segundos: float, avanzar: Callable, texto: Callable) -> PackedStringArray:
	var vistos: PackedStringArray = []
	for i in roundi(segundos * 60.0):
		var t: String = texto.call()
		if t != "" and (vistos.is_empty() or vistos[vistos.size() - 1] != t):
			vistos.append(t)
		avanzar.call(1.0 / 60.0)
	return vistos


func test_tres_avisos_seguidos_se_ven_los_tres_en_orden() -> void:
	cola.agregar("La chiva de Yeison pasó por el cajón: +120 Dz")
	cola.agregar("¡Lucero parió anoche! Nació Aurora. Hoy necesita el calostro.", true)
	cola.agregar("Anoche entraron ratas al gallinero.")
	var vistos := _ver(15.0, cola.avanzar, cola.texto_actual)
	assert_eq(vistos, PackedStringArray([
		"La chiva de Yeison pasó por el cajón: +120 Dz",
		"¡Lucero parió anoche! Nació Aurora. Hoy necesita el calostro.",
		"Anoche entraron ratas al gallinero.",
	]))
	assert_false(cola.hay_aviso(), "al final no queda nada en pantalla")


func test_solo_dura_lo_normal() -> void:
	cola.agregar("+3 Fríjol")
	assert_almost_eq(cola.duracion_actual(), ColaMensajes.DURACION, 0.001)
	_ver(ColaMensajes.DURACION + 0.1, cola.avanzar, cola.texto_actual)
	assert_false(cola.hay_aviso())


func test_con_otros_esperando_el_normal_se_acorta_y_el_importante_no() -> void:
	cola.agregar("+3 Fríjol")
	cola.agregar("+2 Maíz")
	assert_almost_eq(cola.duracion_actual(), ColaMensajes.DURACION_CON_COLA, 0.001)
	cola.vaciar()
	cola.agregar("Diana se desmayó.", true)
	cola.agregar("+2 Maíz")
	assert_almost_eq(cola.duracion_actual(), ColaMensajes.DURACION, 0.001)


func test_los_largos_duran_mas_pero_con_tope() -> void:
	assert_gt(ColaMensajes.duracion_de("x".repeat(90)), ColaMensajes.DURACION)
	assert_almost_eq(ColaMensajes.duracion_de("x".repeat(900)), ColaMensajes.DURACION_MAXIMA, 0.001)


func test_si_la_fila_se_llena_se_van_los_normales_viejos_y_nunca_los_importantes() -> void:
	cola.agregar("en pantalla")
	cola.agregar("Nació Aurora", true)
	for i in ColaMensajes.MAXIMO_EN_COLA + 3:
		cola.agregar("normal %d" % i)
	cola.agregar("Pinta amaneció enferma", true)
	var textos := cola.pendientes.map(func(p: Dictionary) -> String: return p["texto"])
	assert_has(textos, "Nació Aurora")
	assert_has(textos, "Pinta amaneció enferma")
	assert_does_not_have(textos, "normal 0", "el normal más viejo se descarta")
	assert_has(textos, "normal %d" % (ColaMensajes.MAXIMO_EN_COLA + 2))
	assert_eq(textos.size(), ColaMensajes.MAXIMO_EN_COLA + 2)


func test_el_mismo_texto_no_se_repite() -> void:
	cola.agregar("La mochila está llena.")
	cola.agregar("La mochila está llena.")
	assert_true(cola.pendientes.is_empty())
	cola.agregar("+1 Leña")
	cola.agregar("+1 Leña")
	assert_eq(cola.pendientes.size(), 1)


func test_el_de_paso_lo_reemplaza_el_siguiente() -> void:
	cola.agregar("Azadón", false, true)
	cola.agregar("Regadera", false, true)
	assert_eq(cola.texto_actual(), "Regadera", "cambiar de ranura no hace fila")
	cola.agregar("+3 Fríjol")
	assert_eq(cola.texto_actual(), "+3 Fríjol")
	assert_true(cola.pendientes.is_empty())


func test_el_de_paso_espera_detras_de_un_aviso_y_solo_queda_el_ultimo() -> void:
	cola.agregar("Nació Aurora", true)
	cola.agregar("Azadón", false, true)
	cola.agregar("Hacha", false, true)
	assert_eq(cola.texto_actual(), "Nació Aurora")
	assert_eq(cola.pendientes.size(), 1)
	assert_eq(cola.pendientes[0]["texto"], "Hacha")


func test_el_hud_muestra_tres_avisos_seguidos() -> void:
	var hud: CanvasLayer = HUD.instantiate()
	add_child_autofree(hud)
	var etiqueta: Label = hud.get_node("%Mensaje")
	EventBus.mensaje.emit("La chiva de Yeison pasó por el cajón: +120 Dz")
	EventBus.mensaje_importante.emit("¡Lucero parió anoche! Nació Aurora.")
	EventBus.mensaje.emit("Anoche entraron ratas al gallinero.")
	var vistos: PackedStringArray = []
	for i in 15 * 60:
		if etiqueta.modulate.a > 0.0 and etiqueta.text != "" and (vistos.is_empty() or vistos[vistos.size() - 1] != etiqueta.text):
			vistos.append(etiqueta.text)
		hud._process(1.0 / 60.0)
	assert_eq(vistos.size(), 3, "se vieron: %s" % [vistos])
	assert_eq(vistos[1], "¡Lucero parió anoche! Nació Aurora.")
	assert_eq(etiqueta.modulate.a, 0.0, "al final el aviso se esconde")


func test_aviso_de_enfermos_del_amanecer() -> void:
	var pinta := AnimalSim.new()
	pinta.nombre = "Pinta"
	var rosita := AnimalSim.new()
	rosita.nombre = "Rosita"
	var copete := AnimalSim.new()
	copete.nombre = "Copete"
	assert_string_contains(Partida.texto_enfermos([pinta] as Array[AnimalSim]), "Pinta amaneció enferma")
	assert_string_contains(Partida.texto_enfermos([pinta, rosita, copete] as Array[AnimalSim]), "Pinta, Rosita y Copete")
	var lucero := AnimalSim.new()
	lucero.nombre = "Lucero"
	lucero.enfermar(&"mastitis")
	assert_string_contains(Partida.texto_enfermos([lucero] as Array[AnimalSim]), "mastitis")
	var aurora := AnimalSim.new()
	aurora.nombre = "Aurora"
	aurora.madre = "lucero"
	assert_string_contains(Partida.texto_enfermos([aurora] as Array[AnimalSim], true), "calostro")
