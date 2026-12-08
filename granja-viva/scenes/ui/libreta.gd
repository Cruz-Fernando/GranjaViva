extends Control
## La libreta de campo de la abuela (tecla L). Cuatro pestañas: Animales,
## Cultivos, Vecinos y Notas de la abuela. A la izquierda la lista y a la derecha
## la ficha de lo elegido. Mientras está abierta el juego queda en pausa, como la
## tienda. Ficha de diseño: docs/diseno/objetos/libreta_de_campo.md.
##
## El arte es del artista (docs/arte/ENTREGAS_RONDA2.md, "Libreta de campo"): la
## libreta abierta, las pestañas, los íconos de 8x8, los retratos de 16x16 y las
## animaciones de abrir, cerrar y pasar página. Las barras y la gráfica se pintan
## con los colores de la ficha. Las cuentas salen de LibretaSim.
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

# Arte de la libreta.
const TEX_ABIERTA := preload("res://assets/sprites/temporal/libreta_abierta.png")
const TEX_MARCO := preload("res://assets/sprites/temporal/libreta.png")
const TEX_ABRIR := preload("res://assets/sprites/temporal/libreta_abrir.png")
const TEX_PAGINA := preload("res://assets/sprites/temporal/libreta_pagina.png")
const TEX_PESTANAS := preload("res://assets/sprites/temporal/libreta_pestanas.png")
const TEX_ICONOS := preload("res://assets/sprites/temporal/libreta_iconos.png")
## Los íconos de 8x8 de libreta_iconos.png, en su orden.
enum Icono { BIEN, ATENCION, ENFERMA, CORAZON, CORAZON_VACIO, GOTA, ESPIGA }
const ICONO_ESTADO := {LibretaSim.BIEN: Icono.BIEN, LibretaSim.ATENCION: Icono.ATENCION, LibretaSim.ENFERMA: Icono.ENFERMA}
## Márgenes de las 9 partes de libreta.png (4 de cuero y 8 de papel).
const MARGEN_MARCO := 12
## Cuánto dura cada cuadro de abrir o cerrar (3 cuadros) y de pasar página (4).
const CUADRO_ABRIR := 0.06
const CUADRO_PAGINA := 0.04
## Alto de las filas de la lista con retrato.
const ALTO_FILA_RETRATO := 16

var pestana := Pestana.ANIMALES
## Lo elegido en la lista de cada pestaña.
var elegido: Array[int] = [0, 0, 0, 0]

var _izquierda: VBoxContainer
var _derecha: VBoxContainer
var _desplazar: ScrollContainer
var _pestanas: Array[TextureRect] = []
var _paginas: Array[Control] = []
var _libro: TextureRect
## Encima del libro mientras se abre, se cierra o se pasa la página.
var _hoja: TextureRect
var _anim: Tween
## Se está cerrando: el juego ya siguió y la libreta no recibe teclas.
var _cerrando := false
var _notas: Array = []
var _iconos := {}  # Icono -> AtlasTexture


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_armar()
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if _cerrando:
		if event.is_action_pressed("libreta") and not get_tree().paused:
			get_viewport().set_input_as_handled()
			abrir()
		return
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
	if visible and not _cerrando:
		return
	_cerrando = false
	_notas = LibretaSim.cargar_notas()
	show()
	get_tree().paused = true
	Sonido.tocar(&"abrir_libreta")
	actualizar()
	_animar(TEX_ABRIR, [0, 1, 2], CUADRO_ABRIR, false, _terminar_animacion)


## Cierra con la animación de abrir al revés. El juego sigue desde ya; la libreta
## se esconde al terminar.
func cerrar() -> void:
	if not visible or _cerrando:
		return
	_cerrando = true
	get_tree().paused = false
	Sonido.tocar(&"abrir_libreta")
	_animar(TEX_ABRIR, [2, 1, 0], CUADRO_ABRIR, false, func() -> void:
		_cerrando = false
		hide())


