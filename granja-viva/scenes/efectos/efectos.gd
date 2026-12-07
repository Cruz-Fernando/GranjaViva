class_name Efectos
extends RefCounted
## Partículas cortas para que el trabajo se sienta ("jugo"): tierra al arar,
## astillas al talar, polvo y chispas al picar, gotas al regar, hojas al
## arrancar maleza, un brillo al recoger algo, polvito al caminar y burbujas al
## llenar la regadera y puñaditos de compost.
##
## Son solo adorno: se llaman después de que la acción ya pasó y no cambian nada.
## Cada efecto es un CPUParticles2D de un solo disparo, sin textura (cuadritos de
## 1-2 px con colores de la paleta), que se borra solo al terminar. Se cuelga del
## mismo padre que Diana para que el y-sort lo ponga delante o detrás de ella.
##
## Uso: Efectos.en(self, &"astillas", posicion_global)
##      Efectos.en_celda(mapa, celda, &"tierra")
##      Efectos.recoger(self, posicion_global)   # brillo + Diana se agacha + sonido
##      Efectos.agachar(self)                    # solo Diana se agacha

const TAMANO_TILE := 16

## Colores de la paleta (docs/arte/GUIA_ESTILO.md).
const ARADA := [Color8(110, 74, 48), Color8(85, 55, 34), Color8(132, 92, 60), Color8(154, 110, 66)]
const AGUA := [Color8(111, 168, 214), Color8(205, 230, 242), Color8(63, 127, 179)]
const MADERA := [Color8(168, 116, 63), Color8(138, 90, 52), Color8(214, 176, 120)]
const PIEDRA := [Color8(184, 180, 168), Color8(150, 146, 136), Color8(214, 205, 184)]
const CHISPAS := [Color8(240, 204, 70), Color8(240, 140, 40), Color8(250, 244, 230)]
const HOJAS := [Color8(96, 160, 64), Color8(142, 198, 92), Color8(128, 146, 52), Color8(150, 160, 64)]
const BRILLO := [Color8(240, 204, 70), Color8(255, 244, 180), Color8(250, 248, 242)]
const COMPOST := [Color8(85, 55, 34), Color8(56, 37, 25), Color8(92, 64, 44)]
const POLVO := [Color8(208, 163, 108), Color8(185, 138, 86)]

## Cada efecto: cuántas partículas, vida (s), colores, velocidad mínima y máxima,
## dispersión (grados alrededor de "arriba"), gravedad, freno, tamaño máximo (px)
## y medio ancho de la zona de donde salen.
const RECETAS := {
	&"tierra": {"cantidad": 10, "vida": 0.45, "colores": ARADA, "vel": Vector2(30, 60), "abre": 70.0, "gravedad": 220.0, "tamano": 2.0, "ancho": 5.0},
	&"terrones": {"cantidad": 5, "vida": 0.35, "colores": ARADA, "vel": Vector2(15, 35), "abre": 60.0, "gravedad": 200.0, "tamano": 2.0, "ancho": 3.0},
	&"gotas": {"cantidad": 10, "vida": 0.35, "colores": AGUA, "vel": Vector2(18, 40), "abre": 55.0, "gravedad": 220.0, "tamano": 1.0, "ancho": 6.0},
	&"astillas": {"cantidad": 8, "vida": 0.5, "colores": MADERA, "vel": Vector2(40, 75), "abre": 80.0, "gravedad": 260.0, "tamano": 2.0, "ancho": 3.0},
	&"polvo": {"cantidad": 8, "vida": 0.55, "colores": PIEDRA, "vel": Vector2(12, 30), "abre": 90.0, "gravedad": -10.0, "freno": 30.0, "tamano": 3.0, "ancho": 5.0},
	&"chispas": {"cantidad": 5, "vida": 0.25, "colores": CHISPAS, "vel": Vector2(50, 90), "abre": 75.0, "gravedad": 150.0, "tamano": 1.0, "ancho": 2.0},
	&"hojas": {"cantidad": 8, "vida": 0.6, "colores": HOJAS, "vel": Vector2(25, 50), "abre": 80.0, "gravedad": 90.0, "freno": 20.0, "tamano": 2.0, "ancho": 5.0},
	&"brillo": {"cantidad": 6, "vida": 0.6, "colores": BRILLO, "vel": Vector2(10, 22), "abre": 35.0, "gravedad": -10.0, "tamano": 1.0, "ancho": 5.0},
	&"llenar": {"cantidad": 4, "vida": 0.28, "colores": AGUA, "vel": Vector2(10, 24), "abre": 30.0, "gravedad": -20.0, "tamano": 1.0, "ancho": 4.0},
	&"compost": {"cantidad": 5, "vida": 0.28, "colores": COMPOST, "vel": Vector2(6, 16), "abre": 50.0, "gravedad": 240.0, "tamano": 2.0, "ancho": 4.0},
	&"pasos": {"cantidad": 3, "vida": 0.3, "colores": POLVO, "vel": Vector2(6, 14), "abre": 70.0, "gravedad": 0.0, "freno": 20.0, "tamano": 2.0, "ancho": 3.0},
}
## Efectos que son la suma de otros.
const COMBINADOS := {
	&"piedra": [&"polvo", &"chispas"],
	&"arbusto": [&"astillas", &"hojas"],
}


