extends Control
## La libreta de campo de la abuela (tecla L). Cuatro pestañas: Animales,
## Cultivos, Vecinos y Notas de la abuela. A la izquierda la lista y a la derecha
## la ficha de lo elegido. Mientras está abierta el juego queda en pausa, como la
## tienda. Ficha de diseño: docs/diseno/objetos/libreta_de_campo.md.
##
## Arte temporal hecho con cajas de color: el marco, las pestañas y los íconos
## definitivos los dibuja el artista. Las cuentas salen de LibretaSim.
##
## Q/E o ←/→: pestaña · ↑/↓: elegir · rueda: bajar en la ficha · L o Esc: cerrar.

enum Pestana { ANIMALES, CULTIVOS, VECINOS, NOTAS }

const NOMBRES_PESTANA: Array[String] = ["Animales", "Cultivos", "Vecinos", "Notas"]

# Colores de la paleta (herramientas/arte_temporal.py).
const CREMA := Color8(239, 226, 195)
const TINTA := Color(0.24, 0.15, 0.08)
const MADERA := Color8(138, 90, 52)
const MADERA_OSC := Color8(106, 66, 38)
const MADERA_CLA := Color8(168, 116, 63)
const PASTO := Color8(95, 154, 60)
const AMARILLO := Color8(240, 204, 70)
const ROJO := Color8(204, 62, 56)
const BLANCO_SOMBRA := Color8(214, 205, 184)
const AGUA := Color8(63, 127, 179)
const AGUA_CLA := Color8(111, 168, 214)
const TEJA := Color8(181, 73, 47)
const AZUL_PUERTA := Color8(59, 110, 165)
const COLOR_PESTANA: Array[Color] = [TEJA, PASTO, AZUL_PUERTA, AMARILLO]
## Fondo de cada casilla en el mapa de la huerta, por SueloData.Banda.
const COLOR_BANDA: Array[Color] = [BLANCO_SOMBRA, MADERA_CLA, MADERA, PASTO]
const COLOR_CALIDAD := {"corriente": BLANCO_SOMBRA, "buena": AGUA_CLA, "excelente": AMARILLO}

# Medidas de la ficha de diseño (pantalla de 640x360).
const LIBRO := Rect2(104, 36, 432, 280)
const BORDE := 4
const ANCHO_PAGINA := 208.0
const LOMO := 8.0
const MARGEN := 8.0
const ANCHO_TEXTO := 192.0
const ALTO_TEXTO := 256.0
const PESTANA := Vector2(20, 48)
const Y_PESTANAS: Array[int] = [52, 104, 156, 208]
const NOCHES_GRAFICA := 14

var pestana := Pestana.ANIMALES
## Lo elegido en la lista de cada pestaña.
var elegido: Array[int] = [0, 0, 0, 0]

var _izquierda: VBoxContainer
var _derecha: VBoxContainer
var _desplazar: ScrollContainer
var _pestanas: Array[Panel] = []
var _notas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_armar()
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("libreta") and not get_tree().paused:
			get_viewport().set_input_as_handled()
			abrir()
		return
	if event is InputEventMouse:
		return  # el clic y la rueda los atienden las filas, las pestañas y el desplazamiento
	if event.is_action_pressed("libreta") or event.is_action_pressed("pausa"):
		cerrar()
	elif _tecla(event, KEY_Q) or event.is_action_pressed("mover_izquierda"):
		cambiar_pestana(posmod(pestana - 1, NOMBRES_PESTANA.size()))
	elif _tecla(event, KEY_E) or event.is_action_pressed("mover_derecha"):
		cambiar_pestana(posmod(pestana + 1, NOMBRES_PESTANA.size()))
	elif event.is_action_pressed("mover_arriba"):
		elegir(elegido[pestana] - 1)
	elif event.is_action_pressed("mover_abajo"):
		elegir(elegido[pestana] + 1)
	# Con la libreta abierta ninguna otra ventana recibe las teclas.
	get_viewport().set_input_as_handled()


func abrir() -> void:
	if visible:
		return
	_notas = LibretaSim.cargar_notas()
	show()
	get_tree().paused = true
	Sonido.tocar(&"mochila_abrir")
	actualizar()


