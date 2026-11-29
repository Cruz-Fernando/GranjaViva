extends Node
## Señales globales del juego.
##
## Un sistema emite aquí y otro escucha, sin que ninguno conozca al otro.
## Ejemplo: la puerta no sabe quién carga los mapas; solo avisa que la pisaron.


## Una puerta o un camino pide llevar al jugador a otro mapa.
## [param ruta] es la escena del mapa nuevo y [param llegada] el nombre
## del Marker2D (dentro del nodo "Llegadas") donde aparece el jugador.
signal cambio_de_mapa_pedido(ruta: String, llegada: String)
