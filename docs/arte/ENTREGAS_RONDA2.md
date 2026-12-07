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
| Regadera de lata vacía | 2, 3 | `Rect2(32, 48, 16, 16)` | La regadera sin agua (cambiar el ícono cuando `agua == 0`) |
| Regadera de zinc (llena) | 3, 3 | `Rect2(48, 48, 16, 16)` | `data/items/regadera_zinc.tres` |
| Regadera de zinc vacía | 4, 3 | `Rect2(64, 48, 16, 16)` | La de zinc sin agua |
| Compost (puñado oscuro) | 5, 3 | `Rect2(80, 48, 16, 16)` | `data/items/compost.tres` |
| Boñiga (con su mosca) | 6, 3 | `Rect2(96, 48, 16, 16)` | `data/items/boniga.tres` |
| Compostera | 7, 3 | `Rect2(112, 48, 16, 16)` | El ítem para construirla |
| Nidal | 0, 4 | `Rect2(0, 64, 16, 16)` | La mejora del nidal (`MejoraData`) |
| Comedero de tolva | 1, 4 | `Rect2(16, 64, 16, 16)` | La mejora de la tolva |
| Kit del flotador (bola y manguera) | 2, 4 | `Rect2(32, 64, 16, 16)` | La mejora del bebedero con flotador |
| Cuajada (en hoja de plátano) | 3, 4 | `Rect2(48, 64, 16, 16)` | `data/items/cuajada.tres` |
| Cuajo (frasquito con etiqueta amarilla) | 4, 4 | `Rect2(64, 64, 16, 16)` | `data/items/cuajo.tres` |

La regadera de lata de siempre (`Rect2(16, 0, 16, 16)`) ahora tiene una gota de agua
en la boca: es la "llena".

## Plátano ([ficha](../diseno/cultivos/platano.md))

| Archivo | Tamaño | Cuadros | Para |
| --- | --- | --- | --- |
| `platano.png` | 160x48 | 5 de 32x48: colino, mata joven, mata grande, con la bellota, con el racimo | El cultivo `platano` (`tamano_cuadro = Vector2i(32, 48)`, `fila_en_hoja = 0`). El pie va centrado abajo: los 16 px del medio caen sobre la casilla |
| `platano_vaiven.png` | 160x48 | Los mismos 5, con las hojas de las etapas 2 a 4 corridas 1 px (las 0 y 1 son iguales) | Opcional: el segundo cuadro del vaivén. Alternar con `platano.png` cada 0,6 s, desfasado por casilla |
| `machete.wav` | 0,25 s | | Al cosechar el racimo y en cada golpe al tumbar la mata |

Color nuevo de la paleta: `BELLOTA` (122, 42, 72), con brillo `TEJA_OSC`.

## Regadera ([ficha](../diseno/objetos/regadera.md))

| Archivo | Tamaño | Cuadros | Para |
| --- | --- | --- | --- |
| `barra_agua_fondo.png` | 12x2 | 1 | Fondo de la barra de agua, debajo del ícono en la barra de abajo (`TextureProgressBar.texture_under`) |
| `barra_agua.png` | 12x2 | 1 | Relleno (`texture_progress`) |
| `barra_agua_poca.png` | 12x2 | 1 | Relleno claro para el parpadeo con menos de 3 cargas: alternarlo con `barra_agua.png` cada 0,25 s |
| `llenar_regadera.wav` | 0,4 s | | Al llenar la regadera en el agua o en la pila |
| `regadera_vacia.wav` | 0,15 s | | Al intentar regar sin agua |
| Efecto `llenar` | 0,28 s | 4 burbujas que suben | `Efectos.en_celda(mapa, celda, &"llenar")` en la casilla de agua, junto con la animación de regar mirando al agua |

## Pila ([ficha](../diseno/instalaciones/pila.md))

