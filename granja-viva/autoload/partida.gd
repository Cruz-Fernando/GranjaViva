extends Node
## Estado de la partida que no pertenece a ningún mapa: la energía de Diana,
## su dinero, su mochila (con la barra de abajo), la tierra, los cambios de la finca,
## el cajón de envío y los animales.
## Sobrevive a los cambios de mapa; el SaveManager la guarda cada mañana.

signal ranura_cambiada(indice: int)
signal dinero_cambiado(dinero: int)
## En la noche se vendió lo del cajón de envío. [param vendido] es id -> cantidad.
signal envio_vendido(total: int, vendido: Dictionary)

## Cada .tres de estas carpetas se carga solo: para agregar un objeto o una receta
## basta con crear el archivo, sin tocar este script.
const CARPETA_ITEMS := "res://data/items/"
const CARPETA_RECETAS := "res://data/recetas/"
const CARPETA_CULTIVOS := "res://data/crops/"
const SUELO := "res://data/suelo/suelo.tres"
const COMPOSTERA := "res://data/compost/compostera.tres"
## Bandera que se pone al construir la primera compostera (la leen los diálogos).
const BANDERA_COMPOSTERA_HECHA := "compostera_hecha"
## Bandera (en Gente.relaciones.banderas) que se pone la primera vez que una casilla
## queda cansada: la leen los diálogos de la abuela para enseñar la rotación.
const BANDERA_TIERRA_CANSADA := "tierra_cansada"
## Lo que paga el cajón y los límites de la pesca (ver EconomiaData).
const ECONOMIA := "res://data/economia/economia.tres"
## Los corazones de Diana y el desmayo (ver VidaData).
const VIDA := "res://data/vida/vida.tres"
## Dónde y cuándo aparecen los bichos (panales, culebras, ratas, zorro).
const ENEMIGOS := "res://data/enemigos/enemigos.tres"
## La finca: el único mapa que recuerda lo talado (Partida.finca).
const MAPA_FINCA := "res://scenes/world/finca.tscn"
## Al desmayarse, Diana despierta aquí, junto a la cama (Llegadas/Cama).
const MAPA_DESMAYO := "res://scenes/world/casa_abuela.tscn"
const LLEGADA_DESMAYO := "Cama"
## Bandera (en Gente.relaciones.banderas) que queda después del primer desmayo; la
## leen los diálogos. Ese día la abuela amanece con el ánimo "preocupada".
const BANDERA_DESMAYO := "diana_se_desmayo"
const ANIMO_DESMAYO := "preocupada"

## Con lo que empieza Diana: las herramientas de la abuela en la barra...
const HERRAMIENTAS_INICIALES: Array[StringName] = [&"azadon", &"regadera", &"hacha", &"pico"]
## ...y lo que la abuela Inés le deja para sembrar.
const REGALO_DE_LA_ABUELA := {
	&"semilla_frijol": 15, &"semilla_maiz": 10, &"semilla_pasto": 10, &"semilla_papa": 5, &"semilla_fresa": 5,
}
const DINERO_INICIAL := 500
## Lo que dice el juego al querer regar o llenar un bebedero sin agua.
const MENSAJE_SIN_AGUA := "La regadera está vacía. Hay agua en la quebrada o en la pila."
## Lo que dice el juego cuando algo no cupo en la mochila y quedó en el suelo.
const MENSAJE_AL_SUELO := "La mochila está llena: lo dejé en el suelo."
## El aviso del amanecer después de un día entero con la puerta del gallinero cerrada.
const MENSAJE_ENCERRADAS := "Las gallinas pasaron todo el día encerradas: amanecieron aburridas."

