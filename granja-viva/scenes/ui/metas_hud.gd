class_name MetasHud
extends RefCounted
## Pone en el HUD lo de las metas de Diana (autoload Metas): el panel de
## objetivos bajo el reloj (PanelObjetivos) y la ventana de los tableros
## (VentanaTablero). hud.gd lo llama con una sola línea para no
## mezclar su código con el de las metas.


static func agregar_a(hud: CanvasLayer) -> void:
	var panel := PanelObjetivos.new()
	panel.name = "Objetivos"
	hud.add_child(panel)
	# Debajo de las ventanas (mochila, tienda, libreta), como los corazones.
	hud.move_child(panel, 0)
	var tablero := VentanaTablero.new()
	tablero.name = "Tablero"
	hud.add_child(tablero)
	# Debajo del fundido negro de la noche, como las demás ventanas.
	var fundido := hud.get_node_or_null("Fundido")
	if fundido:
		hud.move_child(tablero, fundido.get_index())