| Archivo | Tamaño | Cuadros | Para |
| --- | --- | --- | --- |
| `pila.png` | 64x32 | 2 de 32x32: el brillo del agua corrido | La pila de la finca (cerca de la casilla 24, 12). Base abajo: ocupa 2x2 casillas. Alternar los cuadros cada 0,8 s (`hframes = 2`). La manguera sale por el borde izquierdo a 25-26 px de arriba, para empatar el `Line2D` hasta los bebederos |
| `pila_gota.png` | 96x32 | 3 de 32x32: la gota en la llave, cayendo y la ondita en el agua | Encima de la pila, con el mismo origen (`hframes = 3`). Cada 2 s pasa los 3 cuadros (unos 0,12 s cada uno) y se esconde |
| `llenar_regadera.wav` | 0,4 s | | El mismo de la regadera, al llenarla en la pila |

## Suelo vivo ([ficha](../diseno/cultivos/suelo_vivo.md))

Cuatro tiles nuevos en el atlas de la finca, `res://assets/tiles/temporal/finca_temporal.png`
(fila 6, columnas 4 a 7; ya están en `finca_temporal.tres`, fuente 0). Se pintan en la
capa `Labranza` de `campo.gd` en lugar de `ARADA := Vector2i(5, 0)` y
`MOJADA := Vector2i(6, 0)`, según la banda de fertilidad. Como la tierra arada de hoy,
son tiles sueltos que casan con cualquier vecino (no tienen máscaras de unión).

| Tile | Coordenadas en el atlas | Para |
| --- | --- | --- |
| Rica, seca | `Vector2i(4, 6)` | Fertilidad alta, sin regar (raicillas verdes y un brillo) |
| Rica, mojada | `Vector2i(5, 6)` | Fertilidad alta, regada |
| Cansada, seca | `Vector2i(6, 6)` | Fertilidad baja o agotada, sin regar (clara, con grietas) |
| Cansada, mojada | `Vector2i(7, 6)` | Fertilidad baja o agotada, regada |
| Normal, seca y mojada | `Vector2i(5, 0)` y `Vector2i(6, 0)` | Las de siempre, para la fertilidad media |

| Archivo o efecto | Tamaño | Para |
| --- | --- | --- |
| `echar_compost.wav` | 0,2 s | Al echar compost en una casilla |
| Efecto `compost` | 0,28 s, 5 granitos oscuros que caen | `Efectos.en_celda(mapa, celda, &"compost")` al echar compost |

## Compostera, compost y boñiga ([ficha](../diseno/instalaciones/compostera.md))

| Archivo | Tamaño | Cuadros | Para |
| --- | --- | --- | --- |
| `compostera.png` | 96x32 | 3 de 32x32: vacía, con material, lista | La escena de la compostera (2x2 casillas, base abajo; `hframes = 3`, `frame` = el estado) |
| `compostera_vapor.png` | 64x32 | 2 de 32x32 de vapor tenue (semitransparente) | Opcional: encima de la compostera con material, mismo origen, en las mañanas frías; 1 s cada cuadro |
| `boniga.png` | 16x16 | 1 | La boñiga en el corral, aplastada contra el pasto (base abajo) |
| `voltear_compost.wav` | 0,3 s | | Al voltear el montón (con una sacudida por tween y `Efectos` `&"terrones"`) |
| `recoger_boniga.wav` | 0,15 s | | Al recoger una boñiga del corral |

## Mejoras de los animales ([nidal](../diseno/mejoras/nidal.md), [tolva](../diseno/mejoras/comedero_tolva.md), [flotador](../diseno/mejoras/bebedero_flotador.md))