var energia := Energia.new()
var inventario := Inventario.new()
var cultivos := CultivosSim.new()
var finca := FincaSim.new()
var cajon := CajonEnvio.new()
var animales := AnimalesSim.new()
## El agua de cada regadera, en cargas (ver docs/diseno/objetos/regadera.md).
var regaderas := RegaderasSim.new()
## Las composteras que construyó Diana, por casilla (ver docs/diseno/instalaciones/compostera.md).
var composteras := ComposterasSim.new()
## Peces sacados hoy de cada pozo del río (el límite por pozo).
var pozos := PozosSim.new()
## Lo que no cupo en la mochila y quedó en el suelo de algún mapa (CaidosEnMapa lo dibuja).
var caidos := CaidosSim.new()
## Lo que Diana ya cosechó, produjo, recibió o vendió alguna vez (id en texto -> true).
## La radio solo anuncia precios de esto (ver conocer()).
var conocidos := {}
## La escena del mapa donde está Diana (la avisa main con EventBus.mapa_cargado).
## Vacía fuera del juego (en las pruebas de lógica): ahí lo que no cabe se pierde.
var mapa_actual := ""
var economia: EconomiaData = load(ECONOMIA)
## Los corazones de Diana: los golpes de los enemigos los bajan y se curan solos.
var vida := VidaSim.new(load(VIDA))
## Si es false no aparecen enemigos ni pasan sus eventos (enjambres, ratas, zorro).
## main.gd lo prende solo en la partida de verdad: las pruebas que juegan solas
## instancian main dentro de otra escena y no se topan con nada.
var enemigos_activos := false
## Panales y avisperos de los árboles y los eventos de la noche en el gallinero.
var enemigos := EnemigosSim.new()
var datos_enemigos: EnemigosData = load(ENEMIGOS)
## Duraznos (Dz), la moneda de Pueblo Chitaga.
var dinero := DINERO_INICIAL
## Espacio elegido de la barra: los primeros 5 de la mochila (teclas 1 a 5, rueda o clic).
var ranura := 0
var recetas: Array[RecetaData] = []
## Objeto que Diana sacó de la mochila para llevar en la mano (para regalarlo).
## Mientras tenga uno, la barra no tiene ranura elegida.
var sostenido: StringName = &""

var _items := {}
var _cultivos := {}
var _venta_de_anoche := 0
## Partos de anoche para avisar al amanecer: [cria, madre] (AnimalSim).
var _partos_de_anoche: Array = []
## Animales que enfermaron anoche (AnimalSim), para el aviso importante del amanecer.
var _enfermos_de_anoche: Array[AnimalSim] = []
## Diana se desmayó: al amanecer despierta con media energía y paga a la Dra. Camila.
var _desmayo_pendiente := false
## Lo que pasó anoche con los bichos (ratas, zorro), para avisar al amanecer.
var _avisos_enemigos: Array[String] = []
var _azar_enemigos := RandomNumberGenerator.new()


func _ready() -> void:
	for archivo in _archivos_tres(CARPETA_ITEMS):
		var item: ItemData = load(CARPETA_ITEMS + archivo)
		_items[item.id] = item
	for archivo in _archivos_tres(CARPETA_RECETAS):
		recetas.append(load(CARPETA_RECETAS + archivo))
	for archivo in _archivos_tres(CARPETA_CULTIVOS):
		var ficha: CultivoData = load(CARPETA_CULTIVOS + archivo)
		_cultivos[ficha.id] = ficha
	inventario.pila_de = _pila_de
	cultivos.suelo = load(SUELO)
	cultivos.tierra_cansada.connect(_al_cansarse_la_tierra)
	composteras.datos = load(COMPOSTERA)
	composteras.construida.connect(_al_construir_compostera)
	llenar_mochila_inicial()
	TimeManager.dia_terminado.connect(_al_terminar_dia)
	TimeManager.dia_empezado.connect(_al_empezar_dia)
	EventBus.animal_llega.connect(_al_llegar_animal)
	EventBus.mapa_cargado.connect(func(ruta: String) -> void: mapa_actual = ruta)
	animales.nacio.connect(func(cria: AnimalSim, madre: AnimalSim) -> void: _partos_de_anoche.append([cria, madre]))
	vida.cambio.connect(func(actual: int, maximo: int) -> void: EventBus.vida_cambio.emit(actual, maximo))
	vida.desmayada.connect(_al_desmayarse)
	_azar_enemigos.randomize()
	TimeManager.hora_cambiada.connect(_al_cambiar_hora)


## Los corazones se curan con el tiempo (no corre con el juego en pausa).
func _process(delta: float) -> void:
	vida.avanzar(delta)


## Un enemigo golpea a Diana desde [param origen]: le quita [param danio] corazones.
## Devuelve false si no le hizo nada (acaba de recibir otro golpe o está desmayada).
## [param fuente] es quién fue (&"abeja", &"rata"...), para los sonidos y avisos.
func golpear_a_diana(origen: Vector2, danio := 1, fuente: StringName = &"") -> bool:
	if not vida.recibir_golpe(danio):
		return false
	if not vida.desmayo:
		EventBus.diana_golpeada.emit(origen, fuente)
	return true


