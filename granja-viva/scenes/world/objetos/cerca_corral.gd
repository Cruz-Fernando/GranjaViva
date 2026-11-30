extends Node2D
## Los tramos caídos de la cerca del corral viejo (sus hijos TramoCerca) y el
## aviso de la entrada, que cuenta cómo va la misión. La lógica está en
## CercaCorral (sim/cerca_corral.gd).

## El aviso a la entrada del corral (Granja/AvisoCorral).
@export var aviso: Aviso


func _ready() -> void:
	for hijo in get_children():
		if hijo is TramoCerca:
			hijo.reparado.connect(func(_n: int) -> void: actualizar_aviso())
	# La abuela regala a Lucero en una escena: el aviso pasa a "Corral de Lucero".
	Gente.relaciones.cambio.connect(_al_cambiar_relacion)
	actualizar_aviso()


func actualizar_aviso() -> void:
	if aviso:
		aviso.texto = CercaCorral.texto_aviso(Gente.relaciones.banderas)


func _al_cambiar_relacion(_personaje: StringName) -> void:
	actualizar_aviso()
