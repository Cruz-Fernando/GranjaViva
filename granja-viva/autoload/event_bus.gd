extends Node
## Señales globales del juego.
##
## Un sistema emite aquí y otro escucha, sin que ninguno conozca al otro.
## Ejemplo: la puerta no sabe quién carga los mapas; solo avisa que la pisaron.


## Una puerta o un camino pide llevar al jugador a otro mapa.
## [param ruta] es la escena del mapa nuevo y [param llegada] el nombre
## del Marker2D (dentro del nodo "Llegadas") donde aparece el jugador.
signal cambio_de_mapa_pedido(ruta: String, llegada: String)


## Diana usa la herramienta (&"usar") o interactúa (&"interactuar") con la casilla
## que tiene enfrente. Quien maneje esa casilla (por ejemplo el Campo) responde.
signal accion_en_celda(celda: Vector2i, accion: StringName)

## Texto corto para mostrar en pantalla, como "+3 Fríjol".
signal mensaje(texto: String)

## Diana abrió el cajón de envío: la mochila se abre para dejar o sacar cosas.
signal cajon_envio_abierto

## Diana le habla a un vecino. Si tiene un objeto para regalar en la mano, va en [param regalo].
signal conversacion_pedida(personaje: StringName, regalo: ItemData)

## Diana le pide a un tendero comprar y vender. La ventana de la tienda se abre.
signal tienda_pedida(personaje: StringName)

## Se cumplió una misión de la historia (por ejemplo &"cerca_corral").
## Quien la escuche puede abrir lo que sigue, como la escena de la abuela.
signal mision_cumplida(id: StringName)

## Llega un animal a la finca, comprado o regalado. [param especie] es &"gallina"
## o &"vaca"; [param datos] trae lo que se sepa de él (nombre, raza, dias_prenez...).
signal animal_llega(especie: StringName, datos: Dictionary)

## Anoche nació una cría en la finca (el parto de Lucero: la ternera Aurora).
## [param madre] y [param cria] son los nombres. Lo emite Partida al amanecer.
signal cria_nacida(especie: StringName, madre: String, cria: String)

## Cambió el clima: al amanecer o al cargar la partida. Cada uno es "sol",
## "nublado" o "lluvia" (ver el autoload Clima).
signal clima_cambiado(hoy: String, manana: String)

## Diana prende una radio: se abre la ventana con la transmisión del día.
signal radio_pedida

## Ya se armó el mapa nuevo (lo emite main). [param ruta] es su escena. Sirve para
## lo que depende de dónde está Diana, como la lluvia, que no cae bajo techo.
signal mapa_cargado(ruta: String)

## Diana lee un letrero con el mapa. [param desde] es la escena del mapa donde está
## el letrero, para marcar "Usted está aquí".
signal mapa_pedido(desde: String)