func cerrar() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	Sonido.tocar(&"mochila_cerrar")


func cambiar_pestana(nueva: int) -> void:
	pestana = nueva as Pestana
	Sonido.tocar(&"mochila_abrir")
	actualizar()


## Elige la fila [param indice] de la lista de la pestaña (se recorta a la lista).
func elegir(indice: int) -> void:
	var cuantos := _cuantos_en_lista()
	elegido[pestana] = clampi(indice, 0, maxi(0, cuantos - 1))
	actualizar()


## Vuelve a llenar las dos páginas con lo de la pestaña elegida.
func actualizar() -> void:
	for hijo in _izquierda.get_children() + _derecha.get_children():
		hijo.get_parent().remove_child(hijo)
		hijo.queue_free()
	for i in _pestanas.size():
		_pestanas[i].position.x = LIBRO.end.x - (0 if i == pestana else 4)
	_desplazar.scroll_vertical = 0
	elegido[pestana] = clampi(elegido[pestana], 0, maxi(0, _cuantos_en_lista() - 1))
	match pestana:
		Pestana.ANIMALES:
			_pagina_animales()
		Pestana.CULTIVOS:
			_pagina_cultivos()
		Pestana.VECINOS:
			_pagina_vecinos()
		Pestana.NOTAS:
			_pagina_notas()


func _cuantos_en_lista() -> int:
	match pestana:
		Pestana.ANIMALES:
			return Partida.animales.todos().size()
		Pestana.CULTIVOS:
			return LibretaSim.sembrado(Partida.cultivos).size()
		Pestana.VECINOS:
			return _vecinos().size()
		Pestana.NOTAS:
			return LibretaSim.notas_visibles(_notas, Gente.relaciones.banderas).size()
	return 0


# --- Animales ---

func _pagina_animales() -> void:
	_titulo(_izquierda, "Animales")
	var animales := Partida.animales.todos()
	if animales.is_empty():
		_texto(_izquierda, "Todavía no hay animales en la finca.", TINTA, true)
		_texto(_derecha, "Cuando lleguen las gallinas o Lucero, aquí se anota cómo amanecen.", TINTA, true)
		return
	for i in animales.size():
		var animal := animales[i]
		var ficha := Partida.animales.raza(animal.raza)
		var fila := _fila_lista(i)
		fila.add_child(_Icono.nuevo(LibretaSim.estado(animal, ficha)))
		fila.add_child(_etiqueta(animal.nombre, TINTA))
	var aviso := LibretaSim.atencion(animales, Partida.animales.raza)
	_espacio(_izquierda)
	_texto(_izquierda, "Atención: %s." % aviso if aviso != "" else "Todos están bien.", ROJO if aviso != "" else PASTO, true)
	_ficha_animal(animales[elegido[Pestana.ANIMALES]])


