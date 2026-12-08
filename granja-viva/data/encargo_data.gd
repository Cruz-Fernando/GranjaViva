class_name EncargoData
extends Resource
## Un encargo que un vecino le pide a Diana (el favor_pide de las fichas): qué
## objeto, cuántos, en cuántos días y cuánto paga. Un .tres por encargo en
## data/encargos/pedidos/; se cargan solos (EncargosSim.cargar_carpeta).
##
## Un encargo paga entre el 110 y el 125 % de lo que daría la tienda
## (docs/diseno/economia.md). Todos los números son para validar con Diana
## (ver docs/diseno/encargos_y_junta.md).

@export var id: StringName
## Quién lo pide: el id del vecino en data/personajes/personajes.json.
@export var vecino: StringName
## El objeto que pide (id de data/items/).
@export var objeto: StringName
@export_range(1, 99) var cantidad: int = 1
## Lo que pide dicho en corto, para el panel, la radio y los avisos: "12 huevos".
@export var que: String = ""
## Días que tiene Diana desde que lo acepta. Con 3, si lo acepta el lunes lo puede
## entregar hasta el jueves; el viernes ya venció.
@export_range(1, 28) var plazo: int = 3
## Duraznos que paga al entregarlo completo.
@export_range(0, 99999) var pago: int = 0
## Lo que dice el vecino al pedirlo. Marcas: {que}, {pago}, {plazo} y {diana}.
@export_multiline var texto_pide: String = ""
## Bandera de la historia que hace falta para que lo pida: lo que Diana ya puede
## producir (primera_gallina para los huevos, lucero_regalada para la leche...).
## Vacía: lo puede pedir desde el principio.
@export var requiere_bandera: String = ""

@export_group("Recompensa")
## Un regalo además del pago (id de data/items/; vacío: ninguno) y cuántos.
@export var regalo: StringName = &""
@export_range(0, 99) var regalo_cantidad: int = 0
## Cariño (en puntos) y confianza que suben al cumplirlo. Los de
## docs/personajes/relaciones.md: +5 y +8, y queda con gratitud.
@export var carino: int = 5
@export var confianza: int = 8

@export_group("Si vence")
## Lo que baja si Diana lo acepta y no lo entrega a tiempo (relaciones.md: −3 y
## −10, y queda con molestia).
@export var carino_vencido: int = -3
@export var confianza_vencido: int = -10

## De dónde sale cada número y qué falta validar.
@export_multiline var notas: String = ""


## El texto con las marcas cambiadas (menos {diana}, que la pone Gente.preparar).
func preparar(texto: String) -> String:
	return texto.replace("{que}", que).replace("{pago}", str(pago)).replace("{plazo}", str(plazo))
