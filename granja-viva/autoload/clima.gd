extends Node
## El clima del día: "sol", "nublado" o "lluvia", y el de mañana (para la radio).
## Se elige al amanecer con las probabilidades de la temporada (data/clima/clima.tres).
## La lógica está en ClimaSim (sim/clima_sim.gd); aquí solo se mueve con el reloj.
##
## Cuando cambia avisa con EventBus.clima_cambiado(hoy, manana). Lo dibuja
## scenes/world/lluvia.tscn. Si mañana llueve, Partida deja los cultivos regados
## al terminar el día.

const DATOS := "res://data/clima/clima.tres"

var sim := ClimaSim.new(load(DATOS))
## "sol", "nublado" o "lluvia" (las constantes de ClimaSim).
var hoy: String:
	get:
		return sim.hoy
var manana: String:
	get:
		return sim.manana


func _ready() -> void:
	sim.empezar(TimeManager.fecha)
	# Se conecta antes que el SaveManager (va después en la lista de autoloads):
	# el guardado de la mañana ya lleva el clima nuevo.
	TimeManager.dia_empezado.connect(_al_empezar_dia)


func llueve() -> bool:
	return sim.llueve_hoy()


func llueve_manana() -> bool:
	return sim.llueve_manana()


## Para el guardado.
func guardar() -> Dictionary:
	return sim.guardar()


## Lo carga después del reloj: si falta el de mañana, se sortea con la fecha cargada.
func cargar(datos: Dictionary) -> void:
	sim.cargar(datos, TimeManager.fecha)
	EventBus.clima_cambiado.emit(hoy, manana)


## Pone un clima a mano (pruebas y escenas de la historia).
func poner(de_hoy: String, de_manana := "") -> void:
	cargar({"hoy": de_hoy, "manana": de_manana if de_manana != "" else manana})


func _al_empezar_dia(fecha: Fecha) -> void:
	sim.amanecer(fecha)
	EventBus.clima_cambiado.emit(hoy, manana)
