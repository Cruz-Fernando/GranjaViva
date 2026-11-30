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
## Sube cuando cambie la forma del archivo, para poder convertir partidas viejas.
const VERSION := 1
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
		"partida": Partida.guardar(),
		"gente": Gente.guardar(),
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
	aplicar(leido)
	return true


## Deja cada sistema como dicen los datos (los mismos que devuelve datos()).
func aplicar(guardado: Dictionary) -> void:
	TimeManager.cargar(guardado["tiempo"])
	Partida.cargar(guardado["partida"])
	Gente.cargar(guardado.get("gente", {}))
	Recolectable.registro.cargar(guardado.get("recolectables", {}))
	partida_cargada.emit()


func borrar() -> void:
	if existe():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


func _al_empezar_dia(_fecha: Fecha) -> void:
	if activo:
		guardar()