## Prende los bichos y sus eventos (lo llama main en la partida de verdad, después
## de cargar el guardado).
func activar_enemigos() -> void:
	enemigos_activos = true
	enemigos.iniciar(datos_enemigos, arbol_talado)


## Si el árbol de un panal ya no está ("ruta del mapa|Arboles/Nombre"). Solo la
## finca recuerda lo talado (Partida.finca).
func arbol_talado(clave_panal: String) -> bool:
	var partes := clave_panal.split("|", true, 1)
	if partes.size() < 2 or partes[0] != MAPA_FINCA or not partes[1].begins_with("Arboles/"):
		return false
	return finca.esta_quitado("arbol:" + partes[1].trim_prefix("Arboles/"))


## A la hora de la noche se sortea si llegan ratas o el zorro al gallinero.
func _al_cambiar_hora(minuto: int) -> void:
	if not enemigos_activos or minuto < datos_enemigos.minuto_noche:
		return
	var cerrado := bool(Gente.relaciones.banderas.get(datos_enemigos.bandera_gallinero_cerrado, false))
	enemigos.sortear_noche(datos_enemigos, _azar_enemigos, animales.gallinero.alimento > 0.0, cerrado)


## Abre o cierra la puerta del gallinero (E en la puerta) y deja la bandera
## gallinero_cerrado (EnemigosData.bandera_gallinero_cerrado) como está la puerta:
## la mira el sorteo del zorro. Abrirla antes de la noche cuenta como que las
## gallinas salieron hoy. Devuelve si quedó cerrada.
func cambiar_puerta_gallinero() -> bool:
	var de_dia := TimeManager.minuto_del_dia < datos_enemigos.minuto_noche
	animales.gallinero.cambiar_puerta(de_dia)
	anotar_puerta_gallinero()
	return animales.gallinero.puerta_cerrada


## Pone o quita la bandera gallinero_cerrado según la puerta. La llama también el
## SaveManager al cargar, después de los vecinos (que traen las banderas).
func anotar_puerta_gallinero() -> void:
	var bandera := datos_enemigos.bandera_gallinero_cerrado
	if animales.gallinero.puerta_cerrada:
		Gente.relaciones.banderas[bandera] = true
	else:
		Gente.relaciones.banderas.erase(bandera)


## Lo que cobra la Dra. Camila por atender un desmayo: lo de VidaData o lo que
## Diana tenga, sin quedar debiendo.
func cobro_por_desmayo() -> int:
	return clampi(vida.datos.cobro_desmayo, 0, maxi(dinero, 0))


func item(id: StringName) -> ItemData:
	return _items.get(id)


func cultivo(id: StringName) -> CultivoData:
	return _cultivos.get(id)


func items() -> Array:
	return _items.values()



## Lo que Diana trae al empezar: las herramientas en la barra (1 a 4) y el regalo
## de la abuela en la mochila, para que la ranura 5 quede libre para lo que recoja
## o saque de la mochila.
func llenar_mochila_inicial() -> void:
	for id in HERRAMIENTAS_INICIALES:
		inventario.agregar(id)
	for id in REGALO_DE_LA_ABUELA:
		inventario.agregar(id, REGALO_DE_LA_ABUELA[id], Inventario.ESPACIOS_BARRA)

## Lo que Diana tiene en la mano: lo sacado de la mochila o la ranura elegida.
func item_en_mano() -> ItemData:
	if sostenido != &"":
		if inventario.cantidad(sostenido) > 0:
			return item(sostenido)
		sostenido = &""
	return item(inventario.id_en(ranura))


func elegir_ranura(indice: int) -> void:
	sostenido = &""
	ranura = clampi(indice, 0, Inventario.ESPACIOS_BARRA - 1)
	ranura_cambiada.emit(ranura)


## Saca un objeto de la mochila y lo lleva en la mano.
func sostener(id: StringName) -> void:
	sostenido = id
	ranura_cambiada.emit(-1)


func mover_ranura(paso: int) -> void:
	elegir_ranura(posmod(ranura + paso, Inventario.ESPACIOS_BARRA))


