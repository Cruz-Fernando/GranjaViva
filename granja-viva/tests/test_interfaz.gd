extends GutTest
## Pruebas de la interfaz que no necesitan el juego andando: el indicador de acción,
## la ayuda de teclas y que el HUD quepa en 640x360 sin encimarse.

const HUD := preload("res://scenes/ui/hud.tscn")


func test_el_indicador_parte_la_tecla_y_la_accion() -> void:
	assert_eq(IndicadorAccion.partir("E: hablar con Aurelio"), PackedStringArray(["E", "Hablar con Aurelio"]))
	assert_eq(IndicadorAccion.partir("E: llenar la regadera"), PackedStringArray(["E", "Llenar la regadera"]))
	assert_eq(IndicadorAccion.partir("La pila de la abuela"), PackedStringArray(["", "La pila de la abuela"]))
	assert_eq(IndicadorAccion.partir("  C:regar "), PackedStringArray(["C", "Regar"]))


func test_lo_que_hace_c_con_cada_cosa() -> void:
	assert_eq(IndicadorAccion.verbo_herramienta(load("res://data/items/azadon.tres")), "Arar")
	assert_eq(IndicadorAccion.verbo_herramienta(load("res://data/items/regadera.tres")), "Regar")
	assert_eq(IndicadorAccion.verbo_herramienta(load("res://data/items/semilla_maiz.tres")), "Sembrar")
	assert_eq(IndicadorAccion.verbo_herramienta(load("res://data/items/compost.tres")), "Echar compost")
	assert_eq(IndicadorAccion.verbo_herramienta(load("res://data/items/huevo.tres")), "", "con un huevo C no hace nada en la tierra")
	assert_eq(IndicadorAccion.verbo_herramienta(null), "")


func test_el_indicador_muestra_solo_el_aviso_mas_cercano() -> void:
	var hud: CanvasLayer = HUD.instantiate()
	add_child_autofree(hud)
	var diana := Node2D.new()
	diana.add_to_group("jugador")
	add_child_autofree(diana)
	var lejos := _objeto_con_aviso("E: hablar con Rosalba", Vector2(60, 0))
	var cerca := _objeto_con_aviso("E: llenar la regadera", Vector2(10, 0))
	await wait_process_frames(2)
	var indicador: IndicadorAccion = hud.get_node("Indicador")
	assert_eq(indicador.texto_actual, "E: llenar la regadera")
	assert_true(indicador.visible)
	assert_eq(cerca.get_node("Aviso").self_modulate.a, 0.0, "el cartel suelto del objeto no se ve")
	assert_eq(lejos.get_node("Aviso").self_modulate.a, 0.0)
	cerca.get_node("Aviso").hide()
	await wait_process_frames(2)
	assert_eq(indicador.texto_actual, "E: hablar con Rosalba", "al irse el cercano queda el otro")
	lejos.get_node("Aviso").hide()
	await wait_process_frames(2)
	assert_false(indicador.visible, "sin nada cerca no se ve")


func test_el_hud_cabe_en_la_pantalla_sin_encimarse() -> void:
	var hud: CanvasLayer = HUD.instantiate()
	add_child_autofree(hud)
	await wait_process_frames(3)
	var pantalla := Rect2(Vector2.ZERO, Vector2(640, 360))
	var partes := {
		"Estado": hud.get_node("Estado").get_global_rect(),
		"Reloj": hud.get_node("Reloj").get_global_rect(),
		"Barra": hud.get_node("Barra").get_global_rect(),
		"Mensaje": hud.get_node("%Mensaje").get_global_rect(),
		"Ayuda": hud.get_node("Ayuda/Tira").get_global_rect(),
		# Lo deja libre para el panel de objetivos (debajo del reloj).
		"Objetivos": Rect2(640 - 134 - 4, 66, 134, 110),
	}
	for nombre: String in partes:
		assert_true(pantalla.encloses(partes[nombre]), "%s cabe en 640x360: %s" % [nombre, partes[nombre]])
	var nombres := partes.keys()
	for i in nombres.size():
		for j in range(i + 1, nombres.size()):
			assert_false(partes[nombres[i]].intersects(partes[nombres[j]]), "%s y %s no se tapan" % [nombres[i], nombres[j]])
	var corazones: Control = hud.get_node("Corazones")
	assert_true(partes["Estado"].encloses(corazones.get_global_rect()), "los corazones van dentro del panel Estado: %s" % corazones.get_global_rect())
	assert_true(partes["Reloj"].end.y <= 64, "el reloj termina antes del espacio de objetivos: %s" % partes["Reloj"])
	var ayuda: AyudaTeclas = hud.get_node("Ayuda")
	ayuda.alternar()
	await wait_seconds(0.2)  # que termine de aparecer
	var panel: Rect2 = hud.get_node("Ayuda/Panel").get_global_rect()
	assert_true(pantalla.encloses(panel), "el panel de controles cabe: %s" % panel)
	assert_false(panel.intersects(partes["Barra"]), "y no tapa la barra")
	assert_false(panel.intersects(partes["Mensaje"]), "ni los avisos: %s y %s" % [panel, partes["Mensaje"]])
	assert_false(panel.intersects(partes["Estado"]), "ni el estado")


func test_la_ayuda_se_abre_y_se_cierra_sola() -> void:
	var hud: CanvasLayer = HUD.instantiate()
	add_child_autofree(hud)
	var ayuda: AyudaTeclas = hud.get_node("Ayuda")
	assert_false(ayuda.esta_abierta(), "sin ventana no se abre sola")
	ayuda.mostrar_por(0.2)
	assert_true(ayuda.esta_abierta())
	assert_false(hud.get_node("Ayuda/Tira").visible, "la tira se esconde mientras está el panel")
	await wait_seconds(0.4)
	assert_false(ayuda.esta_abierta(), "se cierra sola")
	assert_true(hud.get_node("Ayuda/Tira").visible)
	var tecla := InputEventAction.new()
	tecla.action = "ayuda"
	tecla.pressed = true
	ayuda._unhandled_input(tecla)
	assert_true(ayuda.esta_abierta(), "H la abre")


func _objeto_con_aviso(texto: String, donde: Vector2) -> Node2D:
	var objeto := Node2D.new()
	objeto.position = donde
	var aviso := Label.new()
	aviso.name = "Aviso"
	aviso.text = texto
	objeto.add_child(aviso)
	add_child_autofree(objeto)
	return objeto