func _ficha_animal(animal: AnimalSim) -> void:
	var ficha := Partida.animales.raza(animal.raza)
	var lugar := Partida.animales.instalacion_del_animal(animal)
	_titulo(_derecha, animal.nombre)
	_texto(_derecha, "%s · %s" % [ficha.nombre if ficha else String(animal.raza), LibretaSim.texto_edad(animal.edad_dias)], TINTA)
	_linea(_derecha)
	if ficha:
		_barra("Potencial", 1.0, "%s %s" % [LibretaSim.decimal(ficha.potencial), LibretaSim.unidad(ficha)])
	_barra("Nutrición", animal.nutricion, LibretaSim.decimal(animal.nutricion, 2))
	_barra("Salud", animal.salud, LibretaSim.decimal(animal.salud, 2))
	_barra("Bienestar", animal.bienestar, LibretaSim.decimal(animal.bienestar, 2))
	if ficha:
		_texto(_derecha, "Potencial de la raza: %s" % LibretaSim.texto_potencial(ficha), MADERA_OSC, true, 8)
	_texto(_derecha, LibretaSim.texto_produccion(animal, ficha), TINTA)
	_linea(_derecha)
	_texto(_derecha, "Ración: %s" % LibretaSim.texto_racion(lugar, ficha), TINTA, true)
	_texto(_derecha, "Condición corporal %s" % LibretaSim.decimal(animal.condicion_corporal(), 2), TINTA)
	if animal.enfermo:
		var faltan := maxi(0, ficha.dias_para_recuperarse - animal.dias_de_cuidado) if ficha else 0
		_texto(_derecha, "Enferma%s: le faltan %d días de cuidado" % [" (mastitis)" if animal.enfermedad == &"mastitis" else "", faltan], ROJO, true)
	if animal.esta_prenada() and ficha:
		_texto(_derecha, "Preñada: faltan %d días" % animal.dias_para_parto(ficha), TINTA)
	var anoche: PackedStringArray = []
	anoche.append("comió" if animal.comio_hoy else "no comió")
	anoche.append("bebió" if animal.bebio_hoy else "no bebió")
	if lugar is CorralSim:
		anoche.append("ordeñada hoy" if lugar.ordenada_hoy else "sin ordeñar hoy")
	_texto(_derecha, "Anoche: %s" % ", ".join(anoche), TINTA, true)
	_linea(_derecha)
	_registro(animal, ficha, lugar)
	_espacio(_derecha)
	_texto(_derecha, animal.descripcion(ficha), MADERA_OSC, true)


## La gráfica de las últimas 14 noches y el resumen. Lucero: sus litros pintados
## por calidad. Gallinas: los huevos de todo el gallinero y los de esa gallina.
func _registro(animal: AnimalSim, ficha: RazaData, lugar: InstalacionSim) -> void:
	var hoy := TimeManager.fecha.dia_total() - 1
	var grafica := _Grafica.new()
	if lugar is GallineroSim:
		grafica.valores = LibretaSim.por_noche(lugar.animales, hoy, NOCHES_GRAFICA)
		for i in NOCHES_GRAFICA:
			grafica.colores.append(AMARILLO)
		_texto(_derecha, "Huevos del gallinero, últimas %d noches" % NOCHES_GRAFICA, MADERA_OSC, false, 8)
	else:
		var por_dia := {}
		for noche in animal.registro:
			por_dia[int(noche["dia"])] = noche
		for i in NOCHES_GRAFICA:
			var noche: Dictionary = por_dia.get(hoy - NOCHES_GRAFICA + 1 + i, {})
			grafica.valores.append(int(noche.get("produjo", 0)))
			grafica.colores.append(COLOR_CALIDAD.get(noche.get("calidad", ""), BLANCO_SOMBRA))
		_texto(_derecha, "Leche, últimas %d noches" % NOCHES_GRAFICA, MADERA_OSC, false, 8)
	_derecha.add_child(grafica)
	var resumen := LibretaSim.resumen(animal.registro)
	var u := LibretaSim.unidad(ficha)
	if resumen["noches"] == 0:
		_texto(_derecha, "Todavía no hay noches anotadas.", TINTA)
	elif lugar is GallineroSim:
		_texto(_derecha, "%s: %d %s en %d noches" % [animal.nombre, resumen["total"], u, resumen["noches"]], TINTA, true)
	else:
		_texto(_derecha, "Mes: %d %s · prom. %s %s" % [resumen["total"], u, LibretaSim.decimal(resumen["promedio"]), u], TINTA)
		_texto(_derecha, "Noches de leche excelente: %d" % resumen["excelentes"], TINTA)


# --- Cultivos ---

