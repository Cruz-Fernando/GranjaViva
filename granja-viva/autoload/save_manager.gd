extends Node
## Guarda y carga la partida en un archivo JSON (user://save.json).
##
## Guarda solo cada mañana, después de dormir, como dice el diseño: la noche ya
## se simuló (cultivos, vecinos, venta del cajón) y el día empieza limpio.
## Cada sistema sabe guardarse con guardar() y cargar(); aquí solo se juntan.
##
## Solo la partida de verdad lo enciende (main.gd llama empezar() cuando es la
## escena principal). Las pruebas que instancian main no leen ni pisan el
## guardado del jugador.

signal partida_guardada
signal partida_cargada

const RUTA := "user://save.json"
## Sube cuando cambie la forma del archivo, para poder convertir partidas viejas
## (ver migrar()). 1: sin animales. 2: con los animales en "partida". 3: con el clima.
const VERSION := 3
## Lucero como la regala la abuela en la escena "ines_regala_lucero" (data/dialogos/ines.json).
## Sirve para devolvérsela a una partida de la versión 1, que no guardaba animales.
const LUCERO_REGALADA := {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7}
## Con `godot --path . -- --nueva-partida` se empieza de cero (borra el guardado).
const ARGUMENTO_NUEVA := "--nueva-partida"

var ruta := RUTA
## Si es false no guarda al dormir.
var activo := false


func _ready() -> void:
	TimeManager.dia_empezado.connect(_al_empezar_dia)


## Lo llama el juego al arrancar: enciende el guardado y carga la partida si hay una.
## Devuelve true si cargó una partida.
func empezar() -> bool:
	activo = true
	if ARGUMENTO_NUEVA in OS.get_cmdline_user_args():
		borrar()
	return existe() and cargar()


func existe() -> bool:
	return FileAccess.file_exists(ruta)


## Todo lo que se guarda, como diccionario simple.
func datos() -> Dictionary:
	return {
		"version": VERSION,
		"guardado_el": Time.get_datetime_string_from_system(),
		"tiempo": TimeManager.guardar(),
		"clima": Clima.guardar(),
		"partida": Partida.guardar(),
		"gente": Gente.guardar(),
		"metas": Metas.guardar(),
		"recolectables": Recolectable.registro.guardar(),
	}


## Escribe primero un archivo temporal y después lo cambia por el bueno: si el
## juego se cierra a la mitad, el guardado anterior no queda dañado.
func guardar() -> bool:
	var temporal := ruta + ".tmp"
	var archivo := FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo guardar en %s: %s" % [ruta, error_string(FileAccess.get_open_error())])
		return false
	archivo.store_string(JSON.stringify(datos(), "\t"))
	archivo.close()
	var error := DirAccess.rename_absolute(ProjectSettings.globalize_path(temporal), ProjectSettings.globalize_path(ruta))
	if error != OK:
		push_error("No se pudo guardar en %s: %s" % [ruta, error_string(error)])
		return false
	partida_guardada.emit()
	return true


## Lee el archivo y deja cada sistema como estaba. Devuelve false si no hay
## archivo, está dañado o es de una versión más nueva del juego.
func cargar() -> bool:
	if not existe():
		return false
	var leido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if not leido is Dictionary or not leido.has("version"):
		push_error("El guardado %s está dañado y no se cargó." % ruta)
		return false
	if int(leido["version"]) > VERSION:
		push_error("El guardado es de una versión más nueva del juego (%d)." % int(leido["version"]))
		return false
	aplicar(migrar(leido))
	return true


## Deja cada sistema como dicen los datos (los mismos que devuelve datos()).
func aplicar(guardado: Dictionary) -> void:
	TimeManager.cargar(guardado["tiempo"])
	Clima.cargar(guardado.get("clima", {}))
	Partida.cargar(guardado["partida"])
	Gente.cargar(guardado.get("gente", {}))
	# Los encargos y la Junta llegaron después: una partida vieja empieza sin ellos.
	Metas.cargar(guardado.get("metas", {}))
	Gente.anotar_animales(Partida.animales)
	Partida.anotar_puerta_gallinero()
	Partida.anotar_receta_compostera(false)
	Recolectable.registro.cargar(guardado.get("recolectables", {}))
	partida_cargada.emit()


## Convierte un guardado de una versión vieja al formato de hoy, paso a paso.
## No toca el diccionario que recibe.
static func migrar(guardado: Dictionary) -> Dictionary:
	var nuevo := guardado.duplicate(true)
	var version := int(nuevo.get("version", 1))
	if version < 2:
		_migrar_a_2(nuevo)
	if version < 3:
		# Antes no había clima: ese día hace sol y el de mañana se sortea al cargar.
		nuevo["clima"] = {}
	nuevo["version"] = VERSION
	return nuevo


## La versión 1 no guardaba animales: la partida queda sin gallinas. Pero si la
## abuela ya había regalado a Lucero (la bandera queda guardada con los vecinos),
## la escena no se repite, así que Lucero vuelve al corral como llegó.
static func _migrar_a_2(guardado: Dictionary) -> void:
	var partida: Dictionary = guardado.get("partida", {})
	guardado["partida"] = partida
	if partida.has("animales"):
		return
	var banderas: Dictionary = guardado.get("gente", {}).get("relaciones", {}).get("banderas", {})
	if not banderas.has(CercaCorral.BANDERA_LUCERO):
		partida["animales"] = {}
		return
	var animales := AnimalesSim.new()
	animales.recibir(&"vaca", LUCERO_REGALADA)
	partida["animales"] = animales.guardar()


func borrar() -> void:
	if existe():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


func _al_empezar_dia(_fecha: Fecha) -> void:
	if activo:
		guardar()
