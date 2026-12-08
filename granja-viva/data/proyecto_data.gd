class_name ProyectoData
extends Resource
## Un proyecto de la Junta de Acción Comunal: lo que la vereda necesita y no
## tiene (el puente colgante, el camino real, la Reserva, la antena). Diana aporta
## objetos y Duraznos en el tablero de la casa comunal; cuando se completa todo,
## la Junta lo termina y cambia el mundo. Un .tres por proyecto en data/junta/;
## se cargan solos (JuntaSim.cargar_carpeta). Números para validar con Diana
## (ver docs/diseno/encargos_y_junta.md).

@export var id: StringName
@export var nombre: String = ""
## Lo que dice el tablero del proyecto y de lo que pasa al terminarlo.
@export_multiline var descripcion: String = ""
## Orden en el tablero (de menor a mayor).
@export var orden: int = 0
## Lo que hay que aportar: id del objeto (data/items/) → cuántos.
@export var aportes: Dictionary = {}
## Duraznos que hay que aportar.
@export_range(0, 99999) var dinero: int = 0
## Bandera que hace falta para que salga en el tablero (otro proyecto
## terminado, por ejemplo). Vacía: desde que se abre el tablero.
@export var requiere_bandera: String = ""
## Bandera que queda al terminarlo. Vacía: "proyecto_<id>_hecho".
@export var bandera: String = ""
## Lo que dice el HUD al terminarlo, después de "¡La Junta terminó <nombre>!".
@export var aviso: String = ""

@export_group("Recompensa")
## Cariño que sube con todos los vecinos que Diana ya conoce, y el de Don Efraín.
@export var carino_todos: int = 2
@export var carino_efrain: int = 5
## Un regalo de la Junta (id de data/items/; vacío: ninguno) y cuántos.
@export var regalo: StringName = &""
@export_range(0, 99) var regalo_cantidad: int = 0
## Lo que se suma a la parte que paga el cajón de envío (0,1: del 80 al 90 %).
@export_range(0.0, 0.5, 0.01) var bono_cajon: float = 0.0

## Para el equipo: de dónde salen los números.
@export_multiline var notas: String = ""


func bandera_hecho() -> String:
	return bandera if bandera != "" else "proyecto_%s_hecho" % id