## Pone [param id] en la mano: si está en la barra elige su ranura; si está en la
## mochila lo pasa a la barra (al primer espacio libre o, si no hay, al último)
## y lo elige. Devuelve false si Diana no lo tiene.
func elegir_objeto(id: StringName) -> bool:
	var i := inventario.buscar(id)
	if i < 0:
		return false
	if i >= Inventario.ESPACIOS_BARRA:
		var hueco := Inventario.ESPACIOS_BARRA - 1
		for j in Inventario.ESPACIOS_BARRA:
			if inventario.esta_vacio(j):
				hueco = j
				break
		inventario.mover(i, hueco)
		i = hueco
	elegir_ranura(i)
	return true


## Le da algo a Diana. Lo que no cabe en la mochila cae al suelo junto a ella
## (caidos) y avisa MENSAJE_AL_SUELO; fuera de un mapa se pierde.
## Devuelve cuántos no cupieron en la mochila. Un animal no entra a la mochila:
## llega a su instalación mientras haya sitio.
func dar(id: StringName, cuantos := 1) -> int:
	if es_animal(id):
		var ficha := item(id)
		var llegan := 0
		while llegan < cuantos and cabe_animal(ficha, llegan + 1):
			llegan += 1
		for i in llegan:
			EventBus.animal_llega.emit(ficha.raza.especie, {"raza": String(ficha.raza.id)})
		return cuantos - llegan
	conocer(id)
	var sobran := inventario.agregar(id, cuantos)
	if sobran > 0:
		soltar_al_suelo(id, sobran)
	return sobran


## Anota que Diana ya conoce este objeto (lo cosechó, lo produjo, se lo dieron o
## lo vendió): desde ahí la radio puede anunciar su precio.
func conocer(id: StringName) -> void:
	if id != &"":
		conocidos[String(id)] = true


## Si se le puede dar esto a Diana sin perder nada: cabe en la mochila o hay
## suelo donde dejarlo (está en un mapa). Para lo que se perdería si no se toma
## ya, como los huevos o la leche: con la mochila llena igual se toma y cae al suelo.
func cabe_o_cae(id: StringName, cuantos := 1) -> bool:
	return inventario.cabe(id, cuantos) or _diana_en_mapa() != null


## Deja [param cuantos] de [param id] en el suelo junto a Diana y avisa.
## Devuelve false si no está en un mapa (fuera del juego): ahí se pierde.
func soltar_al_suelo(id: StringName, cuantos: int) -> bool:
	var diana := _diana_en_mapa()
	if diana == null:
		EventBus.mensaje.emit("La mochila está llena.")
		return false
	caidos.soltar(mapa_actual, diana.global_position, id, cuantos)
	EventBus.mensaje.emit(MENSAJE_AL_SUELO)
	return true


## Diana recoge un montoncito del suelo: lo que quepa va a la mochila y el resto
## se queda. Devuelve cuántos recogió (0 si no cupo nada).
func recoger_del_suelo(uid: int) -> int:
	var monton := caidos.buscar(uid)
	if monton.is_empty():
		return 0
	var id := StringName(monton["item"])
	var cuantos := int(monton["cantidad"])
	var recogidos := cuantos - inventario.agregar(id, cuantos)
	return caidos.recoger(uid, recogidos)


## Diana, si está en un mapa del juego (para soltar cosas junto a ella).
func _diana_en_mapa() -> Node2D:
	if mapa_actual == "" or not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(&"jugador") as Node2D


func ganar_dinero(cantidad: int) -> void:
	dinero += cantidad
	dinero_cambiado.emit(dinero)


## Paga si alcanza. Devuelve false si no alcanza y no cobra nada.
func gastar_dinero(cantidad: int) -> bool:
	if cantidad > dinero:
		return false
	dinero -= cantidad
	dinero_cambiado.emit(dinero)
	return true


## Compra en una tienda: paga y recibe. Devuelve false si no alcanza la plata
## o no cabe ni en la mochila ni en el suelo (cabe_o_cae), y no cambia nada.
## Lo que no cabe en la mochila cae al suelo junto a Diana, como con dar().
## Un animal no va a la mochila: se paga y llega a su instalación por
## EventBus.animal_llega (false si no hay sitio para él).
func comprar(id: StringName, cantidad: int, precio_unidad: int) -> bool:
	if es_animal(id):
		return _comprar_animales(item(id), cantidad, precio_unidad)
	if cantidad <= 0 or not cabe_o_cae(id, cantidad):
		return false
	if not gastar_dinero(cantidad * precio_unidad):
		return false
	# Lo que no cabe en la mochila queda en el suelo junto a Diana (la tienda lo avisa antes).
	var sobran := inventario.agregar(id, cantidad)
	if sobran > 0:
		soltar_al_suelo(id, sobran)
	return true


