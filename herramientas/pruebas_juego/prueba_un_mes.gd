extends Node
## Diana juega sola un mes (28 días) con todo prendido, los bichos incluidos: ara,
## siembra, riega hasta vaciar la regadera y la llena en la pila, cosecha, alimenta
## y da de beber a los animales, ordeña, recoge huevos y boñigas, hace compost,
## desgrana maíz, vende en el cajón y en la tienda, abre la libreta y la radio y
## duerme. Cada mañana revisa que nada tenga valores imposibles (dinero negativo,
## energía, agua de la regadera, fertilidad, salud de los animales...) y cada pocos
## días guarda, revuelve todo y carga: lo cargado tiene que ser igual a lo guardado.
## Al final mira que no se acumulen nodos de un día a otro.
## Usa un archivo de guardado aparte: no toca el del jugador.

const RUTA := "user://prueba_un_mes.json"
const DIAS := 28
## La huerta: una fila de casillas y Diana parada encima, mirando abajo.
const FILA := 20
const PRIMERA := 14
const CASILLAS := 10
## Dónde se llena la regadera: frente a la pila de la abuela.
const FRENTE_PILA := Vector2i(25, 13)
const SEMILLAS: Array[StringName] = [&"semilla_maiz", &"semilla_frijol", &"semilla_papa", &"semilla_pasto"]

var fallos := 0
var main: Node
var j: Jugador
var hud: Node
var nodos_base := -1
var huerfanos_base := -1
var hechos := {}  # lo que alcanzó a pasar en el mes (para el resumen)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		print("  FALLA " + msg)
		fallos += 1


func _contar(que: String, cuantos := 1) -> void:
	hechos[que] = hechos.get(que, 0) + cuantos


func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _pulsar(accion: String) -> void:
	var ev := InputEventAction.new(); ev.action = accion; ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(2)
	var suelta := InputEventAction.new(); suelta.action = accion; suelta.pressed = false
	Input.parse_input_event(suelta)
	await _esperar(1)


func _pararse(pies: Vector2i, mirando: Vector2) -> void:
	j.global_position = Vector2(pies.x * 16 + 8, pies.y * 16 + 12)
	j.mirando = mirando
	await _esperar(3)


func _con(id: StringName) -> bool:
	var i := Partida.inventario.buscar(id)
	if i < 0:
		return false
	if i >= Inventario.ESPACIOS_BARRA:
		# Lo pasa a la barra (al último espacio) para tenerlo en la mano.
		Partida.inventario.mover(i, Inventario.ESPACIOS_BARRA - 1)
		i = Partida.inventario.buscar(id)
	Partida.elegir_ranura(i)
	return Partida.item_en_mano() != null and Partida.item_en_mano().id == id


func _mapa() -> Node:
	var mundo := main.get_node("Mundo")
	for i in range(mundo.get_child_count() - 1, -1, -1):
		var hijo := mundo.get_child(i)
		if not hijo.is_queued_for_deletion():
			return hijo
	return null


func _ir_a(ruta: String, llegada: String) -> void:
	EventBus.cambio_de_mapa_pedido.emit(ruta, llegada)
	await _esperar(4)


func _en_la_finca() -> bool:
	var mapa := _mapa()
	return mapa != null and mapa.scene_file_path == Partida.MAPA_FINCA


## --- Lo que nunca puede pasar ---

