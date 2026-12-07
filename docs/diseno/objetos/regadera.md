# Regadera con capacidad (y la regadera de zinc)

| | |
| --- | --- |
| id | `regadera` (la de la abuela, ya existe) y `regadera_zinc` (nueva) |
| Tipo | herramienta |
| Fase | 1 |
| Estado | en código (falta la barra de agua en la ranura y los íconos) |
| Quién la tiene | gameplay (agua, fuentes, guardado), funcionalidades (barra en la ranura), artista (íconos y efecto de llenar) |

## Para qué sirve

Hoy la regadera nunca se acaba. Con capacidad, el agua vuelve a ser algo que se
carga: Diana baja a la quebrada, llena, riega, vuelve. Es la mecánica que conecta el
día a día con el tema de la historia (el agua se está yendo de la vereda) y prepara
el terreno para el Acueducto veredal de la Junta, que en la historia "da agua para
riego en toda la finca sin regadera".

**Cuándo aparece:** desde el día 1 (es la regadera de lata de la abuela). La de zinc
la vende Aurelio desde el principio.

## Números

| Dato | Regadera de la abuela (lata) | Regadera de zinc |
| --- | ---: | ---: |
| Capacidad | 12 cargas | 24 cargas |
| Precio | regalo inicial | 500 Dz donde Aurelio (no se vende) |
| Regar una casilla | 1 carga y 1 de energía | igual |
| Llenar un bebedero | lo que le falte al bebedero, hasta lo que haya en la regadera; 1 de energía | igual |
| Llenarla | 0 de energía, de una vez hasta el tope | igual |

**Una carga es una unidad de agua del bebedero.** Así sirve la misma cuenta para los
dos usos: el bebedero del gallinero (4) se llena con un tercio de la regadera y el de
Lucero (10) casi con la regadera entera. Hoy un uso de regadera llena cualquier
bebedero completo; con la capacidad pasa a costar lo que de verdad le falta.

**Por qué 12:** la quebrada pasa a unas 6 casillas de la casa (`Suelo`, columnas 5 a
9 de `finca.tscn`) y Diana camina a 5 casillas por segundo. Una huerta de 30 casillas
pide 3 viajes de unos 8 minutos de juego cada uno. Se nota sin cansar. **Por qué 24 y
500 Dz:** ahorra un viaje de cada dos; cuesta lo que deja Lucero con leche buena en
una semana o la mitad de la primera cosecha de maíz.

**Si se acaba el agua:** "La regadera está vacía. Hay agua en la quebrada o en la
pila". No gasta energía.

## Dónde se llena

1. **La quebrada de la finca:** cualquier casilla de agua del borde oeste. Se usa la
   regadera de frente al agua (C, espacio o clic), igual que al regar.
2. **La pila de la abuela** junto al patio (ver [pila](../instalaciones/pila.md)). Queda
   cerca del gallinero y del corral, a mitad de camino.

El bebedero **no** sirve para llenar la regadera: el bebedero se llena con ella, y
sacar agua del de los animales sería quitársela. Si el pedido decía "se llena en la
quebrada o el bebedero" en ese sentido, lo dejo como pregunta para el usuario.

## Para el artista

- **Íconos de 16x16:** la regadera de lata ya existe (`icono_regadera`). Hacen falta
  dos versiones más: **vacía** (sin brillo de agua en la boca) y la **de zinc**
  (`BLANCO_SOMBRA` y `VIDRIO_BRILLO`, con remaches de `CONTORNO`, más grande).
- **Barra de agua** debajo del ícono en la barra de abajo: 12x2 px, relleno `AGUA` y
  fondo `AGUA_OSC`. Si es poca agua (menos de 3 cargas), parpadea en `AGUA_CLA`.
- **Llenar:** Diana usa la pose de regar (la que esté haciendo el artista) hacia el
  agua, con 3 o 4 partículas de `ESPUMA` y `AGUA_CLA` subiendo. Menos de 0,3 s.
- **Sonidos:** `llenar_regadera.wav` (gorgoteo que sube de tono, 0,4 s) y
  `regadera_vacia.wav` (gota sola, 0,15 s).

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Gastar energía al regar | **Sí** (`energia_por_uso = 1`) |
| Capacidad de agua | **No.** Propuesta: `ItemData.capacidad_agua: int = 0` en el grupo de herramientas (12 en la de lata, 24 en la de zinc) y `Partida.agua_regadera: Dictionary` (id → cargas) que se guarda en el SaveManager. Una regadera nueva llega llena |
| Llenar en el agua | **No.** `mapa_finca.gd` hoy trata el agua como "objeto fijo" y no hace nada. Propuesta: custom data `agua` en el TileSet (como `arable`) para no depender de coordenadas del atlas; los demás mapas con agua pueden usarlo después |
| Gastar lo que falta al llenar un bebedero | **Parcial.** `InstalacionSim.llenar_bebedero()` llena todo; hace falta `llenar_bebedero(cargas) -> int` que devuelva cuánto usó |
| Regadera de zinc en la tienda | **Sí** con su `.tres` (`precio_compra = 500`, `herramienta = REGADERA`), pero **solo cuando exista la capacidad**: si no, sería una copia de la de lata. Por eso no la dejé creada |
| Lluvia | Sin cambio: la lluvia moja la tierra, no la regadera |

Pruebas: regar con la regadera vacía no gasta energía ni moja; llenar en el agua la
deja en 12; llenar el bebedero del corral con 6 cargas deja el bebedero en 6 y la
regadera en 0; el agua se guarda y se carga.

## Para el guionista

- **Abuela Inés** el día 1: "La regadera es vieja pero no se sale. El agua la saca de
  la quebrada, mientras haya".
- **Don Aurelio** vende la de zinc: "Esa de lata era de su abuelo. Esta le dura otros
  cuarenta años".
- **Don Efraín** puede comentar que la quebrada baja más flaca cada verano (prepara el
  Acto 2).

## Para después (no es de la Fase 1)

- Manguera desde la toma: regar sin cargar en un radio de la pila. Fase 2.
- El Acueducto veredal de la Junta: riego sin regadera en Verano grande. Ya está en la
  historia.
- En Verano grande la quebrada de la finca se seca por tramos y hay que ir más lejos.
  Fase 2, con el clima.
