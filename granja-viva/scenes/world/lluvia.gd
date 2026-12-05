class_name Lluvia
extends CanvasLayer
## Lo que se ve del clima: gotas que caen y una luz más gris cuando llueve, y un
## poco más apagada cuando está nublado. Solo al aire libre: en la casa, los
## interiores y la cueva no llueve.
##
## Es temporal y sencilla, aislada en esta escena para que el artista la mejore
## sin tocar nada más. Va en main.tscn, antes del HUD (la interfaz no se tiñe).
## Escucha EventBus.clima_cambiado y EventBus.mapa_cargado; no guarda estado.

const INTERIORES := "res://scenes/world/interiores/"
const BAJO_TECHO: Array[String] = ["res://scenes/world/casa_abuela.tscn", "res://scenes/world/cueva.tscn"]
## El color que se multiplica sobre el mundo con cada clima.
const TINTES := {
	ClimaSim.SOL: Color.WHITE,
	ClimaSim.NUBLADO: Color(0.88, 0.89, 0.93),
	ClimaSim.LLUVIA: Color(0.68, 0.71, 0.8),
}

## Si el mapa donde está Diana es al aire libre.
var al_aire_libre := true

@onready var _gotas: CPUParticles2D = $Gotas
@onready var _tinte: ColorRect = $Tinte


func _ready() -> void:
	EventBus.clima_cambiado.connect(func(_hoy: String, _manana: String) -> void: actualizar())
	EventBus.mapa_cargado.connect(_al_cargar_mapa)
	actualizar()


## Si en ese mapa se ve el cielo.
static func es_al_aire_libre(ruta: String) -> bool:
	return not ruta.begins_with(INTERIORES) and ruta not in BAJO_TECHO


## El clima que se ve aquí: bajo techo siempre parece despejado.
func clima_visible() -> String:
	return Clima.hoy if al_aire_libre else ClimaSim.SOL


func esta_lloviendo() -> bool:
	return _gotas.emitting


func actualizar() -> void:
	var clima := clima_visible()
	_gotas.emitting = clima == ClimaSim.LLUVIA
	_gotas.visible = _gotas.emitting
	_tinte.color = TINTES.get(clima, Color.WHITE)
	_tinte.visible = clima != ClimaSim.SOL


func _al_cargar_mapa(ruta: String) -> void:
	al_aire_libre = es_al_aire_libre(ruta)
	actualizar()