## Vende en una tienda: entrega y cobra. Devuelve false si no tiene tantos y no cambia nada.
func vender(id: StringName, cantidad: int, precio_unidad: int) -> bool:
	if cantidad <= 0 or not inventario.quitar(id, cantidad):
		return false
	conocer(id)
	ganar_dinero(cantidad * precio_unidad)
	return true


## Lo que se puede vender: lo que tiene precio y no es una herramienta ni un animal.
func se_vende(id: StringName) -> bool:
	var ficha := item(id)
	return ficha != null and ficha.precio_venta > 0 \
		and ficha.tipo != ItemData.Tipo.HERRAMIENTA and ficha.tipo != ItemData.Tipo.ANIMAL


func es_animal(id: StringName) -> bool:
	var ficha := item(id)
	return ficha != null and ficha.tipo == ItemData.Tipo.ANIMAL


## Si hay sitio en su instalación para [param cuantos] animales de esa ficha (tipo ANIMAL).
func cabe_animal(ficha: ItemData, cuantos := 1) -> bool:
	return ficha != null and ficha.raza != null and animales.cabe(ficha.raza.especie, cuantos)


func precio_de(id: StringName) -> int:
	var ficha := item(id)
	return ficha.precio_venta if ficha else 0


## Lo que paga el cajón de envío por una unidad: una parte del precio de venta
## (EconomiaData.pago_cajon, el 80 %, más el bono_cajon de la Junta), porque la
## chiva de Yeison cobra el flete.
func precio_cajon(id: StringName) -> int:
	return roundi(precio_de(id) * parte_cajon())


## La parte del precio que paga el cajón: la de EconomiaData más el bono de los
## proyectos de la Junta terminados (el camino real arreglado: +0,10). No se
## guarda: Metas lo pone al cargar y al terminar un proyecto.
var bono_cajon := 0.0

func parte_cajon() -> float:
	return economia.pago_cajon + bono_cajon


## "La chiva de Yeison paga el 80 %", para la ventana del cajón.
func texto_pago_cajon() -> String:
	return "La chiva de Yeison paga el %d %%" % roundi(parte_cajon() * 100)


## Pasa al cajón de envío todo lo que hay en un espacio de la mochila.
## Devuelve false si está vacío o si eso no se vende.
func enviar_espacio(indice: int) -> bool:
	var id := inventario.id_en(indice)
	if not se_vende(id):
		return false
	var cuantos := inventario.cantidad_en(indice)
	inventario.quitar_de(indice, cuantos)
	cajon.depositar(id, cuantos)
	return true


## Devuelve a la mochila todo lo de un objeto que hay en el cajón, si cabe.
func sacar_del_cajon(id: StringName) -> bool:
	var cuantos := cajon.cantidad(id)
	if cuantos == 0 or not inventario.cabe(id, cuantos):
		return false
	cajon.sacar(id, cuantos)
	inventario.agregar(id, cuantos)
	return true


## Vende lo del cajón a precio_cajon() y suma los Duraznos. La llama el fin del día.
func vender_cajon() -> Dictionary:
	var venta := cajon.vender(precio_cajon)
	for id in venta["vendido"]:
		conocer(StringName(id))
	if venta["total"] > 0:
		ganar_dinero(venta["total"])
		envio_vendido.emit(venta["total"], venta["vendido"])
	return venta


## Llena la regadera en la quebrada o en la pila: 0 de energía, hasta el tope.
## Avisa en el HUD. Devuelve false si no es una regadera o ya estaba llena.
func llenar_regadera(ficha: ItemData) -> bool:
	if ficha == null or ficha.herramienta != ItemData.Herramienta.REGADERA:
		return false
	if regaderas.llenar(ficha) == 0:
		EventBus.mensaje.emit("La regadera ya está llena.")
		return false
	Sonido.tocar(&"llenar_regadera")
	EventBus.mensaje.emit("%s llena: %d cargas de agua." % [ficha.nombre, regaderas.cargas(ficha)])
	return true


