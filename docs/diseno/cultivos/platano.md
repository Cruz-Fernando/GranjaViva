# Plátano

| | |
| --- | --- |
| id | cultivo `platano`, producto `platano`, semilla `colino_platano` |
| Tipo | cultivo perenne |
| Fase | 1 (MVP: el cuarto cultivo de la hoja de ruta) |
| Estado | en código: `data/crops/platano.tres`, `data/items/platano.tres` y `colino_platano.tres`. Arte temporal en `assets/sprites/temporal/platano.png` (mismo nombre que el definitivo) y los íconos en `iconos_nuevos.png` (cuadros 0 y 1) hasta que el artista los pase a `iconos.png`. El colino ya está en la tienda desde el día 1 |
| Quién la tiene | artista (sprites), gameplay (dibujo de 32x48 y separación) |

## Para qué sirve

Es la mata que se siembra una vez y da toda la vida. En una finca de tierra templada
no falta el platanal detrás de la casa, y en la cocina de la abuela el plátano va en
el sancocho, en patacones y en el desayuno. En el juego es la inversión a largo plazo:
tarda dos semanas en dar el primer racimo, pero después da cada 7 días sin volver a
comprar semilla.

**Variedad:** dominico hartón, el plátano de tierra templada (los 1.000 a 2.000 m
donde está la finca). La papa es de tierra fría y aun así está; el plátano encaja
mejor que ella en La Esperanza.

**Cuándo aparece:** la abuela le regala a Diana **2 colinos** de "la mata de su papá"
cuando vuelve a la casa azul después de sembrar la primera cosecha (Acto 1, paso 1).
Desde ese día Aurelio vende colinos.

## Números

| Dato | Valor | Cuenta o razón |
| --- | --- | --- |
| Días a la primera cosecha | 14 | Media temporada: si se siembra la primera semana, da 3 racimos en la Fase 1 |
| Rebrota cada | 7 | Lo pide la hoja de ruta (`docs/diseno.md`) |
| Cosecha | 4 plátanos | Un racimo de juego. Comprimido: un racimo real tiene 30 a 60 dedos y tarda casi un año. **Para validar con Diana** |
| Precio de venta del plátano | 25 Dz | 4 × 25 = 100 por racimo |
| Colino de plátano: compra / venta | 60 / 20 Dz | Se paga con el primer racimo. La prueba de la tienda pide venta < compra: 20 < 60 |
| Riego | como los demás: crece un día por cada noche con la tierra regada | Sin regla nueva para la Fase 1 |
| Energía | sembrar 0, regar 1, cosechar 0, tumbar con hacha 2 por golpe o con machete 1 | Igual que lo demás |
| Separación | no se siembra en las 8 casillas alrededor de otro plátano | La mata ocupa 32 px de ancho; en la vida real van a 3 m o más. Otros cultivos sí pueden ir al lado (sombrío) |
| Suelo | −4 de fertilidad por racimo | Ver [suelo vivo](suelo_vivo.md). No aplica la regla de "repetir cultivo": es la misma mata |
| Tumbarla | hacha, 2 golpes; machete, 1 golpe | Devuelve 1 colino (el hijo de la mata), para cambiarla de sitio |

**Cuánto gana Diana** (ver [economía](../economia.md)): 100 / 7 = **14,3 Dz por casilla
al día** una vez en producción, el mejor cultivo por punto de energía. En la primera
temporada son 3 racimos (días 14, 21 y 28): (300 − 60) / 28 = **8,6 por día**, menos que
la fresa (10,7) y que la papa (10). Así no vuelve inútil a nada: gana el que lo
siembra temprano y lo cuida.

Las etapas con 5 cuadros y `CultivoData.etapa_para()`:

| Días regados | Etapa | Se ve |
| --- | --- | --- |
| 0 a 3 | 0 | colino: tallito con dos hojas enrolladas |
| 4 a 6 | 1 | mata joven, hasta la cintura de Diana |
| 7 a 10 | 2 | mata grande sin fruto (aquí vuelve después de cada cosecha: 14 − 7 = 7) |
| 11 a 13 | 3 | con la bellota morada colgando |
| 14 | 4 | racimo verde listo |

## Para el artista

- **Hoja nueva** `assets/sprites/temporal/platano.png`: 5 cuadros de **32x48** en una
  fila (160x48). El pie de la mata va centrado abajo: los 16 px del medio caen sobre su
  casilla y las hojas salen 8 px a cada lado y 32 px hacia arriba.