## Suelta el efecto [param tipo] en [param donde] (coordenadas del mundo).
## [param nodo] es cualquier nodo que esté en el árbol (el que llama).
static func en(nodo: Node, tipo: StringName, donde: Vector2) -> void:
	if not nodo.is_inside_tree():
		return
	if COMBINADOS.has(tipo):
		for parte: StringName in COMBINADOS[tipo]:
			en(nodo, parte, donde)
		return
	var receta: Dictionary = RECETAS.get(tipo, {})
	if receta.is_empty():
		push_warning("No hay efecto '%s'" % tipo)
		return
	var particulas := _crear(receta)
	_padre(nodo).add_child(particulas)
	particulas.global_position = donde
	particulas.emitting = true


## El efecto sobre el suelo de una casilla del mapa ([param mapa] en el origen
## de sus casillas, como MapaFinca).
static func en_celda(mapa: Node2D, celda: Vector2i, tipo: StringName) -> void:
	en(mapa, tipo, mapa.to_global(Vector2(celda * TAMANO_TILE) + Vector2(8, 12)))


## Diana recoge algo: un brillo pequeño donde estaba, ella se agacha y suena.
static func recoger(nodo: Node, donde: Vector2) -> void:
	en(nodo, &"brillo", donde)
	agachar(nodo)
	Sonido.tocar(&"cosechar")


## Diana se agacha (si está en el mapa). Ver Jugador.agacharse().
static func agachar(nodo: Node) -> void:
	if nodo.is_inside_tree():
		nodo.get_tree().call_group(&"jugador", &"agacharse")


static func _crear(receta: Dictionary) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = receta["cantidad"]
	p.lifetime = receta["vida"]
	p.direction = Vector2.UP
	p.spread = receta["abre"]
	p.initial_velocity_min = receta["vel"].x
	p.initial_velocity_max = receta["vel"].y
	p.gravity = Vector2(0, receta["gravedad"])
	p.damping_min = receta.get("freno", 0.0)
	p.damping_max = receta.get("freno", 0.0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = receta["tamano"]
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(receta["ancho"], 1.0)
	p.color_initial_ramp = _colores(receta["colores"])
	p.color_ramp = _desvanecer()
	p.finished.connect(p.queue_free)
	return p


## Gradiente "a saltos": cada partícula sale de uno de los colores, sin mezclas.
static func _colores(colores: Array) -> Gradient:
	var offsets := PackedFloat32Array()
	var lista := PackedColorArray()
	for i in colores.size():
		offsets.append(float(i) / colores.size())
		lista.append(colores[i])
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = offsets
	g.colors = lista
	return g


## Se ve entera la mayor parte de su vida y se apaga al final.
static func _desvanecer() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	return g


## Junto a Diana, para que el y-sort ordene el efecto con ella, los árboles y las casas.
static func _padre(nodo: Node) -> Node:
	var jugador := nodo.get_tree().get_first_node_in_group(&"jugador")
	if jugador and jugador.get_parent():
		return jugador.get_parent()
	return nodo.get_tree().current_scene if nodo.get_tree().current_scene else nodo