func _pagina_cultivos() -> void:
	_titulo(_izquierda, "Cultivos")
	# Cada casilla: el fondo es la fertilidad y el punto del medio lo de hoy.
	var mapa := _MapaHuerta.new()
	for celda in Partida.cultivos.celdas():
		var p := Partida.cultivos.parcela(celda)
		var punto := Color(0, 0, 0, 0)
		if p.cultivo and Partida.cultivos.esta_lista(celda):
			punto = AMARILLO
		elif p.mojada:
			punto = AGUA
		elif p.cultivo:
			punto = MADERA_OSC
		mapa.celdas[celda] = [COLOR_BANDA[Partida.cultivos.banda(celda)], punto]
	if mapa.celdas.is_empty():
		_texto(_izquierda, "Todavía no hay tierra arada.", TINTA, true)
	else:
		_izquierda.add_child(mapa)
		_texto(_izquierda, LibretaSim.texto_fertilidad(LibretaSim.fertilidad_huerta(Partida.cultivos)), TINTA, true, 8)
		_texto(_izquierda, "Fondo verde: rica · café: buena · claro: cansada. Punto amarillo: lista · azul: regada · oscuro: sembrada", MADERA_OSC, true, 8)
	var filas := LibretaSim.sembrado(Partida.cultivos)
	_espacio(_izquierda)
	for i in filas.size():
		var fila := _fila_lista(i)
		fila.add_child(_etiqueta("%s ×%d" % [filas[i]["nombre"], filas[i]["casillas"]], TINTA))
	var vacias := LibretaSim.casillas_vacias(Partida.cultivos)
	if vacias > 0:
		_texto(_izquierda, "Aradas sin sembrar: %d" % vacias, MADERA_OSC)
	if filas.is_empty():
		_texto(_derecha, "No hay nada sembrado.", TINTA)
		return
	var fila: Dictionary = filas[elegido[Pestana.CULTIVOS]]
	_titulo(_derecha, fila["nombre"])
	_texto(_derecha, "Casillas: %d" % fila["casillas"], TINTA)
	_texto(_derecha, "Listas hoy: %d" % fila["listas"], TINTA)
	_texto(_derecha, "Regadas hoy: %d" % fila["regadas"], TINTA)
	if fila["listas"] == 0:
		_texto(_derecha, "Próxima cosecha: en %d días regados" % fila["proxima"], TINTA)
	_linea(_derecha)
	var cultivo := _cultivo_por_nombre(fila["nombre"])
	if cultivo:
		_texto(_derecha, LibretaSim.saber_de(cultivo), MADERA_OSC, true)


func _cultivo_por_nombre(nombre: String) -> CultivoData:
	for celda in Partida.cultivos.celdas():
		var p := Partida.cultivos.parcela(celda)
		if p.cultivo and p.cultivo.nombre == nombre:
			return p.cultivo
	return null


# --- Vecinos ---

func _vecinos() -> Array:
	return LibretaSim.vecinos_conocidos(Gente.relaciones, Gente.datos.keys())


func _pagina_vecinos() -> void:
	_titulo(_izquierda, "Vecinos")
	var vecinos := _vecinos()
	if vecinos.is_empty():
		_texto(_izquierda, "Todavía no conoce a nadie. Salga a saludar.", TINTA, true)
		return
	for i in vecinos.size():
		var id := StringName(vecinos[i])
		var fila := _fila_lista(i)
		var nombre := _etiqueta(Gente.nombre(id), TINTA)
		nombre.custom_minimum_size.x = 84
		nombre.clip_text = true
		fila.add_child(nombre)
		fila.add_child(_Corazones.nuevo(Gente.relaciones.corazones(id)))
	_ficha_vecino(StringName(vecinos[elegido[Pestana.VECINOS]]))


