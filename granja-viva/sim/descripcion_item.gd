class_name DescripcionItem
extends RefCounted
## El texto corto que explica un objeto en la tienda y en la mochila.
##
## Si la ficha trae su propia descripción (ItemData.descripcion) se usa esa; si no,
## se arma con lo que dice la ficha: qué cultivo da una semilla y en cuántos días,
## cuánta energía gasta una herramienta, si sirve de alimento o de abono...


## La descripción de [param item]. [param nombre_de] convierte el id de un objeto
## en su nombre (para "Da mazorca"); sin él se usa el id.
static func de(item: ItemData, nombre_de := Callable()) -> String:
	if item == null:
		return ""
	if item.descripcion.strip_edges() != "":
		return item.descripcion.strip_edges()
	return _generada(item, nombre_de)


## Lo que cambia según el tipo de objeto.
static func _generada(item: ItemData, nombre_de: Callable) -> String:
	match item.tipo:
		ItemData.Tipo.HERRAMIENTA:
			return _de_herramienta(item)
		ItemData.Tipo.SEMILLA:
			return _de_semilla(item, nombre_de)
		ItemData.Tipo.COLOCABLE:
			if item.mejora:
				return "Se pone con E en el %s." % _lugar_mejora(item.mejora)
			return "Se pone en la finca: elíjalo en la barra y úselo frente a una casilla libre."
		ItemData.Tipo.ANIMAL:
			var especie := String(item.raza.especie) if item.raza else "animal"
			return "Llega a la finca (no va a la mochila). Necesita sitio en su %s." % ("gallinero" if especie == "gallina" else "corral")
	if item.mejora:
		return "Se pone con E en el %s." % _lugar_mejora(item.mejora)
	if item.abono > 0:
		return "Abono: échelo en tierra arada para que rinda más."
	if item.es_alimento():
		return "Alimento para los animales: se echa en el comedero."
	if item.cargas_compost > 0:
		return "Sirve para la compostera."
	return "Se vende en la tienda o en el cajón de envío."


static func _de_herramienta(item: ItemData) -> String:
	var que := ""
	match item.herramienta:
		ItemData.Herramienta.AZADON:
			que = "Ara la tierra para sembrar."
		ItemData.Herramienta.REGADERA:
			que = "Riega lo sembrado. Se llena en la quebrada o en la pila."
			if item.capacidad_agua > 0:
				que += " Le caben %d cargas." % item.capacidad_agua
		ItemData.Herramienta.HACHA:
			que = "Corta árboles y arbustos; da leña."
		ItemData.Herramienta.PICO:
			que = "Parte piedras y desara la tierra."
		ItemData.Herramienta.MACHETE:
			que = "Corta la maleza de tres casillas de una vez y tumba el plátano."
		_:
			que = "Herramienta."
	if item.energia_por_uso > 0:
		que += " Gasta %d de energía por uso." % item.energia_por_uso
	return que


static func _de_semilla(item: ItemData, nombre_de: Callable) -> String:
	var cultivo := item.cultivo
	if cultivo == null:
		return "Semilla: se siembra en tierra arada."
	var producto := String(cultivo.producto)
	if nombre_de.is_valid() and producto != "":
		producto = String(nombre_de.call(cultivo.producto))
	elif ResourceLoader.exists("res://data/items/%s.tres" % producto):
		producto = (load("res://data/items/%s.tres" % producto) as ItemData).nombre
	var texto := "Se siembra en tierra arada y se riega cada día. Da %s en %d días." % [producto.to_lower(), cultivo.dias_a_cosecha]
	if cultivo.rebrota_cada > 0:
		texto += " Vuelve a dar cada %d días." % cultivo.rebrota_cada
	return texto


static func _lugar_mejora(mejora: MejoraData) -> String:
	match String(mejora.se_pone_en):
		"comedero":
			return "comedero"
		"bebedero":
			return "bebedero"
		"nidal", "gallinero":
			return "gallinero"
	return String(mejora.se_pone_en) if mejora.se_pone_en != &"" else "gallinero"