| Archivo | Tamaño | Cuadros | Para |
| --- | --- | --- | --- |
| `nidal.png` | 64x16 | 2 de 32x16: vacío, con huevos | El nidal del gallinero (2 casillas de ancho, base abajo) |
| `comedero_tolva.png` | 48x32 | 3 de 16x32: vacío, a medias, lleno | Reemplaza la textura de `comedero.tscn` cuando tiene la tolva: `hframes = 3` y `offset = Vector2(0, -16)` (hoy es `Vector2(0, -8)`) para que la base quede en el mismo sitio. Con la tolva, `frame` = 0 si no hay alimento, 1 si queda menos de la mitad y 2 si más |
| `bebedero_flotador.png` | 32x16 | 2 de 16x16: con poca agua, lleno | Reemplaza `bebedero.png` en los dos bebederos (gallinero y corral, los dos usan `bebedero.tscn`) cuando tienen el flotador. Mismo tamaño y `hframes = 2`. La manguera sale por el borde izquierdo a 7 px de arriba |
| `grano.wav` | 0,4 s | | Al llenar un comedero (el de tolva y también el de hoy) |
| `cacareo_huevo.wav` | 0,5 s | | En la mañana, la gallina que puso en el nidal (con `Sonido.tocar_en`) |
| `recoger_huevos.wav` | 0,15 s | | Al recoger los huevos del nidal |
| `chorrito.wav` | 0,5 s | | Opcional: el flotador llena el bebedero en la mañana, si Diana está cerca |

## Cuajada y cuajo ([ficha](../diseno/objetos/cuajada.md))

Los dos íconos están en la tabla de `iconos.png` de arriba (fila 4, columnas 3 y 4).

| Archivo | Tamaño | Para |
| --- | --- | --- |
| `chapoteo.wav` | 0,3 s | Al fabricar la cuajada |

## Libreta de campo ([ficha](../diseno/objetos/libreta_de_campo.md))

| Archivo | Tamaño | Cuadros | Para |
| --- | --- | --- | --- |
| `libreta.png` | 48x48 | 1, en 9 partes | `NinePatchRect` con `patch_margin_*` = 12 (4 de cuero y 8 de papel). El centro, de 24x24, se puede repetir (`axis_stretch` = tile) y la cuadrícula de 8 px casa. La mancha de café está en la esquina de abajo a la derecha |
| `libreta_abierta.png` | 432x280 | 1 | La libreta abierta entera, con las medidas de la ficha: tapa de 4 px, dos páginas de 208x272 y el lomo de 8 px en el centro. Ponerla en (104, 36) y listo; o usar `libreta.png` si se quiere estirar |
| `libreta_abrir.png` | 1296x280 | 3 de 432x280: cerrada, a medio abrir, abierta | Abrir: 60 ms cada uno. Cerrar: al revés. El último es igual a `libreta_abierta.png` |
| `libreta_pagina.png` | 1728x280 | 4 de 432x280: la hoja se dobla, se para en el lomo, cae a la izquierda y se asienta | Pasar página: 40 ms cada uno; después se muestra la página nueva sobre `libreta_abierta.png` |
| `libreta_pestanas.png` | 80x96 | 4 columnas de 20x48 (animales `TEJA`, cultivos `PASTO`, vecinos `AZUL_PUERTA`, notas `AMARILLO`) x 2 filas | Fila 0 normal (16 px de cartulina y 4 transparentes a la derecha); fila 1 la elegida, que sobresale 4 px más. El borde izquierdo va pegado al borde derecho de la libreta, en y = 52, 104, 156 y 208. Región: `Rect2(i * 20, fila * 48, 20, 48)` |
| `libreta_iconos.png` | 56x8 | 7 de 8x8: bien, atención, enferma, corazón lleno, corazón vacío, gota, espiga | Región `Rect2(i * 8, 0, 8, 8)` en ese orden |
| `retratos/<nombre>.png` | 16x16 | 1 | Retratos: `gallina_colorada`, `gallina_negra`, `gallina_blanca`, `lucero` y los 13 vecinos por su id (`aurelio`, `camila`, `efrain`, `fernando`, `ines`, `julian`, `lucia`, `marleny`, `mateo`, `rosalba`, `ruperta`, `saldana`, `yeison`). El de 32x32 de la ficha del animal es el mismo con `scale = 2` |
| `abrir_libreta.wav` | 0,2 s | | Al abrir y al cerrar la libreta |
| `pasar_pagina.wav` | 0,2 s | | Al pasar página o cambiar de pestaña |
| `lapiz.wav` | 0,3 s | | Al abrir una nota nueva de la abuela |