func _ficha_vecino(id: StringName) -> void:
	var cabeza := HBoxContainer.new()
	var retrato := TextureRect.new()
	var hoja := Gente.sprite(id)
	if hoja:
		var recorte := AtlasTexture.new()
		recorte.atlas = hoja
		recorte.region = Rect2(0, 0, 16, 24)
		retrato.texture = recorte
	retrato.custom_minimum_size = Vector2(16, 24)
	cabeza.add_child(retrato)
	cabeza.add_child(_etiqueta(Gente.nombre(id), MADERA_OSC))
	_derecha.add_child(cabeza)
	var corazones := Gente.relaciones.corazones(id)
	_texto(_derecha, "Corazones: %d de 10" % maxi(0, corazones) if corazones >= 0 else "Está muy disgustado con usted", ROJO if corazones < 0 else TINTA)
	var lugar := Gente.lugar_actual(id)
	var zona := String(Gente.horarios.ubicacion(lugar).get("zona", lugar))
	_texto(_derecha, "Ahora: %s" % (zona.replace("_", " ") if zona != "" else "no se le ve"), TINTA)
	var cumple: Variant = Gente.datos.get(String(id), {}).get("cumpleanos")
	if cumple is Dictionary:
		var temporada := Calendario.IDS_TEMPORADA.find(String(cumple.get("temporada", "")))
		if temporada >= 0:
			_texto(_derecha, "Cumpleaños: %s %d" % [Calendario.NOMBRES_TEMPORADA[temporada], int(cumple.get("dia", 1))], TINTA)
	_linea(_derecha)
	_texto(_derecha, "Regalos que ya probé", MADERA_OSC)
	var grupos := Gente.relaciones.descubiertos(id)
	var alguno := false
	for categoria in ["ama", "gusta", "neutro", "disgusta", "odia"]:
		var objetos: Array = grupos[categoria]
		if objetos.is_empty():
			continue
		alguno = true
		var nombres: PackedStringArray = []
		for objeto in objetos:
			var item := Partida.item(objeto)
			nombres.append(item.nombre if item else String(objeto))
		var titulo: String = {"ama": "Le encanta", "gusta": "Le gusta", "neutro": "Le da igual", "disgusta": "No le gusta", "odia": "Lo odia"}[categoria]
		_texto(_derecha, "%s: %s" % [titulo, ", ".join(nombres)], TINTA, true)
	if not alguno:
		_texto(_derecha, "Todavía no le he dado nada.", TINTA, true)


# --- Notas de la abuela ---

func _pagina_notas() -> void:
	_titulo(_izquierda, "Notas de la abuela")
	var notas := LibretaSim.notas_visibles(_notas, Gente.relaciones.banderas)
	if notas.is_empty():
		_texto(_izquierda, "Las páginas de la abuela todavía están en blanco para usted.", TINTA, true)
		return
	for i in notas.size():
		var fila := _fila_lista(i)
		fila.add_child(_etiqueta(String(notas[i].get("titulo", "")), TINTA))
	var nota: Dictionary = notas[elegido[Pestana.NOTAS]]
	_titulo(_derecha, String(nota.get("titulo", "")))
	_texto(_derecha, String(nota.get("texto", "")), TINTA, true)


# --- Piezas de la página ---

func _titulo(pagina: VBoxContainer, texto: String) -> void:
	pagina.add_child(_etiqueta(texto, MADERA_OSC, 10))
	_linea(pagina)


func _texto(pagina: VBoxContainer, texto: String, color: Color, envolver := false, tamano := 10) -> Label:
	var etiqueta := _etiqueta(texto, color, tamano)
	if envolver:
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiqueta.custom_minimum_size.x = ANCHO_TEXTO - 4
	pagina.add_child(etiqueta)
	return etiqueta


func _etiqueta(texto: String, color: Color, tamano := 10) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_constant_override("line_spacing", -2)
	return etiqueta


func _linea(pagina: VBoxContainer) -> void:
	var raya := ColorRect.new()
	raya.color = BLANCO_SOMBRA
	raya.custom_minimum_size = Vector2(ANCHO_TEXTO - 8, 1)
	pagina.add_child(raya)


func _espacio(pagina: VBoxContainer) -> void:
	var hueco := Control.new()
	hueco.custom_minimum_size.y = 4
	pagina.add_child(hueco)


## Una fila de la lista de la izquierda que se puede elegir con el ratón.
func _fila_lista(indice: int) -> HBoxContainer:
	var boton := Button.new()
	boton.flat = true
	boton.focus_mode = Control.FOCUS_NONE
	boton.custom_minimum_size = Vector2(ANCHO_TEXTO - 4, 12)
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(MADERA_CLA, 0.35) if indice == elegido[pestana] else Color(0, 0, 0, 0)
	for estado in ["normal", "hover", "pressed"]:
		boton.add_theme_stylebox_override(estado, caja)
	boton.pressed.connect(elegir.bind(indice))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	fila.set_anchors_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 2
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boton.add_child(fila)
	_izquierda.add_child(boton)
	return fila