func _revisar(momento: String) -> void:
	var p := "[%s] " % momento
	_ok(Partida.dinero >= 0, p + "dinero negativo: %d" % Partida.dinero)
	_ok(Partida.energia.actual >= 0 and Partida.energia.actual <= Partida.energia.maximo, p + "energía fuera de rango: %d" % Partida.energia.actual)
	_ok(Partida.vida.actual >= 0 and Partida.vida.actual <= Partida.vida.maximo, p + "corazones fuera de rango: %d" % Partida.vida.actual)
	for id in [&"regadera", &"regadera_zinc"]:
		var r := Partida.item(id)
		var cargas := Partida.regaderas.cargas(r)
		_ok(cargas >= 0 and cargas <= r.capacidad_agua, p + "%s con %d cargas" % [id, cargas])
		var guardadas: Dictionary = Partida.regaderas.guardar()
		if guardadas.has(String(id)):
			_ok(int(guardadas[String(id)]) >= 0, p + "%s guarda cargas negativas" % id)
	for celda: Vector2i in Partida.cultivos.celdas():
		var f := Partida.cultivos.fertilidad(celda)
		_ok(f >= 0 and f <= 100, p + "fertilidad %d en %s" % [f, celda])
		var parcela := Partida.cultivos.parcela(celda)
		_ok(parcela.dias >= 0, p + "días negativos en %s" % celda)
	for i in Inventario.ESPACIOS:
		var n := Partida.inventario.cantidad_en(i)
		_ok(n >= 0 and n <= Inventario.PILA_MAXIMA, p + "espacio %d con %d" % [i, n])
		_ok((n == 0) == Partida.inventario.esta_vacio(i), p + "espacio %d mal vaciado" % i)
		var id := Partida.inventario.id_en(i)
		_ok(id == &"" or Partida.item(id) != null, p + "objeto que no existe en la mochila: %s" % id)
	for id: StringName in Partida.cajon.contenido():
		_ok(Partida.cajon.cantidad(id) > 0 and Partida.se_vende(id), p + "cajón con %s x%d" % [id, Partida.cajon.cantidad(id)])
	for lugar: InstalacionSim in [Partida.animales.gallinero, Partida.animales.corral]:
		_ok(lugar.alimento >= 0.0 and lugar.alimento <= lugar.capacidad_comedero() + 0.001, p + "comedero con %.2f" % lugar.alimento)
		_ok(lugar.agua >= 0.0 and lugar.agua <= lugar.instalacion.capacidad_bebedero + 0.001, p + "bebedero con %.2f" % lugar.agua)
		for a in lugar.animales:
			for valor in [a.salud, a.bienestar, a.nutricion]:
				_ok(valor >= 0.0 and valor <= 1.0, p + "%s con un valor fuera de 0-1: %s" % [a.nombre, valor])
			_ok(a.edad_dias >= 0 and a.dias_prenez >= -1, p + "%s con edad %d o preñez %d" % [a.nombre, a.edad_dias, a.dias_prenez])
			_ok(a.registro.size() <= AnimalSim.NOCHES_REGISTRO, p + "%s con %d noches de registro" % [a.nombre, a.registro.size()])
	var corral := Partida.animales.corral
	_ok(corral.leche >= 0 and corral.bonigas >= 0 and corral.bonigas <= corral.instalacion.max_bonigas, p + "corral: leche %d, boñigas %d" % [corral.leche, corral.bonigas])
	_ok(Partida.animales.gallinero.huevos >= 0, p + "huevos negativos")
	for celda: Vector2i in Partida.composteras.celdas():
		var c := Partida.composteras.en(celda)
		_ok(c.cargas >= 0 and c.cargas <= c.datos.capacidad and c.puntos >= 0 and c.puntos <= c.datos.puntos_para_madurar, p + "compostera con %d cargas y %d puntos" % [c.cargas, c.puntos])
	for nombre in Gente.relaciones.ids():
		var r := Gente.relaciones.relacion(nombre)
		_ok(r.carino >= RelacionesSim.CARINO_MIN and r.carino <= RelacionesSim.CARINO_MAX, p + "cariño de %s: %d" % [nombre, r.carino])


## --- Guardar, revolver y cargar: tiene que volver igual ---

func _json(d: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(d))


func _diferencias(a: Variant, b: Variant, ruta: String, salida: Array) -> void:
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				salida.append("%s/%s se perdió" % [ruta, k])
			else:
				_diferencias(a[k], b[k], "%s/%s" % [ruta, k], salida)
		for k in b:
			if not a.has(k):
				salida.append("%s/%s apareció" % [ruta, k])
	elif a is Array and b is Array:
		if a.size() != b.size():
			salida.append("%s: %d -> %d elementos" % [ruta, a.size(), b.size()])
		for i in mini(a.size(), b.size()):
			_diferencias(a[i], b[i], "%s[%d]" % [ruta, i], salida)
	elif typeof(a) == TYPE_FLOAT or typeof(b) == TYPE_FLOAT:
		if absf(float(a) - float(b)) > 0.0001:
			salida.append("%s: %s -> %s" % [ruta, a, b])
	elif a != b:
		salida.append("%s: %s -> %s" % [ruta, str(a).left(60), str(b).left(60)])