Las barras de los cuatro factores y la gráfica de leche no llevan imagen: se pintan con
los colores de la ficha (`PASTO` desde 0,8, `AMARILLO` de 0,5 a 0,8, `ROJO` debajo, fondo
`BLANCO_SOMBRA`; leche corriente `BLANCO_SOMBRA`, buena `AGUA_CLA`, excelente
`AMARILLO`). En Godot: `Color8(95, 154, 60)`, `Color8(240, 204, 70)`,
`Color8(204, 62, 56)`, `Color8(214, 205, 184)` y `Color8(111, 168, 214)`.

## Lluvia y radio (ya conectadas)

| Archivo | Tamaño | Para |
| --- | --- | --- |
| `lluvia_gota.png` | 2x7 | Las gotas de cerca (nodo `Gotas` de `scenes/world/lluvia.tscn`), ya inclinadas como caen |
| `lluvia_gota_lejos.png` | 1x4 | Las de atrás, más lentas y tenues (nodo `Lejos`) |
| `lluvia_salpicadura.png` | 5x3 | Goticas que rebotan en el suelo por toda la pantalla (nodo `Salpicaduras`, 0,22 s cada una) |
| `radio.png` | 16x16 | La radio de la casa de la abuela y de la casa comunal (`scenes/world/objetos/radio.tscn`); mismo tamaño y sitio que la temporal |

`lluvia.tscn` ya usa las tres texturas y `lluvia.gd` prende y apaga las tres capas
juntas; no hay que hacer nada más.

## Dibujo de la nota `nota_chorrita` (pedido del guionista)

| Archivo | Tamaño | Para |
| --- | --- | --- |
| `nota_chorrita.png` | 64x48, sin fondo | El dibujo de la abuela en la nota `nota_chorrita` de la libreta: va sobre la hoja crema de la página derecha (por ejemplo arriba, centrado, a escala 1 o 2) |

Qué se ve: a la izquierda, el primer chorro bajando entre tres piedras hasta un pocito;
a la derecha, una Chorrita que se asoma y saluda con un bracito: una gota de agua con
ojos y sonrisa, un brillo arriba a la izquierda y una hojita verde en la punta, con
dos o tres chispitas alrededor. Está hecho como un dibujo a lápiz (trazos grises de
`VIDRIO` y `VIDRIO_BRILLO`) con acuarela azul aguada (`AGUA_CLA` y `AGUA`
semitransparentes) y la hojita en `PASTO`, para que parezca pintado en la libreta y no
un sprite del juego. Es el primer dibujo de una Chorrita: si después se dibujan en el
mundo, conviene seguir esta forma de gota con hojita.

## Música (ya conectada)

| Archivo | Largo | Para |
| --- | --- | --- |
| `res://assets/audio/musica/finca_dia.wav` | 32,7 s, en bucle | El día al aire libre. Aire de pasillo lento en 3/4 y mi menor, a 88 por minuto: bajo de guitarra, tiple rasgueando y una flauta con la melodía. Compuesta aquí y sintetizada por `herramientas/musica.py` |

El bucle está en el `.import` (`edit/loop_mode=2`) y el final empata con el principio.
`Sonido` la pone sola al cargar un mapa al aire libre (con un fundido de 1,5 s, a
-14 dB) y la apaga despacio bajo techo. Para otras piezas: `Sonido.poner_musica(&"nombre")`
y `Sonido.quitar_musica()`. Sin ventana (las pruebas) no suena. Queda por decidir si
se calla de noche o si la noche lleva otra pieza.