func cambiar_pestana(nueva: int) -> void:
	pestana = nueva as Pestana
	Sonido.tocar(&"pasar_pagina")
	actualizar()
	_animar(TEX_PAGINA, [0, 1, 2, 3], CUADRO_PAGINA, true, _terminar_animacion)


## Pasa los cuadros de [param textura] (tira de 432x280) encima del libro, con las
## páginas escondidas, y al final llama [param al_final]. Si había otra animación,
## la corta. [param con_pestanas]: las pestañas se ven mientras tanto.
func _animar(textura: Texture2D, cuadros: Array, duracion: float, con_pestanas: bool, al_final: Callable) -> void:
	if _anim:
		_anim.kill()
	_mostrar_libro(false, con_pestanas)
	var recorte := AtlasTexture.new()
	recorte.atlas = textura
	_hoja.texture = recorte
	_hoja.show()
	_anim = create_tween()
	for cuadro: int in cuadros:
		_anim.tween_callback(func() -> void: recorte.region = Rect2(cuadro * LIBRO.size.x, 0, LIBRO.size.x, LIBRO.size.y))
		_anim.tween_interval(duracion)
	_anim.tween_callback(func() -> void:
		_hoja.hide()
		al_final.call())


func _terminar_animacion() -> void:
	_mostrar_libro(true, true)


func _mostrar_libro(si: bool, con_pestanas: bool) -> void:
	_libro.visible = si
	for pagina in _paginas:
		pagina.visible = si
	for marca in _pestanas:
		marca.visible = con_pestanas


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
		var recorte := _pestanas[i].texture as AtlasTexture
		recorte.region = Rect2(i * PESTANA.x, (1 if i == pestana else 0) * PESTANA.y, PESTANA.x, PESTANA.y)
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
		var fila := _fila_lista(i, ALTO_FILA_RETRATO)
		fila.add_child(_retrato(LibretaSim.retrato_animal(animal)))
		fila.add_child(_icono(ICONO_ESTADO.get(LibretaSim.estado(animal, ficha), Icono.BIEN)))
		fila.add_child(_etiqueta(animal.nombre, TINTA))
	var aviso := LibretaSim.atencion(animales, Partida.animales.raza)
	_espacio(_izquierda)
	_texto(_izquierda, "Atención: %s." % aviso if aviso != "" else "Todos están bien.", ROJO if aviso != "" else PASTO, true)
	_ficha_animal(animales[elegido[Pestana.ANIMALES]])


func _ficha_animal(animal: AnimalSim) -> void:
	var ficha := Partida.animales.raza(animal.raza)
	var lugar := Partida.animales.instalacion_del_animal(animal)
	_cabeza(animal, ficha)
	if animal.es_cria(ficha):
		_ficha_cria(animal, ficha, lugar)
		return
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


## El retrato grande, el nombre y "raza · edad", arriba de la ficha.
func _cabeza(animal: AnimalSim, ficha: RazaData) -> void:
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 4)
	cabeza.add_child(_retrato(LibretaSim.retrato_animal(animal), 2))
	var datos := VBoxContainer.new()
	datos.add_theme_constant_override("separation", 0)
	datos.add_child(_etiqueta(animal.nombre, MADERA_OSC))
	datos.add_child(_etiqueta("%s · %s" % [ficha.nombre if ficha else String(animal.raza), LibretaSim.texto_edad(animal.edad_dias)], TINTA))
	cabeza.add_child(datos)
	_derecha.add_child(cabeza)
	_linea(_derecha)