func _guardar_revolver_y_cargar() -> void:
	_ok(FileAccess.file_exists(RUTA), "se guardó en la mañana")
	var guardado: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	guardado.erase("guardado_el")
	var antes: Variant = _json(SaveManager.datos())
	antes.erase("guardado_el")
	var salida := []
	_diferencias(guardado, antes, "archivo", salida)
	for s in salida:
		_ok(false, "lo guardado en la mañana no es lo que hay: " + s)
	# Se revuelve todo, como si se abriera el juego de nuevo
	Partida.cargar({})
	Partida.inventario.vaciar()
	Gente.cargar({})
	Clima.poner(ClimaSim.LLUVIA, ClimaSim.SOL)
	TimeManager.cargar({"fecha": {"dia": 3, "temporada": 1, "año": 2}, "minuto": 800})
	Recolectable.registro.cargar({})
	_ok(SaveManager.cargar(), "carga sin errores")
	await _ir_a(Partida.MAPA_FINCA, "Inicio")
	var despues: Variant = _json(SaveManager.datos())
	despues.erase("guardado_el")
	salida.clear()
	_diferencias(guardado, despues, "cargado", salida)
	for s in salida:
		_ok(false, "no volvió igual: " + s)
	_contar("cargas de la partida")


## --- Un día de trabajo ---

func _celda(i: int) -> Vector2i:
	return Vector2i(PRIMERA + i, FILA)


func _arar() -> void:
	if not _con(&"azadon"):
		return
	for i in CASILLAS:
		if not Partida.cultivos.esta_arada(_celda(i)):
			await _pararse(_celda(i) + Vector2i.UP, Vector2.DOWN)
			await _pulsar("usar_herramienta")
			if Partida.cultivos.esta_arada(_celda(i)):
				_contar("casillas aradas")


func _cosechar() -> void:
	for i in CASILLAS:
		if Partida.cultivos.esta_lista(_celda(i)):
			await _pararse(_celda(i) + Vector2i.UP, Vector2.DOWN)
			await _pulsar("interactuar")
			_ok(not Partida.cultivos.esta_lista(_celda(i)) or not Partida.inventario.cabe(Partida.cultivos.parcela(_celda(i)).cultivo.producto), "cosecha la casilla %d" % i)
			_contar("cosechas")


func _sembrar(dia: int) -> void:
	for i in CASILLAS:
		var parcela := Partida.cultivos.parcela(_celda(i))
		if parcela == null or parcela.cultivo != null:
			continue
		# Va rotando: así la tierra se cansa y descansa
		var semilla := SEMILLAS[(i + dia) % SEMILLAS.size()]
		if Partida.inventario.cantidad(semilla) == 0:
			Partida.comprar(semilla, 5, Partida.item(semilla).precio_compra)
		if not _con(semilla):
			continue
		await _pararse(_celda(i) + Vector2i.UP, Vector2.DOWN)
		await _pulsar("usar_herramienta")
		if Partida.cultivos.parcela(_celda(i)).cultivo != null:
			_contar("siembras")


func _llenar_en_la_pila() -> void:
	await _pararse(FRENTE_PILA, Vector2.UP)
	await _pulsar("usar_herramienta")
	var r := Partida.item_en_mano()
	_ok(Partida.regaderas.esta_llena(r), "la pila llena la regadera (%d)" % Partida.regaderas.cargas(r))
	_contar("regaderas llenadas")