## Gasta [param cargas] de agua de la regadera. Si no alcanza avisa que está vacía
## y devuelve false sin gastar nada (así no se cobra la energía).
func gastar_agua(ficha: ItemData, cargas := 1) -> bool:
	if regaderas.gastar(ficha, cargas):
		return true
	Sonido.tocar(&"regadera_vacia")
	EventBus.mensaje.emit(MENSAJE_SIN_AGUA)
	return false


## El ícono que se ve de un objeto: la regadera sin agua muestra el de vacía.
func icono_de(ficha: ItemData) -> Texture2D:
	if ficha == null:
		return null
	if ficha.icono_vacia and RegaderasSim.tiene_capacidad(ficha) and regaderas.esta_vacia(ficha):
		return ficha.icono_vacia
	return ficha.icono


func puede_fabricar(receta: RecetaData) -> bool:
	for id in receta.ingredientes:
		if inventario.cantidad(id) < receta.ingredientes[id]:
			return false
	return true


## Gasta los ingredientes y agrega el resultado. Devuelve false si faltan ingredientes.
func fabricar(receta: RecetaData) -> bool:
	if not puede_fabricar(receta):
		return false
	for id in receta.ingredientes:
		inventario.quitar(id, receta.ingredientes[id])
	inventario.agregar(receta.resultado, receta.cantidad)
	conocer(receta.resultado)
	return true


## Para el guardado: todo lo de Partida como diccionario simple.
func guardar() -> Dictionary:
	return {
		"energia": energia.actual,
		"dinero": dinero,
		"ranura": ranura,
		"inventario": inventario.guardar(),
		"cultivos": cultivos.guardar(),
		"finca": finca.guardar(),
		"cajon": cajon.guardar(),
		"animales": animales.guardar(),
		"regaderas": regaderas.guardar(),
		"composteras": composteras.guardar(),
		"pozos": pozos.guardar(),
		"enemigos": enemigos.guardar(),
		"caidos": caidos.guardar(),
		"conocidos": conocidos.keys(),
	}


func cargar(datos: Dictionary) -> void:
	energia.actual = clampi(int(datos.get("energia", energia.maximo)), 0, energia.maximo)
	energia.cambio.emit(energia.actual, energia.maximo)
	dinero = int(datos.get("dinero", DINERO_INICIAL))
	dinero_cambiado.emit(dinero)
	inventario.cargar(datos.get("inventario", []))
	cultivos.cargar(datos.get("cultivos", []), cultivo)
	finca.cargar(datos.get("finca", {}))
	cajon.cargar(datos.get("cajon", {}))
	animales.cargar(datos.get("animales", {}))
	regaderas.cargar(datos.get("regaderas", {}))
	composteras.cargar(datos.get("composteras", []))
	pozos.cargar(datos.get("pozos", {}))
	enemigos.cargar(datos.get("enemigos", {}))
	caidos.cargar(datos.get("caidos", []))
	cargar_conocidos(datos.get("conocidos", null))
	if enemigos_activos:
		enemigos.iniciar(datos_enemigos, arbol_talado)
	_avisos_enemigos.clear()
	_venta_de_anoche = 0
	_partos_de_anoche.clear()
	_enfermos_de_anoche.clear()
	_desmayo_pendiente = false
	vida.llenar()
	# Una partida de cuando la barra tenía 12 puede traer una ranura que ya no existe.
	var guardada := int(datos.get("ranura", 0))
	elegir_ranura(guardada if guardada >= 0 and guardada < Inventario.ESPACIOS_BARRA else 0)


## Los objetos que Diana conoce. Una partida vieja no los trae: se toma lo que
## tenga en la mochila (por eso se llama después de cargar el inventario).
func cargar_conocidos(datos: Variant) -> void:
	conocidos.clear()
	if datos is Array:
		for id: Variant in datos:
			conocer(StringName(str(id)))
		return
	for id: StringName in inventario.totales():
		conocer(id)


## "1.500 Dz": separador de miles con punto, como en Colombia.
static func formatear_dinero(cantidad: int) -> String:
	var texto := str(absi(cantidad))
	var con_puntos := ""
	while texto.length() > 3:
		con_puntos = "." + texto.right(3) + con_puntos
		texto = texto.left(texto.length() - 3)
	return ("-" if cantidad < 0 else "") + texto + con_puntos + " Dz"