## La ficha de una cría (Aurora): días de vida, calostro, lactancia, salud y
## bienestar en palabras. Sin potencial, ración del pesebre ni gráfica de leche:
## todavía no produce y mientras lacta toma leche de la madre.
func _ficha_cria(cria: AnimalSim, ficha: RazaData, lugar: InstalacionSim) -> void:
	var madre: AnimalSim = lugar.buscar(cria.madre) if lugar else null
	var nombre_madre := madre.nombre if madre else ""
	var lineas := LibretaSim.lineas_cria(cria, ficha, nombre_madre)
	for i in lineas.size():
		var color := ROJO if i == 1 and not cria.tomo_calostro else TINTA
		_texto(_derecha, lineas[i], color, true)
	_linea(_derecha)
	_barra("Nutrición", cria.nutricion, LibretaSim.decimal(cria.nutricion, 2))
	_barra("Salud", cria.salud, LibretaSim.decimal(cria.salud, 2))
	_barra("Bienestar", cria.bienestar, LibretaSim.decimal(cria.bienestar, 2))
	_texto(_derecha, LibretaSim.texto_salud_bienestar(cria), TINTA, true)
	if cria.enfermo:
		var faltan := maxi(0, ficha.dias_para_recuperarse - cria.dias_de_cuidado) if ficha else 0
		_texto(_derecha, "Enferma: le faltan %d días de cuidado" % faltan, ROJO, true)
	var anoche := ""
	if cria.es_lactante(ficha):
		anoche = "tomó leche" if cria.comio_hoy else "le faltó leche"
	else:
		anoche = "%s, %s" % ["comió" if cria.comio_hoy else "no comió", "bebió" if cria.bebio_hoy else "no bebió"]
	_texto(_derecha, "Anoche: %s" % anoche, TINTA, true)
	_espacio(_derecha)
	_texto(_derecha, cria.descripcion(ficha), MADERA_OSC, true)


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
		mapa.free()  # no se agrega a la página: si no, queda suelto cada vez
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
	_con_icono(_derecha, Icono.ESPIGA, "Listas hoy: %d" % fila["listas"])
	_con_icono(_derecha, Icono.GOTA, "Regadas hoy: %d" % fila["regadas"])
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
		var fila := _fila_lista(i, ALTO_FILA_RETRATO)
		fila.add_child(_retrato(String(id)))
		var nombre := _etiqueta(Gente.nombre(id), TINTA)
		nombre.custom_minimum_size.x = 76
		nombre.clip_text = true
		fila.add_child(nombre)
		fila.add_child(_corazones(Gente.relaciones.corazones(id)))
	_ficha_vecino(StringName(vecinos[elegido[Pestana.VECINOS]]))


func _ficha_vecino(id: StringName) -> void:
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 4)
	var retrato := _retrato(String(id), 2)
	var hoja := Gente.sprite(id)
	if retrato.texture == null and hoja:
		# Sin retrato dibujado: la cara recortada de su hoja de caminar.
		var recorte := AtlasTexture.new()
		recorte.atlas = hoja
		recorte.region = Rect2(0, 0, 16, 24)
		retrato.texture = recorte
		retrato.custom_minimum_size = Vector2(16, 24)
	cabeza.add_child(retrato)
	var nombre := _etiqueta(Gente.nombre(id), MADERA_OSC)
	nombre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabeza.add_child(nombre)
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
	var nota: Dictionary = notas[elegido[Pestana.NOTAS]]
	# La primera vez que se lee una nota, la abuela "escribe": suena el lápiz.
	if LibretaSim.leer(nota, Gente.relaciones.banderas):
		Sonido.tocar(&"lapiz")
	for i in notas.size():
		var fila := _fila_lista(i)
		var nueva := LibretaSim.es_nueva(notas[i], Gente.relaciones.banderas)
		fila.add_child(_etiqueta(String(notas[i].get("titulo", "")) + (" (nueva)" if nueva else ""), TINTA))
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


## Un ícono de 8x8 de libreta_iconos.png.
func _icono(cual: Icono) -> TextureRect:
	if not _iconos.has(cual):
		var recorte := AtlasTexture.new()
		recorte.atlas = TEX_ICONOS
		recorte.region = Rect2(cual * 8, 0, 8, 8)
		_iconos[cual] = recorte
	var icono := TextureRect.new()
	icono.texture = _iconos[cual]
	icono.custom_minimum_size = Vector2(8, 8)
	icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icono