## "Nutrición  ███████░░░  0,72": barra de 100x6 con el color de la ficha.
func _barra(nombre: String, valor: float, texto: String) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 3)
	var etiqueta := _etiqueta(nombre, TINTA)
	etiqueta.custom_minimum_size.x = 42
	fila.add_child(etiqueta)
	var barra := _Barra.new()
	barra.valor = valor
	fila.add_child(barra)
	fila.add_child(_etiqueta(texto, TINTA, 8))
	_derecha.add_child(fila)


static func _tecla(event: InputEvent, tecla: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == tecla


func _armar() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.5)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	# Pestañas por fuera del borde derecho (van antes que el libro para quedar debajo).
	for i in NOMBRES_PESTANA.size():
		var marca := Panel.new()
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = COLOR_PESTANA[i]
		estilo.border_color = MADERA_OSC
		estilo.set_border_width_all(1)
		estilo.corner_radius_top_right = 3
		estilo.corner_radius_bottom_right = 3
		marca.add_theme_stylebox_override("panel", estilo)
		marca.position = Vector2(LIBRO.end.x, Y_PESTANAS[i])
		marca.size = PESTANA + Vector2(4, 0)
		var nombre := _etiqueta(NOMBRES_PESTANA[i], TINTA if i == Pestana.NOTAS else CREMA, 8)
		nombre.rotation = PI / 2
		nombre.position = Vector2(PESTANA.x - 2, 4)
		nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marca.add_child(nombre)
		marca.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				cambiar_pestana(i))
		add_child(marca)
		_pestanas.append(marca)

	var tapa := Panel.new()
	var cuero := StyleBoxFlat.new()
	cuero.bg_color = CREMA
	cuero.border_color = MADERA_OSC
	cuero.set_border_width_all(BORDE)
	cuero.set_corner_radius_all(2)
	tapa.add_theme_stylebox_override("panel", cuero)
	tapa.position = LIBRO.position
	tapa.size = LIBRO.size
	tapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tapa)

	var lomo := ColorRect.new()
	lomo.color = MADERA
	lomo.position = Vector2(LIBRO.position.x + BORDE + ANCHO_PAGINA, LIBRO.position.y + BORDE)
	lomo.size = Vector2(LOMO, LIBRO.size.y - BORDE * 2)
	lomo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lomo)

	var x_izquierda := LIBRO.position.x + BORDE + MARGEN
	var x_derecha := x_izquierda + ANCHO_PAGINA + LOMO
	var y := LIBRO.position.y + BORDE + MARGEN

	var pagina_izquierda := ScrollContainer.new()
	pagina_izquierda.position = Vector2(x_izquierda, y)
	pagina_izquierda.size = Vector2(ANCHO_TEXTO, ALTO_TEXTO)
	pagina_izquierda.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(pagina_izquierda)
	_izquierda = VBoxContainer.new()
	_izquierda.add_theme_constant_override("separation", 1)
	pagina_izquierda.add_child(_izquierda)

	_desplazar = ScrollContainer.new()
	_desplazar.position = Vector2(x_derecha, y)
	_desplazar.size = Vector2(ANCHO_TEXTO, ALTO_TEXTO)
	_desplazar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_desplazar)
	_derecha = VBoxContainer.new()
	_derecha.add_theme_constant_override("separation", 1)
	_desplazar.add_child(_derecha)

	var ayuda := _etiqueta("Q/E: pestaña   ↑↓: elegir   rueda: bajar   L o Esc: cerrar", CREMA, 8)
	ayuda.add_theme_color_override("font_outline_color", TINTA)
	ayuda.add_theme_constant_override("outline_size", 3)
	ayuda.position = Vector2(LIBRO.position.x, 326)
	ayuda.size = Vector2(LIBRO.size.x, 10)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(ayuda)


## Barra de 100x6: verde desde 0,8, amarilla de 0,5 a 0,8 y roja debajo.
class _Barra extends Control:
	var valor := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(100, 6)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), BLANCO_SOMBRA)
		var color := PASTO if valor >= 0.8 else (AMARILLO if valor >= 0.5 else ROJO)
		draw_rect(Rect2(0, 0, roundf(size.x * clampf(valor, 0.0, 1.0)), size.y), color)