- **Colores de la paleta** (`herramientas/arte_temporal.py`):
  - Hojas: `PASTO_OSC`, `PASTO`, `PASTO_CLA` y `PASTO_BRILLO` en las puntas; las hojas
    viejas, rotas en tiras, con `GUADUA_OSC` en el borde.
  - Pseudotallo: `PASTO_OSC` con vetas de `MADERA_OSC` y base de `ARADA_OSC`.
  - Bellota: color nuevo **`BELLOTA = (122, 42, 72)`** con brillo `TEJA_OSC`.
    Agregarlo a la paleta con ese nombre.
  - Racimo y plátano: `GUADUA_CLA`, `GUADUA` y `GUADUA_OSC` (verde amarillento).
  - Contorno `CONTORNO`, luz desde arriba a la izquierda.
- **Íconos de 16x16** en `iconos.png`: plátano (dos dedos verdes cruzados) y colino
  (hijuelo con raíz y terrón de `ARADA`).
- **Animaciones:**
  - Vaivén de hojas en las etapas 2, 3 y 4: **2 cuadros** por etapa, 0,6 s cada uno,
    desfasados por casilla para que el platanal no se mueva al tiempo. Opcional en la
    primera entrega: se puede hacer con un tween de inclinación de 1 px.
  - Cosecha: sacudida de la mata (tween, menos de 0,3 s) y 2 o 3 partículas de hoja.
- **Sonido:** `machete.wav`, un corte seco con silbido, de 0,25 s, al cosechar y al
  tumbar.

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Perenne que rebrota cada 7 días | **Sí:** `CultivoData.rebrota_cada = 7`, igual que el pasto y la fresa |
| Semilla que apunta al cultivo, producto con precio | **Sí**, solo `.tres` |
| Dibujo de 32x48 | **No.** `campo.gd` recorta cuadros fijos de 16x32 (`Rect2(etapa * 16, fila * 32, 16, 32)`). Propuesta: `CultivoData.tamano_cuadro: Vector2i = Vector2i(16, 32)`; el plátano usa `Vector2i(32, 48)` con su propia hoja y `fila_en_hoja = 0`. El sprite se centra en la casilla y se apoya abajo; que el `Campo` ordene por y para que Diana pase por delante y por detrás |
| No sembrar al lado de otro plátano | **No.** Propuesta: `CultivoData.separacion: int = 0` (casillas libres de su mismo cultivo alrededor). `sembrar()` devuelve `false` y avisa "El plátano necesita su espacio" |
| Tumbarlo con el hacha y recibir el colino | **No.** Hoy el hacha no hace nada sobre una casilla sembrada. Golpes en `FincaSim.golpear()` como las rocas |
| Que tape a Diana | No debe tener colisión: se camina entre las matas |

Datos que hay que crear cuando exista el dibujo: `data/crops/platano.tres`,
`data/items/platano.tres` (producto, venta 25), `data/items/colino_platano.tres`
(semilla, venta 20, compra 60). El colino con `precio_compra` aparece solo en la
tienda; por eso **no lo dejé creado**: saldría a la venta antes de poder dibujarse.

El regalo de la abuela va por el efecto de diálogo `da_objeto` (`Gente.aplicar_efectos`),
no en `Partida.REGALO_DE_LA_ABUELA`, para no cambiar el comienzo de la partida. Ya
acepta la cantidad (`{"da_objeto": "colino_platano", "cantidad": 2}`) y
`revisar_dialogos.py` la conoce (06/12/2026).

Pruebas: que rebrote a los 7 días, que no se siembre al lado de otro plátano y que el
hacha devuelva el colino.

## Para el guionista

- ~~**Abuela Inés** regala los colinos~~ **escrita:** escena `ines_colinos` en
  `data/dialogos/ines.json`. Sale en la casa azul la primera visita después de que la
  abuela encarga la cerca (no hay bandera de "primera siembra"; si gameplay la crea, se
  cambia la condición). Da `{"da_objeto": "colino_platano", "cantidad": 2}` y pone la
  bandera **`colinos_regalados`**: es la que debe pedir el colino de la tienda
  (`ItemData.requiere_bandera`) para que Aurelio lo venda "desde ese día".
- **Don Aurelio** vende colinos y presume: "Hartón del bueno, no esa cosa de la ciudad".
- **Rosalba** puede pedir plátano para unos patacones (encargo) y Yeison lo lleva a
  Vega Caliente "donde sí sabe a plátano".
- Hoy ningún vecino tiene `platano` en sus gustos (`data/personajes/personajes.json`).
  Sugerencia: a Julián y a Yeison les gusta.