## Diez corazones de 8x8: llenos hasta el cariño y vacíos después.
func _corazones(corazones: int) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 0)
	fila.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 10:
		fila.add_child(_icono(Icono.CORAZON if i < clampi(corazones, 0, 10) else Icono.CORAZON_VACIO))
	return fila


## El retrato de 16x16 (retratos/<nombre>.png) a escala [param escala]. Si no
## existe queda un hueco del mismo tamaño, sin textura.
func _retrato(nombre: String, escala := 1) -> TextureRect:
	var retrato := TextureRect.new()
	var ruta := LibretaSim.ruta_retrato(nombre)
	if ruta != "":
		retrato.texture = load(ruta)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.custom_minimum_size = Vector2(16, 16) * escala
	retrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return retrato


## Una línea de texto con su ícono adelante (la gota, la espiga).
func _con_icono(pagina: VBoxContainer, cual: Icono, texto: String) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 3)
	fila.add_child(_icono(cual))
	fila.add_child(_etiqueta(texto, TINTA))
	pagina.add_child(fila)


## Una fila de la lista de la izquierda que se puede elegir con el ratón.
func _fila_lista(indice: int, alto := 12) -> HBoxContainer:
	var boton := Button.new()
	boton.flat = true
	boton.focus_mode = Control.FOCUS_NONE
	boton.custom_minimum_size = Vector2(ANCHO_TEXTO - 4, alto)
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

	# Pestañas por fuera del borde derecho: libreta_pestanas.png, fila 1 la elegida
	# (sobresale 4 px más). La región la pone actualizar().
	for i in NOMBRES_PESTANA.size():
		var marca := TextureRect.new()
		var recorte := AtlasTexture.new()
		recorte.atlas = TEX_PESTANAS
		recorte.region = Rect2(i * PESTANA.x, 0, PESTANA.x, PESTANA.y)
		marca.texture = recorte
		marca.position = Vector2(LIBRO.end.x, Y_PESTANAS[i])
		marca.size = PESTANA
		marca.mouse_filter = Control.MOUSE_FILTER_STOP
		var nombre := _etiqueta(NOMBRES_PESTANA[i], TINTA if i == Pestana.NOTAS else CREMA, 8)
		nombre.add_theme_color_override("font_outline_color", TINTA)
		nombre.add_theme_constant_override("outline_size", 0 if i == Pestana.NOTAS else 2)
		nombre.rotation = PI / 2
		nombre.position = Vector2(PESTANA.x - 5, 4)
		nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marca.add_child(nombre)
		marca.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				cambiar_pestana(i))
		add_child(marca)
		_pestanas.append(marca)

	# La libreta abierta: tapa, dos páginas y el lomo, ya dibujados.
	_libro = TextureRect.new()
	_libro.texture = TEX_ABIERTA
	_libro.position = LIBRO.position
	_libro.size = LIBRO.size
	_libro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_libro)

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
	_paginas = [pagina_izquierda, _desplazar]

	# Encima de todo, la hoja de las animaciones (abrir, cerrar, pasar página).
	_hoja = TextureRect.new()
	_hoja.position = LIBRO.position
	_hoja.size = LIBRO.size
	_hoja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hoja.hide()
	add_child(_hoja)

	# La ayuda de las teclas, en un papelito con el marco de libreta.png.
	var papel := NinePatchRect.new()
	papel.texture = TEX_MARCO
	papel.patch_margin_left = MARGEN_MARCO
	papel.patch_margin_top = MARGEN_MARCO
	papel.patch_margin_right = MARGEN_MARCO
	papel.patch_margin_bottom = MARGEN_MARCO
	papel.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	papel.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	papel.position = Vector2(LIBRO.position.x + 60, LIBRO.end.y + 4)
	papel.size = Vector2(LIBRO.size.x - 120, 24)
	papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(papel)
	var ayuda := _etiqueta("Q/E: pestaña   ↑↓: elegir   rueda: bajar   L o Esc: cerrar", TINTA, 8)
	ayuda.set_anchors_preset(Control.PRESET_FULL_RECT)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	papel.add_child(ayuda)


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