func _comprar_animales(ficha: ItemData, cantidad: int, precio_unidad: int) -> bool:
	if cantidad <= 0 or not cabe_animal(ficha, cantidad):
		return false
	if not gastar_dinero(cantidad * precio_unidad):
		return false
	for i in cantidad:
		EventBus.animal_llega.emit(ficha.raza.especie, {"raza": String(ficha.raza.id)})
	return true


## Un animal llega a la finca (comprado o regalado): va a su instalación.
func _al_llegar_animal(especie: StringName, datos: Dictionary) -> void:
	var animal := animales.recibir(especie, datos)
	if animal:
		EventBus.mensaje.emit("%s llegó al %s." % [animal.nombre, "gallinero" if especie == &"gallina" else "corral"])


func _al_cansarse_la_tierra(_celda: Vector2i) -> void:
	Gente.relaciones.banderas[BANDERA_TIERRA_CANSADA] = true
	anotar_receta_compostera()


## Pone la bandera receta_compostera si ya toca (ComposterasSim.receta_aprendida)
## y avisa la primera vez. La llaman la tierra cansada, cada boñiga recogida y el
## SaveManager al cargar (así una partida vieja que ya la tenía no la pierde).
## Devuelve true si se aprendió ahora.
func anotar_receta_compostera(avisar := true) -> bool:
	var banderas := Gente.relaciones.banderas
	if banderas.has(ComposterasSim.BANDERA_RECETA):
		return false
	if not ComposterasSim.receta_aprendida(banderas, animales.corral.bonigas_recogidas):
		return false
	banderas[ComposterasSim.BANDERA_RECETA] = true
	if avisar:
		EventBus.mensaje.emit("La abuela le enseñó a hacer una compostera: ya está en la mochila.")
	return true


func _al_construir_compostera(_celda: Vector2i) -> void:
	Gente.relaciones.banderas[BANDERA_COMPOSTERA_HECHA] = true


## Las herramientas van de a una por espacio; lo demás se apila.
func _pila_de(id: StringName) -> int:
	var ficha := item(id)
	if ficha and ficha.tipo == ItemData.Tipo.HERRAMIENTA:
		return 1
	return Inventario.PILA_MAXIMA


func _archivos_tres(carpeta: String) -> Array:
	var archivos := []
	for archivo in ResourceLoader.list_directory(carpeta):
		if archivo.ends_with(".tres"):
			archivos.append(archivo)
	archivos.sort()
	return archivos


func _al_terminar_dia(fecha: Fecha) -> void:
	# El clima de mañana ya se sabe (Clima cambia al amanecer, después de esto):
	# si llueve, la lluvia de la madrugada riega y los cultivos amanecen mojados.
	cultivos.nuevo_dia(Clima.llueve_manana())
	# Las ratas comen del comedero antes que las gallinas; el zorro las asusta.
	if enemigos_activos:
		_avisos_enemigos = enemigos.pasar_noche(datos_enemigos, animales.gallinero, animales.gallinero.puerta_cerrada)
	var sanos := animales.todos().filter(func(a: AnimalSim) -> bool: return not a.enfermo)
	animales.nuevo_dia()
	_enfermos_de_anoche.assign(sanos.filter(func(a: AnimalSim) -> bool: return a.enfermo))
	if fecha:
		animales.anotar_noche(fecha.dia_total())
	composteras.nuevo_dia(fecha.dia_total() if fecha else 0)
	pozos.nuevo_dia()
	_venta_de_anoche = vender_cajon()["total"]


func _al_empezar_dia(_fecha: Fecha) -> void:
	energia.recuperar_al_dormir(TimeManager.trasnocho)
	vida.llenar()
	if _venta_de_anoche > 0:
		EventBus.mensaje.emit("La chiva de Yeison pasó por el cajón: +%s" % formatear_dinero(_venta_de_anoche))
		_venta_de_anoche = 0
	for parto in _partos_de_anoche:
		var cria: AnimalSim = parto[0]
		var madre: AnimalSim = parto[1]
		EventBus.mensaje_importante.emit("¡%s parió anoche! Nació %s. Hoy necesita el calostro: ordeñe a %s y déselo." % [madre.nombre, cria.nombre, madre.nombre])
		EventBus.cria_nacida.emit(cria.especie, madre.nombre, cria.nombre)
	_partos_de_anoche.clear()
	if not _enfermos_de_anoche.is_empty():
		EventBus.mensaje_importante.emit(texto_enfermos(_enfermos_de_anoche, animales.corral.cria_sin_calostro_anoche))
		_enfermos_de_anoche.clear()
	if animales.gallinero.encerradas_anoche:
		EventBus.mensaje.emit(MENSAJE_ENCERRADAS)
	if enemigos_activos:
		_amanecer_de_los_bichos()
	if _desmayo_pendiente:
		_despertar_del_desmayo()


