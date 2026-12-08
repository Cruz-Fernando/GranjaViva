extends Node2D
## Hace que los hijos que se agregan por código (las matas del campo) usen el
## material de este nodo, para que se mezan con el viento sin tocar campo.gd.


func _ready() -> void:
	child_entered_tree.connect(_al_entrar)
	for hijo in get_children():
		_al_entrar(hijo)


func _al_entrar(hijo: Node) -> void:
	if hijo is CanvasItem:
		(hijo as CanvasItem).use_parent_material = true
