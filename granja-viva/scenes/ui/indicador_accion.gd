class_name IndicadorAccion
extends PanelContainer
## El único aviso de "qué puedo hacer aquí": una plaquita con la tecla y la acción
## ("E  Hablar con Aurelio", "E  Llenar la regadera", "C  Regar") que sale encima de
## lo que Diana tiene más cerca.
##
## Cada objeto del mundo sigue decidiendo qué dice y cuándo, con su Label hijo
## llamado "Aviso" (o en el grupo GRUPO): lo prende al acercarse Diana y le pone el
## texto "E: hablar con Aurelio". Este indicador los recoge todos al entrar al árbol,
## los vuelve invisibles (self_modulate transparente, así su `visible` sigue diciendo
## si hay algo que hacer) y cada cuadro muestra solo el del objeto más cercano.
## Así no salen carteles sueltos encimados.
##
## Si no hay nada con E y Diana tiene en la mano algo que se usa en la tierra con la
## casilla marcada (el cursor del campo), dice qué hace C ("C  Arar", "C  Sembrar").

## Grupo para un Label de aviso que no se llame "Aviso".
const GRUPO := &"aviso_accion"
## Grupo del cursor de casilla del campo (lo pone campo.gd).
const GRUPO_CURSOR := &"cursor_herramienta"
## Cuánto por encima del aviso original queda la plaquita.
const SEPARACION := 2.0
## Lo que no tapa el indicador: arriba los corazones y el reloj, abajo la barra.
const MARGEN := Vector2(4, 4)

var _avisos: Array[Label] = []
var _tecla: Label
var _caja_tecla: PanelContainer
var _accion: Label
## El texto que se está mostrando (para las pruebas): "E: hablar con Aurelio".
var texto_actual := ""


func _ready() -> void:
	# Sigue andando en pausa para esconderse cuando se abre una ventana.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", EstiloHud.caja(Color(EstiloHud.TINTA, 0.82), EstiloHud.CONTORNO_LETRA, 1, 2))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 3)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fila)
	_caja_tecla = PanelContainer.new()
	_caja_tecla.add_theme_stylebox_override("panel", EstiloHud.caja(EstiloHud.CREMA, EstiloHud.MADERA, 1, 0))
	_caja_tecla.custom_minimum_size = Vector2(10, 10)
	_caja_tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tecla = EstiloHud.etiqueta("E", EstiloHud.TINTA)
	_tecla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tecla.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caja_tecla.add_child(_tecla)
	fila.add_child(_caja_tecla)
	_accion = EstiloHud.etiqueta_clara("")
	fila.add_child(_accion)
	hide()
	get_tree().node_added.connect(_al_agregar_nodo)
	_buscar_en(get_tree().root)


## "E: hablar con Aurelio" -> ["E", "Hablar con Aurelio"]. Sin "X: " adelante la
## tecla queda vacía ("La pila de la abuela").
static func partir(texto: String) -> PackedStringArray:
	var limpio := texto.strip_edges()
	var dos_puntos := limpio.find(":")
	if dos_puntos > 0 and dos_puntos <= 3:
		var accion := limpio.substr(dos_puntos + 1).strip_edges()
		return PackedStringArray([limpio.substr(0, dos_puntos).strip_edges(), accion.left(1).to_upper() + accion.substr(1)])
	return PackedStringArray(["", limpio])


## Lo que hace C con [param item] en la casilla de enfrente ("" si nada).
static func verbo_herramienta(item: ItemData) -> String:
	if item == null:
		return ""
	match item.tipo:
		ItemData.Tipo.HERRAMIENTA:
			match item.herramienta:
				ItemData.Herramienta.AZADON:
					return "Arar"
				ItemData.Herramienta.REGADERA:
					return "Regar"
				ItemData.Herramienta.HACHA:
					return "Hachar"
				ItemData.Herramienta.PICO:
					return "Picar"
				ItemData.Herramienta.MACHETE:
					return "Machetear"
		ItemData.Tipo.SEMILLA:
			return "Sembrar"
		ItemData.Tipo.COLOCABLE:
			return "Poner %s" % item.nombre.to_lower()
	if item.abono > 0:
		return "Echar %s" % item.nombre.to_lower()
	return ""


func _al_agregar_nodo(nodo: Node) -> void:
	if _es_aviso(nodo):
		_registrar(nodo)


func _buscar_en(nodo: Node) -> void:
	if _es_aviso(nodo):
		_registrar(nodo)
	for hijo in nodo.get_children():
		_buscar_en(hijo)


## Un Label del mundo (no de una ventana) que hace de aviso de acción.
func _es_aviso(nodo: Node) -> bool:
	if not nodo is Label or nodo == _accion or nodo == _tecla:
		return false
	if not (nodo.name == &"Aviso" or nodo.is_in_group(GRUPO)):
		return false
	return nodo.get_parent() is Node2D


func _registrar(etiqueta: Label) -> void:
	if etiqueta in _avisos:
		return
	_avisos.append(etiqueta)
	etiqueta.self_modulate.a = 0.0
	etiqueta.tree_exiting.connect(_olvidar.bind(etiqueta), CONNECT_ONE_SHOT)


func _olvidar(etiqueta: Label) -> void:
	_avisos.erase(etiqueta)


func _process(_delta: float) -> void:
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if get_tree().paused or jugador == null or (jugador is Jugador and jugador.desmayada):
		_mostrar("", Vector2.ZERO)
		return
	var mejor: Label = null
	var mejor_distancia := INF
	for etiqueta in _avisos:
		if not is_instance_valid(etiqueta) or not etiqueta.is_visible_in_tree() or etiqueta.text.strip_edges() == "":
			continue
		var dueno := etiqueta.get_parent() as Node2D
		var distancia := dueno.global_position.distance_to(jugador.global_position) + float(dueno.get_meta(Cercania.EXTRA, 0.0))
		if distancia < mejor_distancia:
			mejor = etiqueta
			mejor_distancia = distancia
	if mejor:
		var transformada := mejor.get_global_transform_with_canvas()
		_mostrar(mejor.text, transformada * Vector2(mejor.size.x / 2, mejor.size.y))
		return
	var cursor := get_tree().get_first_node_in_group(GRUPO_CURSOR) as CanvasItem
	var verbo := verbo_herramienta(Partida.item_en_mano())
	if cursor and cursor.is_visible_in_tree() and verbo != "":
		var punto := cursor.get_global_transform_with_canvas() * Vector2(8, -2)
		_mostrar("C: " + verbo, punto)
		return
	_mostrar("", Vector2.ZERO)


## Muestra [param texto] con la plaquita centrada sobre [param punto] (abajo al centro).
func _mostrar(texto: String, punto: Vector2) -> void:
	texto_actual = texto
	if texto == "":
		hide()
		return
	var partes := partir(texto)
	_tecla.text = partes[0]
	_caja_tecla.visible = partes[0] != ""
	_accion.text = partes[1]
	show()
	reset_size()
	var pantalla := get_viewport_rect().size
	var arriba_izquierda := (punto - Vector2(size.x / 2, size.y + SEPARACION)).round()
	position = arriba_izquierda.clamp(MARGEN, pantalla - size - MARGEN)