func _regar() -> void:
	var regadera := &"regadera_zinc" if Partida.inventario.cantidad(&"regadera_zinc") > 0 else &"regadera"
	if not _con(regadera):
		return
	var ficha := Partida.item(regadera)
	for i in CASILLAS:
		var parcela := Partida.cultivos.parcela(_celda(i))
		if parcela == null or parcela.mojada:
			continue
		if Partida.regaderas.esta_vacia(ficha):
			# Intenta regar vacía: no moja ni cobra
			var energia := Partida.energia.actual
			await _pararse(_celda(i) + Vector2i.UP, Vector2.DOWN)
			await _pulsar("usar_herramienta")
			_ok(not Partida.cultivos.parcela(_celda(i)).mojada and Partida.energia.actual == energia, "vacía no riega ni cobra")
			_contar("regaderas vaciadas")
			await _llenar_en_la_pila()
		var cargas := Partida.regaderas.cargas(ficha)
		await _pararse(_celda(i) + Vector2i.UP, Vector2.DOWN)
		await _pulsar("usar_herramienta")
		if Partida.cultivos.parcela(_celda(i)).mojada:
			_ok(Partida.regaderas.cargas(ficha) == cargas - 1, "regar gasta 1 carga")
			_contar("riegos")


func _animales(dia: int) -> void:
	var finca := _mapa()
	var g := Partida.animales.gallinero
	var c := Partida.animales.corral
	# Comida: maíz desgranado propio o concentrado comprado
	var receta: RecetaData = Partida.recetas.filter(func(r: RecetaData) -> bool: return r.resultado == &"maiz_desgranado")[0]
	while Partida.inventario.cantidad(&"maiz") > 0 and Partida.inventario.cantidad(&"maiz_desgranado") < 30 and Partida.fabricar(receta):
		_contar("maíz desgranado")
	if Partida.inventario.cantidad(&"maiz_desgranado") + Partida.inventario.cantidad(&"concentrado") < 5:
		Partida.comprar(&"concentrado", 5, Partida.item(&"concentrado").precio_compra)
	var comedero: Comedero = finca.get_node("Granja/Comedero")
	for k in 25:
		var grano := &"maiz_desgranado" if Partida.inventario.cantidad(&"maiz_desgranado") > 0 else &"concentrado"
		if Partida.inventario.cantidad(grano) == 0 or g.espacio_comedero() < 1.0 or not comedero.echar(Partida.item(grano)):
			break
		_contar("alimento al gallinero")
	# Pasto para Lucero
	if Partida.inventario.cantidad(&"pasto_corte") < 4:
		Partida.dar(&"pasto_corte", 6)
	for k in 6:
		if c.espacio_comedero() < 1.0:
			break
		if Partida.inventario.quitar(&"pasto_corte"):
			c.echar_alimento(Partida.item(&"pasto_corte"))
	# Agua: el bebedero del gallinero con la regadera, de frente
	if not g.bebedero_lleno() and _con(&"regadera"):
		if Partida.regaderas.esta_vacia(Partida.item(&"regadera")):
			await _llenar_en_la_pila()
		await _pararse(Vector2i(34, 11), Vector2.LEFT)
		await _pulsar("usar_herramienta")
		_contar("bebederos llenados")
	if not c.bebedero_automatico():
		c.llenar_bebedero()
	# Huevos, boñigas y leche, con lo que hace cada escena
	var gallinas: Node = finca.get_node("Granja/Gallinas")
	for k in 4:
		var puestos: Array = gallinas.huevos()
		if puestos.is_empty() or not puestos[0].recoger():
			break
		await _esperar(1)
		_contar("huevos recogidos")
	var bonigas: Node = finca.get_node("Granja/CorralAnimales/Bonigas")
	for k in 3:
		var puestas: Array = bonigas.bonigas()
		if puestas.is_empty() or not puestas[0].recoger():
			break
		await _esperar(1)
		_contar("boñigas recogidas")
	var dibujo: Node = finca.get_node("Granja/CorralAnimales")
	var vaca: Node = dibujo.vaca() if dibujo.has_method("vaca") else null
	if vaca and c.hay_leche():
		var habia_calostro := c.hay_calostro()
		# Un día de calostro se olvida a propósito (dia impar) para ver a Aurora débil
		if not (habia_calostro and dia % 2 == 1):
			_ok(vaca.ordenar(), "ordeña a Lucero")
			_contar("calostros" if habia_calostro else "ordeños")
	# Mejoras cuando se pueda
	if dia == 6:
		_comprar_mejora(&"comedero_tolva", g)
		_comprar_mejora(&"kit_flotador", c)
		Partida.dar(&"lena", 3); Partida.dar(&"fibra", 4)
		var nidal: Array = Partida.recetas.filter(func(r: RecetaData) -> bool: return r.resultado == &"nidal")
		if not nidal.is_empty() and nidal[0].disponible(Gente.relaciones.banderas) and Partida.fabricar(nidal[0]):
			g.poner_mejora(MejoraData.por_id(&"nidal"))
			Partida.inventario.quitar(&"nidal")
			_contar("mejoras")


