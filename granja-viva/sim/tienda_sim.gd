class_name TiendaSim
extends RefCounted
## Precios de una tienda según lo que el tendero siente por Diana.
## Las reglas salen de docs/personajes/relaciones.md ("Por cariño"):
##
##   corazones   nivel        lo que Diana paga
##   −3 a −1     Resentido    +25 %
##   0 a 1       Distante     +10 %
##   2 a 3       Conocido     normal
##   4 a 5       Amigo        −5 %
##   6 a 10      Buen amigo   −10 %
##
## Una molestia de 2 o más suma otro 10 %. Al vender pasa lo contrario: con
## cariño el tendero paga más y resentido paga menos, en la misma proporción,
## pero siempre entre el 90 y el 110 % del precio de venta (decidido por el
## usuario el 05/12/2026): así la tienda paga más que el cajón de envío (80 %).

const MOLESTIA_QUE_SUBE := 2.0
const RECARGO_POR_MOLESTIA := 0.10
## Lo menos y lo más que paga el tendero, como parte del precio de venta.
const PAGO_MINIMO := 0.90
const PAGO_MAXIMO := 1.10


## Cuánto se multiplica el precio normal de lo que Diana compra. 1.0 es el normal.
static func factor(corazones: int, molestia := 0.0) -> float:
	var f := 1.0
	if corazones < 0:
		f = 1.25
	elif corazones <= 1:
		f = 1.10
	elif corazones <= 3:
		f = 1.0
	elif corazones <= 5:
		f = 0.95
	else:
		f = 0.90
	if molestia >= MOLESTIA_QUE_SUBE:
		f += RECARGO_POR_MOLESTIA
	return f


## Nombre del trato, para mostrarlo en la tienda.
static func nivel(corazones: int) -> String:
	if corazones < 0:
		return "Resentido"
	if corazones <= 1:
		return "Distante"
	if corazones <= 3:
		return "Conocido"
	if corazones <= 5:
		return "Amigo"
	if corazones <= 7:
		return "Buen amigo"
	return "Cercano"


## Lo que Diana paga por una unidad. Nunca menos de 1 Dz.
static func precio_compra(base: int, f: float) -> int:
	return maxi(1, roundi(base * f))


## Lo que el tendero le paga a Diana por una unidad.
## El factor se invierte alrededor de 1: si a ella le cobra 10 % más, le paga 10 % menos.
## Nunca baja del 90 % ni pasa del 110 % (PAGO_MINIMO y PAGO_MAXIMO).
static func precio_venta(base: int, f: float) -> int:
	return maxi(0, roundi(base * clampf(2.0 - f, PAGO_MINIMO, PAGO_MAXIMO)))


## "+10 %", "-5 %" o "precio normal".
static func texto_factor(f: float) -> String:
	var porcentaje := roundi((f - 1.0) * 100)
	if porcentaje == 0:
		return "precio normal"
	return ("+%d %%" if porcentaje > 0 else "-%d %%") % absi(porcentaje)


## Lo que Diana paga, en % del precio normal (110 si le cobran 10 % más).
static func porcentaje_compra(f: float) -> int:
	return roundi(f * 100)


## Lo que el tendero paga, en % del precio de venta (entre 90 y 110).
static func porcentaje_venta(f: float) -> int:
	return roundi(clampf(2.0 - f, PAGO_MINIMO, PAGO_MAXIMO) * 100)


## La explicación del trato para la tienda: "Aurelio la trata como distante
## (1 corazón): le cobra el 110 % y le paga el 90 % de lo normal."
static func texto_trato(nombre: String, corazones: int, f: float) -> String:
	var cuantos := "%d corazón" % corazones if absi(corazones) == 1 else "%d corazones" % corazones
	var cobra := porcentaje_compra(f)
	var paga := porcentaje_venta(f)
	var texto := "%s la trata como %s (%s): " % [nombre, nivel(corazones).to_lower(), cuantos]
	if cobra == 100 and paga == 100:
		return texto + "precios normales."
	return texto + "le cobra el %d %% y le paga el %d %% de lo normal." % [cobra, paga]


## Cuántas unidades de [param precio] alcanza a pagar con [param dinero].
static func cuantos_alcanzan(precio: int, dinero: int) -> int:
	if precio <= 0:
		return 0
	return maxi(0, floori(float(dinero) / precio))