## 14 barras de 10 px con 3 de separación y 40 px de alto.
class _Grafica extends Control:
	var valores: Array[int] = []
	var colores: Array[Color] = []

	func _init() -> void:
		custom_minimum_size = Vector2(14 * 13, 42)

	func _draw() -> void:
		var tope := 1
		for v in valores:
			tope = maxi(tope, v)
		draw_line(Vector2(0, 41), Vector2(size.x, 41), MADERA_CLA)
		for i in valores.size():
			var alto := roundf(40.0 * valores[i] / tope)
			if valores[i] > 0:
				alto = maxf(alto, 1.0)
			var color: Color = colores[i] if i < colores.size() else AMARILLO
			draw_rect(Rect2(i * 13, 40 - alto, 10, alto), color)
			draw_rect(Rect2(i * 13, 40 - alto, 10, alto), MADERA_CLA, false)


## Mapa de la huerta: cada casilla arada es un cuadrito de 3x3 (o 2x2 si no cabe)
## del color de su fertilidad, con un punto en el medio por lo de hoy.
class _MapaHuerta extends Control:
	var celdas := {}  # Vector2i -> [Color del fondo, Color del punto]

	func _init() -> void:
		custom_minimum_size = Vector2(192, 0)

	func _ready() -> void:
		custom_minimum_size.y = _medidas()[1].y + 2

	func _medidas() -> Array:
		var minimo := Vector2i(1 << 30, 1 << 30)
		var maximo := -minimo
		for celda: Vector2i in celdas:
			minimo = minimo.min(celda)
			maximo = maximo.max(celda)
		var casillas := maximo - minimo + Vector2i.ONE
		var paso := 4 if casillas.x * 4 <= 192 and casillas.y * 4 <= 150 else 3
		return [minimo, Vector2(casillas * paso), paso]

	func _draw() -> void:
		if celdas.is_empty():
			return
		var medidas := _medidas()
		var paso: int = medidas[2]
		for celda: Vector2i in celdas:
			var esquina := Vector2((celda - medidas[0]) * paso)
			draw_rect(Rect2(esquina, Vector2(paso - 1, paso - 1)), celdas[celda][0])
			var punto: Color = celdas[celda][1]
			if punto.a > 0.0:
				draw_rect(Rect2(esquina + Vector2.ONE * floorf((paso - 1) / 2.0), Vector2.ONE), punto)


## Ícono de estado de 8x8: punto verde (bien), "!" amarillo (atención) o cruz roja (enferma).
class _Icono extends Control:
	var tipo := ""

	static func nuevo(estado: String) -> Control:
		var icono := _Icono.new()
		icono.tipo = estado
		icono.custom_minimum_size = Vector2(8, 8)
		icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return icono

	func _draw() -> void:
		match tipo:
			LibretaSim.BIEN:
				draw_rect(Rect2(2, 2, 4, 4), PASTO)
			LibretaSim.ATENCION:
				draw_rect(Rect2(3, 0, 2, 5), AMARILLO)
				draw_rect(Rect2(3, 6, 2, 2), AMARILLO)
			LibretaSim.ENFERMA:
				draw_rect(Rect2(3, 0, 2, 8), ROJO)
				draw_rect(Rect2(0, 3, 8, 2), ROJO)


## Diez corazones de 7x6: llenos (ROJO) hasta el cariño y vacíos después.
class _Corazones extends Control:
	const FORMA: Array[String] = [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]
	var llenos := 0

	static func nuevo(corazones: int) -> Control:
		var fila := _Corazones.new()
		fila.llenos = clampi(corazones, 0, 10)
		fila.custom_minimum_size = Vector2(80, 6)
		fila.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return fila

	func _draw() -> void:
		for i in 10:
			var color := ROJO if i < llenos else BLANCO_SOMBRA
			for y in FORMA.size():
				for x in FORMA[y].length():
					if FORMA[y][x] == "X":
						draw_rect(Rect2(i * 8 + x, y, 1, 1), color)