func _comprar_mejora(id: StringName, lugar: InstalacionSim) -> void:
	var ficha := Partida.item(id)
	if not ficha.disponible(Gente.relaciones.banderas):
		return
	Partida.ganar_dinero(ficha.precio_compra)
	if Partida.comprar(id, 1, ficha.precio_compra) and lugar.poner_mejora(ficha.mejora):
		Partida.inventario.quitar(id)
		_contar("mejoras")


func _compost(dia: int) -> void:
	var finca: MapaFinca = _mapa()
	if not Gente.relaciones.banderas.has(ComposterasSim.BANDERA_RECETA):
		return
	if Partida.composteras.celdas().is_empty():
		Partida.dar(&"lena", 8); Partida.dar(&"piedra", 2)
		var receta: RecetaData = Partida.recetas.filter(func(r: RecetaData) -> bool: return r.resultado == &"compostera")[0]
		_ok(receta.disponible(Gente.relaciones.banderas) and Partida.fabricar(receta), "fabrica la compostera")
		_con(&"compostera")
		await _pararse(Vector2i(24, 24), Vector2.UP)
		await _pulsar("usar_herramienta")
		await _esperar(2)
		_ok(Partida.composteras.celdas().size() == 1, "pone la compostera")
		_contar("composteras")
		return
	var celda: Vector2i = Partida.composteras.celdas()[0]
	var lote := Partida.composteras.en(celda)
	await _pararse(celda + Vector2i.DOWN, Vector2.UP)
	if lote.esta_lista():
		await _pulsar("interactuar")
		_ok(lote.cargas == 0, "saca el compost: " + hud.ultimo_mensaje())
		_contar("compost sacado")
	elif not lote.tapada:
		for id in [&"boniga", &"fibra", &"pasto_corte"]:
			while Partida.inventario.cantidad(id) > 0 and lote.acepta(Partida.item(id)):
				_con(id)
				var antes := lote.cargas
				await _pulsar("interactuar")
				_ok(lote.cargas > antes, "echa %s a la compostera" % id)
				if lote.cargas == antes:
					break
	elif dia % 3 == 0:
		_con(&"azadon")
		await _pulsar("usar_herramienta")
		_contar("volteos")
	# Abona con lo que haya
	if Partida.inventario.cantidad(&"compost") > 0 and _con(&"compost"):
		for i in CASILLAS:
			if Partida.inventario.cantidad(&"compost") == 0:
				break
			if Partida.cultivos.fertilidad(_celda(i)) < 70:
				await _pararse(_celda(i) + Vector2i.UP, Vector2.DOWN)
				await _pulsar("usar_herramienta")
				_contar("abonos")


func _vender(dia: int) -> void:
	# Lo que sobra al cajón; las cosas nuevas también (miel, cuajada, desgranado)
	for id in [&"frijol", &"papa", &"huevo", &"leche_corriente", &"leche_buena", &"leche_excelente", &"miel", &"cuajada"]:
		var i := Partida.inventario.buscar(id)
		if i >= 0 and (dia % 2 == 0 or id != &"huevo"):
			_ok(Partida.enviar_espacio(i), "manda %s al cajón" % id)
			_contar("envíos")
	_ok(not Partida.enviar_espacio(Partida.inventario.buscar(&"azadon")), "el azadón no se manda")
	if Partida.inventario.cantidad(&"boniga") > 0:
		_ok(not Partida.enviar_espacio(Partida.inventario.buscar(&"boniga")), "la boñiga no se vende")
	# En la tienda de Aurelio, lo que él compra
	var f := Gente.factor_tienda(&"aurelio")
	for id in [&"maiz_desgranado", &"platano", &"pasto_corte"]:
		var ficha := Partida.item(id)
		var n := Partida.inventario.cantidad(id)
		if n > 10 and Gente.le_compra(&"aurelio", ficha):
			var precio := TiendaSim.precio_venta(ficha.precio_venta, f)
			_ok(precio >= Partida.precio_cajon(id), "Aurelio paga más que el cajón por %s" % id)
			_ok(Partida.vender(id, n - 10, precio), "le vende %s a Aurelio" % id)
			_contar("ventas en la tienda")


