# La pila de la abuela

| | |
| --- | --- |
| id | `pila` |
| Tipo | instalación fija del mapa (no se construye) |
| Fase | 1 |
| Estado | en código: `scenes/world/objetos/pila.tscn`, en `finca.tscn` como `Granja/Pila` en (416, 208), casillas 25 y 26 de las filas 11 y 12. Sprite temporal `assets/sprites/temporal/pila.png` de un cuadro (falta la animación) |
| Quién la tiene | artista (sprite), mapas o gameplay (ponerla en la finca), gameplay (llenar la regadera) |

## Para qué sirve

Un tanque de cemento con llave, de los que hay en todas las fincas, que recibe agua por
una manguera desde la toma de la quebrada. Es la segunda fuente de agua para la
[regadera](../objetos/regadera.md), a medio camino entre la casa, el gallinero (columna
31) y el corral (columnas 22 a 37), que hoy quedan a más de 20 casillas de la quebrada.
Más adelante es de donde salen las mangueras de los [bebederos con
flotador](../mejoras/bebedero_flotador.md).

**Cuándo aparece:** está desde el día 1, con lama y hojas secas: "La pila de la abuela.
Todavía le llega agua".

## Números

| Dato | Valor |
| --- | --- |
| Tamaño | 2x2 casillas (32x32 px); choca en la fila de abajo |
| Llenar la regadera | 0 de energía, hasta el tope |
| Agua | sin límite en la Fase 1 |
| Dónde | entre la casa (14, 10) y el gallinero (31, 9), cerca de la casilla (24, 12) del mapa. La posición exacta la decide quien edite `finca.tscn` |

## Para el artista

- **Sprite de 32x32** `pila.png`: tanque de cemento (`BLANCO_SOMBRA`, borde
  `PARED_INT_OSC`, manchas de lama `PASTO_OSC`), agua `AGUA` y `AGUA_CLA` adentro, llave
  de `VIDRIO` sobre un tubo y la manguera negra (`CONTORNO`) que sale hacia el oeste.
- **Animación:** el agua tiene 2 cuadros de brillo (0,8 s), y la llave gotea cada 2 s
  (1 gota de `AGUA_CLA`, 3 cuadros).
- **Sonido:** usa `llenar_regadera.wav` de la regadera. Opcional: goteo suave en bucle
  cuando Diana está cerca.

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Objeto fijo con colisión y aviso "E: llenar la regadera" | **Sí:** mismo patrón que `bebedero.gd` (`Cercania`, `acepta_golpe`, `golpear`) |
| Llenar la regadera | **No:** depende de la capacidad de la regadera (ver su ficha) |
| Ponerla en la finca | La finca no tiene generador: se agrega en `finca.tscn` dentro de `Granja` |

## Para el guionista

- Inés: "Esa pila la hizo su abuelo con la plata de la primera cosecha de café".
- Es un buen sitio para que aparezca la primera Chorrita más adelante (Acto 1, paso 5):
  una gota que no cae.
