class_name EnemigosData
extends Resource
## Dónde y cuándo aparecen los bichos: los panales y avisperos de los árboles, las
## culebras del pasto alto y los eventos de la noche en el gallinero (ratas y zorro).
## Un solo .tres (data/enemigos/enemigos.tres) que carga Partida. Cómo se porta cada
## bicho está en su EnemigoData. Ver docs/diseno/vida_y_enemigos.md.
##
## Los lugares se escriben con la ruta del mapa y el nodo dentro de él:
## {"res://scenes/world/finca.tscn": ["Arboles/Arbol97"]}.

## De dónde sale cada número y qué falta validar.
@export_multiline var notas: String = ""

@export_group("Bichos")
@export var abeja: EnemigoData
@export var avispa: EnemigoData
@export var culebra: EnemigoData
@export var rata: EnemigoData
@export var zorro: EnemigoData

@export_group("Panales y avisperos")
## Panales de abejas con que empieza la partida: ruta del mapa -> nodos de árboles.
@export var panales_iniciales: Dictionary = {}
## Avisperos con que empieza la partida, igual.
@export var avisperos_iniciales: Dictionary = {}
## Avisperos colgados en los aleros de las casas (docs/diseno/vida_y_enemigos.md):
## ruta del mapa -> {nodo de la casa: dónde cuelga, en px desde el pie de la casa}.
## Se ponen al empezar la partida como los avisperos_iniciales. Las casas no se
## talan: el avispero se queda ahí y se calma con humo.
@export var avisperos_aleros: Dictionary = {}
## Árboles del monte donde puede llegar un enjambre nuevo al amanecer.
@export var arboles_monte: Dictionary = {}
## Probabilidad de que llegue un enjambre nuevo a un árbol del monte cada amanecer.
@export_range(0.0, 1.0, 0.01) var probabilidad_enjambre_nuevo: float = 0.15
## No llegan más enjambres a un mapa que ya tiene tantos panales.
@export_range(0, 20) var maximo_panales_por_mapa: int = 4
## Si Diana se queda tanto tiempo (s) a menos de radio_cerca (px) del panal, sale el enjambre.
@export_range(0.0, 200.0, 1.0) var radio_cerca_panal: float = 36.0
@export_range(0.0, 60.0, 0.5) var segundos_cerca_panal: float = 6.0
## El avispero es más bravo: se alborota más lejos y más rápido.
@export_range(0.0, 200.0, 1.0) var radio_cerca_avispero: float = 44.0
@export_range(0.0, 60.0, 0.5) var segundos_cerca_avispero: float = 3.0
## Segundos de calma después de que el enjambre se va, antes de que pueda salir otro.
@export_range(0.0, 120.0, 1.0) var segundos_reposo: float = 10.0
## Frascos de miel que da talar un árbol con el panal calmado.
@export_range(0, 20) var miel_por_panal: int = 3
## Sin talar: con el panal calmado y el ahumador en la mano, E saca estos frascos
## (cosechar el panal con humo, sin acabar con el árbol)...
@export_range(0, 20) var miel_sin_talar: int = 1
## ...una vez cada tantos días por panal. Para validar con Diana.
@export_range(1, 56) var dias_entre_miel: int = 3

@export_group("Ahumador")
## Id del objeto que echa humo (data/items/ahumador.tres).
@export var id_ahumador: StringName = &"ahumador"
## El humo alcanza panales y enjambres a esta distancia (px) de Diana.
@export_range(0.0, 200.0, 1.0) var radio_humo: float = 40.0
## Minutos de juego que el panal queda tranquilo con el humo (120 = unos 90 s reales).
@export_range(0, 1440) var minutos_calmado: int = 120

@export_group("Culebras")
## Zonas de pasto alto o monte donde puede haber una culebra: ruta del mapa -> lista de Rect2 en px.
@export var zonas_culebra: Dictionary = {}
## Probabilidad de que haya culebra en cada zona, cada día.
@export_range(0.0, 1.0, 0.01) var probabilidad_culebra: float = 0.35

@export_group("Noche en el gallinero")
## Mapa del gallinero y dónde están el comedero (las ratas) y la puerta (el zorro).
@export_file("*.tscn") var mapa_gallinero: String = "res://scenes/world/finca.tscn"
@export var nodo_comedero: String = "Granja/Comedero"
@export var nodo_puerta_gallinero: String = "Puntos/gallinero_puerta"
## Desde esta hora (minuto del día: 1080 = 6:00 p. m.) llegan las ratas y el zorro.
@export_range(0, 1560) var minuto_noche: int = 1080
## Probabilidad de ratas esta noche: sin comida en el comedero y con comida.
@export_range(0.0, 1.0, 0.01) var probabilidad_ratas: float = 0.08
@export_range(0.0, 1.0, 0.01) var probabilidad_ratas_con_comida: float = 0.35
@export_range(1, 6) var ratas_por_noche: int = 2
## Unidades del comedero que se comen las ratas si nadie las ahuyenta.
@export_range(0.0, 20.0, 0.5) var comida_que_comen_ratas: float = 2.0
## Probabilidad del zorro esta noche: con el gallinero cerrado y sin cerrar.
## El gallinero cuenta como cerrado con la bandera bandera_gallinero_cerrado, que
## Partida pone mientras la puerta esté cerrada (Partida.cambiar_puerta_gallinero).
## Si se sorteó el zorro pero la puerta se cierra antes de dormir, no hace daño.
@export_range(0.0, 1.0, 0.01) var probabilidad_zorro: float = 0.0
@export_range(0.0, 1.0, 0.01) var probabilidad_zorro_sin_cerrar: float = 0.05
@export var bandera_gallinero_cerrado: String = "gallinero_cerrado"
## Lo que baja el bienestar (0 a 1) de cada gallina si el zorro ronda toda la noche.
## No mueren (decisión del MVP).
@export_range(0.0, 1.0, 0.01) var bienestar_que_quita_zorro: float = 0.15


## Dónde cuelga el panal o avispero de ese nodo: lo de avisperos_aleros si es una
## casa, o [param defecto] (debajo de la copa de un árbol).
func colgado_en(ruta: String, nodo: String, defecto: Vector2) -> Vector2:
	var casas: Dictionary = avisperos_aleros.get(ruta, {})
	return casas.get(nodo, defecto)