## El día 4 se llena la mochila y una cosecha de miel cae al suelo; se queda ahí
## (pasa por dormir y por guardar y cargar el día 5) y el día 6 la recoge al pasar.
func _mochila_llena(dia: int) -> void:
	if dia == 4:
		var libres := 0
		for i in Inventario.ESPACIOS:
			if Partida.inventario.esta_vacio(i):
				libres += 1
		Partida.inventario.agregar(&"piedra", libres * Inventario.PILA_MAXIMA)
		await _pararse(Vector2i(24, 16), Vector2.DOWN)
		Partida.dar(&"miel", 3)
		Partida.inventario.quitar(&"piedra", libres * Inventario.PILA_MAXIMA)
		_ok(Partida.caidos.cantidad(&"miel") == 3, "con la mochila llena la miel cae al suelo")
		var caidos: CaidosEnMapa = _mapa().get_node("Caidos")
		_ok(caidos.objetos().size() == 1, "y se ve en el mapa")
		_contar("cosas caídas al suelo")
	elif dia == 5:
		_ok(Partida.caidos.cantidad(&"miel") == 3, "la miel sigue en el suelo al otro día")
	elif dia == 6:
		var caidos: CaidosEnMapa = _mapa().get_node("Caidos")
		_ok(caidos.objetos().size() == 1, "después de guardar y cargar se sigue viendo")
		if caidos.objetos().size() == 1:
			var antes := Partida.inventario.cantidad(&"miel")
			await _pararse(Vector2i(24, 12), Vector2.DOWN)
			j.global_position = caidos.objetos()[0].global_position
			await _esperar(4)
			_ok(Partida.inventario.cantidad(&"miel") == antes + 3, "al pasar encima la recoge")
			_ok(Partida.caidos.cantidad(&"miel") == 0, "y el suelo queda limpio")
			_contar("cosas recogidas del suelo")


func _libreta_y_radio() -> void:
	var libreta: Node = hud.get_node("Libreta")
	await _pulsar("libreta")
	_ok(libreta.visible and get_tree().paused, "la libreta abre y pausa")
	for k in 4:
		await _pulsar("mover_derecha")
		await _pulsar("mover_abajo")
	await _pulsar("libreta")
	await _esperar(12)
	_ok(not libreta.visible and not get_tree().paused, "la libreta cierra")
	_contar("libretas")
	var radio: Node = hud.get_node("Radio")
	EventBus.radio_pedida.emit()
	await _esperar(2)
	_ok(radio.visible and get_tree().paused, "la radio suena y pausa")
	# Solo anuncia precios de lo que Diana conoce y que vale al menos el mínimo.
	var anunciables := []
	for ficha: ItemData in Partida.items():
		if ficha.tipo == ItemData.Tipo.PRODUCTO and ficha.precio_venta > 0:
			var vale := ficha.precio_venta >= Partida.economia.precio_minimo_radio
			if not (Partida.conocidos.has(String(ficha.id)) and vale):
				for linea: String in radio.lineas:
					_ok(not linea.contains(ficha.nombre + ", a ") and not linea.contains(ficha.nombre + ": "), "la radio no anuncia %s: %s" % [ficha.id, linea])
			else:
				anunciables.append(ficha.id)
	if not anunciables.is_empty():
		_contar("radios con precios")
	for k in 40:
		if not radio.visible:
			break
		await _pulsar("interactuar")
	_ok(not radio.visible and not get_tree().paused, "la radio se apaga")
	_contar("radios")