## Avisa lo de anoche (ratas, zorro) y a veces llega un enjambre nuevo al monte.
func _amanecer_de_los_bichos() -> void:
	var avisos := _avisos_enemigos.duplicate()
	_avisos_enemigos.clear()
	var nuevo := enemigos.nuevo_dia(datos_enemigos, _azar_enemigos, arbol_talado)
	if nuevo != "":
		avisos.append("Llegó un enjambre de abejas a un árbol del monte.")
	if not avisos.is_empty():
		EventBus.mensaje.emit(" ".join(avisos))


## Diana se quedó sin corazones: se ve un momento en el suelo y pasa a la mañana
## siguiente en la cama de la abuela (como dormir). Los enemigos oyen la señal y se van.
func _al_desmayarse() -> void:
	_desmayo_pendiente = true
	Sonido.tocar(&"desmayo")
	EventBus.diana_desmayada.emit()
	if not is_inside_tree():
		return
	await get_tree().create_timer(vida.datos.segundos_desmayo, false).timeout
	if not _desmayo_pendiente:
		return  # ya amaneció por otro lado (se cargó la partida, durmió a las 2 a. m.)
	TimeManager.dormir()


## La mañana después del desmayo: amanece en la cama de la abuela con media energía,
## el cobro de la Dra. Camila y el aviso. No pierde nada de la mochila.
## El mapa se pide aquí y no antes de dormir: si el reloj la duerme a las 2:00 a. m.
## mientras está en el suelo, también amanece en la casa.
func _despertar_del_desmayo() -> void:
	_desmayo_pendiente = false
	EventBus.cambio_de_mapa_pedido.emit(MAPA_DESMAYO, LLEGADA_DESMAYO)
	energia.actual = roundi(energia.maximo * vida.datos.fraccion_energia_desmayo)
	energia.cambio.emit(energia.actual, energia.maximo)
	var cobro := cobro_por_desmayo()
	if cobro > 0:
		gastar_dinero(cobro)
	Gente.relaciones.banderas[BANDERA_DESMAYO] = true
	Gente.relaciones.aplicar_efectos(&"ines", {"animo": {ANIMO_DESMAYO: vida.datos.animo_ines_desmayo}})
	var aviso := texto_desmayo(cobro)
	# Después del fundido del amanecer, para que se alcance a leer.
	if is_inside_tree():
		await get_tree().create_timer(1.0, false).timeout
	EventBus.mensaje_importante.emit(aviso)


## El aviso de los animales que amanecieron enfermos: "Pinta amaneció enferma: ...",
## "Amanecieron enfermas: Pinta y Rosita. ..." o el de la mastitis y el calostro.
static func texto_enfermos(enfermos: Array[AnimalSim], sin_calostro := false) -> String:
	if enfermos.is_empty():
		return ""
	if enfermos.size() == 1:
		var animal := enfermos[0]
		if animal.enfermedad == &"mastitis":
			return "%s amaneció con mastitis por no ordeñarla: hay que ordeñarla y cuidarla unos días." % animal.nombre
		if sin_calostro and animal.madre != "":
			return "%s amaneció débil y enferma: no tomó el calostro. Necesita unos días de cuidado." % animal.nombre
		return "%s amaneció enferma: necesita comida, agua y unos días de cuidado." % animal.nombre
	var nombres: PackedStringArray = []
	for animal in enfermos:
		nombres.append(animal.nombre)
	var ultimo := nombres[nombres.size() - 1]
	nombres.remove_at(nombres.size() - 1)
	return "Amanecieron enfermas: %s y %s. Necesitan comida, agua y unos días de cuidado." % [", ".join(nombres), ultimo]


## "Diana se desmayó. La Dra. Camila la atendió: 50 Dz. Amaneció en la cama de la abuela."
static func texto_desmayo(cobro: int) -> String:
	var pago := ": %s" % formatear_dinero(cobro) if cobro > 0 else " sin cobrarle"
	return "Diana se desmayó. La Dra. Camila la atendió%s. Amaneció en la cama de la abuela." % pago
