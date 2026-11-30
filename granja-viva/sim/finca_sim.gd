class_name FincaSim
extends RefCounted
## Lo que Diana le cambia a la finca: árboles talados, piedras y maleza quitadas,
## cercas y caminos construidos y terrenos comprados.
##
## El mapa de la finca se vuelve a crear cada vez que se entra; al cargar le
## pregunta a FincaSim qué cambió para dejarlo como Diana lo dejó.

## Cosas del mapa original que ya no están. La clave es el nombre del nodo
## (por ejemplo "arbol:Arbol12") o la casilla (ver clave_celda()).
var _quitados := {}
## Lo que Diana construyó: casilla -> id del objeto colocado.
var _colocados := {}
## Golpes que lleva cada cosa que todavía no cae.
var _golpes := {}
var _desbloqueados := {}


static func clave_celda(celda: Vector2i) -> String:
	return "celda:%d,%d" % [celda.x, celda.y]


func quitar(clave: String) -> void:
	_quitados[clave] = true
	_golpes.erase(clave)


func esta_quitado(clave: String) -> bool:
	return _quitados.has(clave)


func quitados() -> Array:
	return _quitados.keys()


## Suma un golpe. Devuelve true cuando ya recibió los necesarios para caer.
func golpear(clave: String, necesarios: int) -> bool:
	var llevados: int = _golpes.get(clave, 0) + 1
	if llevados >= necesarios:
		_golpes.erase(clave)
		return true
	_golpes[clave] = llevados
	return false


func golpes(clave: String) -> int:
	return _golpes.get(clave, 0)


func colocar(celda: Vector2i, id: StringName) -> bool:
	if _colocados.has(celda):
		return false
	_colocados[celda] = id
	return true


## Quita lo construido en la casilla y devuelve qué era (o &"" si no había nada).
func retirar(celda: Vector2i) -> StringName:
	var id: StringName = _colocados.get(celda, &"")
	_colocados.erase(celda)
	return id


func colocado_en(celda: Vector2i) -> StringName:
	return _colocados.get(celda, &"")


func colocados() -> Dictionary:
	return _colocados


func desbloquear(id: StringName) -> void:
	_desbloqueados[id] = true


func esta_desbloqueado(id: StringName) -> bool:
	return _desbloqueados.has(id)


## Para el guardado.
func guardar() -> Dictionary:
	var colocados := []
	for celda: Vector2i in _colocados:
		colocados.append({"x": celda.x, "y": celda.y, "id": String(_colocados[celda])})
	return {
		"quitados": _quitados.keys(),
		"colocados": colocados,
		"golpes": _golpes.duplicate(),
		"desbloqueados": _desbloqueados.keys().map(func(id: StringName) -> String: return String(id)),
	}


func cargar(datos: Dictionary) -> void:
	_quitados.clear()
	_colocados.clear()
	_golpes.clear()
	_desbloqueados.clear()
	for clave in datos.get("quitados", []):
		_quitados[String(clave)] = true
	for d: Dictionary in datos.get("colocados", []):
		_colocados[Vector2i(int(d["x"]), int(d["y"]))] = StringName(d["id"])
	var golpes: Dictionary = datos.get("golpes", {})
	for clave in golpes:
		_golpes[String(clave)] = int(golpes[clave])
	for id in datos.get("desbloqueados", []):
		_desbloqueados[StringName(id)] = true