## Las ratas y el zorro de la noche: unas noches se espantan, otras no.
func _noche(dia: int) -> void:
	TimeManager.avanzar_minutos(Partida.datos_enemigos.minuto_noche + 30 - TimeManager.minuto_del_dia)
	await _esperar(4)
	if not _en_la_finca():
		return
	var enemigos: EnemigosEnMapa = _mapa().get_node("Enemigos")
	var bichos := enemigos.enemigos().filter(func(b: Enemigo) -> bool: return b.datos == Partida.datos_enemigos.rata or b.datos == Partida.datos_enemigos.zorro)
	if not bichos.is_empty():
		_contar("noches con ratas o zorro")
	if dia % 2 == 0:
		var azadon := Partida.item(&"azadon")
		for bicho: Enemigo in bichos:
			for k in 6:
				if not is_instance_valid(bicho) or bicho.ahuyentado:
					break
				bicho.golpear(azadon)
		await _esperar(3)


func _dormir() -> void:
	# A veces en la cama a buena hora, a veces se trasnocha hasta las 2 a. m.
	TimeManager.dormir()
	await _esperar(3)


func _contar_nodos(dia: int) -> void:
	var nodos := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var huerfanos := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	# Desde el día 10 ya está todo (Aurora, la compostera, las mejoras): de ahí en
	# adelante los nodos tienen que quedarse parejos.
	if dia == 10:
		nodos_base = nodos
		huerfanos_base = huerfanos
	elif dia == DIAS:
		print("  nodos: día 10 = %d, día %d = %d; huérfanos %d -> %d" % [nodos_base, dia, nodos, huerfanos_base, huerfanos])
		_ok(nodos - nodos_base < 60, "no se acumulan nodos de un día a otro (%d -> %d)" % [nodos_base, nodos])
		_ok(huerfanos - huerfanos_base < 20, "no quedan nodos huérfanos (%d -> %d)" % [huerfanos_base, huerfanos])


func _ready() -> void:
	TimeManager.corriendo = false
	Partida.activar_enemigos()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _esperar(3)
	j = main.get_node("Jugador")
	hud = main.get_node("HUD")
	SaveManager.ruta = RUTA
	SaveManager.borrar()
	SaveManager.activo = true

	# La libreta y la radio sin animales todavía
	await _libreta_y_radio()
	# Llegan las gallinas y Lucero, preñada: pare a mitad del mes
	Partida.ganar_dinero(360)
	_ok(Partida.comprar(&"gallina", 2, 180), "compra 2 gallinas")
	EventBus.animal_llega.emit(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 18})
	Gente.relaciones.banderas[CercaCorral.BANDERA_LUCERO] = true
	Partida.dar(&"regadera_zinc")
	Partida.dar(&"miel", 2)
	Partida.dar(&"cuajada", 1)
	await _esperar(2)

	for dia in range(1, DIAS + 1):
		if not _en_la_finca():
			await _ir_a(Partida.MAPA_FINCA, "Inicio")
		_revisar("día %d, mañana" % dia)
		await _cosechar()
		await _arar()
		await _sembrar(dia)
		await _regar()
		await _animales(dia)
		await _compost(dia)
		await _mochila_llena(dia)
		_vender(dia)
		_revisar("día %d, tarde" % dia)
		if dia % 7 == 0:
			await _libreta_y_radio()
		# Ida y vuelta a la casa: el mapa se arma otra vez
		await _ir_a(Partida.MAPA_DESMAYO, "Cama")
		await _ir_a(Partida.MAPA_FINCA, "Inicio")
		await _noche(dia)
		_revisar("día %d, noche" % dia)
		await _dormir()
		_contar_nodos(dia)
		if dia % 5 == 0:
			await _guardar_revolver_y_cargar()

	_revisar("fin")
	var c := Partida.animales.corral
	_ok(c.crias().size() == 1, "nació Aurora")
	_ok(Gente.relaciones.banderas.has("primer_parto"), "quedó la bandera primer_parto")
	for que in hechos:
		print("  %s: %d" % [que, hechos[que]])
	SaveManager.borrar()
	SaveManager.activo = false
	print("RESULTADO: %s" % ("TODO BIEN" if fallos == 0 else "%d fallos" % fallos))
	get_tree().quit(fallos)
