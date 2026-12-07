# Entregas de arte de la ronda 2

Lo que dibujó y sonorizó el artista para las [fichas de diseño](../diseno/README.md).
Los programadores solo tienen que apuntar a estos archivos: los nombres y tamaños son
los de las fichas. Todo sale de `herramientas/arte_objetos.py` (imágenes) y
`herramientas/sonidos.py` (sonidos); ver la [guía de estilo](GUIA_ESTILO.md).

Rutas: las imágenes en `res://assets/sprites/temporal/` y los sonidos en
`res://assets/audio/` (se tocan con `Sonido.tocar(&"nombre")` o
`Sonido.tocar_en(&"nombre", posicion)`), salvo que se diga otra cosa. "Cuadros" son
columnas de izquierda a derecha.

## Íconos nuevos en `iconos.png`

`iconos.png` creció hacia abajo: las filas 0 a 2 no se movieron. Cada ícono es de
16x16; la región para el `AtlasTexture` del `.tres` es
`Rect2(columna * 16, fila * 16, 16, 16)`.

| Ícono | Columna, fila | Región | Para |
| --- | --- | --- | --- |
| Plátano (dos dedos verdes cruzados) | 0, 3 | `Rect2(0, 48, 16, 16)` | `data/items/platano.tres` |
| Colino de plátano (con raíz y terrón) | 1, 3 | `Rect2(16, 48, 16, 16)` | `data/items/colino_platano.tres` |

## Plátano ([ficha](../diseno/cultivos/platano.md))

| Archivo | Tamaño | Cuadros | Para |
| --- | --- | --- | --- |
| `platano.png` | 160x48 | 5 de 32x48: colino, mata joven, mata grande, con la bellota, con el racimo | El cultivo `platano` (`tamano_cuadro = Vector2i(32, 48)`, `fila_en_hoja = 0`). El pie va centrado abajo: los 16 px del medio caen sobre la casilla |
| `platano_vaiven.png` | 160x48 | Los mismos 5, con las hojas de las etapas 2 a 4 corridas 1 px (las 0 y 1 son iguales) | Opcional: el segundo cuadro del vaivén. Alternar con `platano.png` cada 0,6 s, desfasado por casilla |
| `machete.wav` | 0,25 s | | Al cosechar el racimo y en cada golpe al tumbar la mata |

Color nuevo de la paleta: `BELLOTA` (122, 42, 72), con brillo `TEJA_OSC`.
