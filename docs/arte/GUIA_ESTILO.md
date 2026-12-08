# Guía de estilo de GranjaViva

La referencia para dibujar, animar y hacer sonar el juego. Si algo de aquí choca
con lo que ya está en el juego, se corrige la guía o el arte, pero no se dejan
distintos. La dirección visual está en [maqueta-v2.png](maqueta-v2.png).

## Lo básico

| Qué | Regla |
| --- | --- |
| Pantalla | 640 x 360, escalado entero (`stretch/scale_mode = integer`), filtro *nearest* |
| Casilla | 16 x 16 px |
| Personajes | 16 x 24 px (Diana y los 13 vecinos), los pies en el borde de abajo |
| Contorno | 1 px de `CONTORNO` (#2a1d14) alrededor de todo lo que no es suelo; las plantas usan `CONTORNO_PLANTA` (#1e3a1a) |
| Luz | Desde arriba a la izquierda: lo claro (`_CLA`) arriba-izquierda, lo oscuro (`_OSC`) abajo-derecha |
| Sombras | Sombra en el suelo como elipse semitransparente `SOMBRA_SUELO` `(20, 42, 46, 100)`, fresca y azulada. Los árboles la traen dibujada; personas, animales, objetos y edificios llevan un nodo `Sombra` (`Sprite2D` con `sombras/*.png`) como primer hijo, para que quede debajo |
| Follaje | Las copas se pintan con `copa_frondosa()`: matas de hojas con su propia luz y una sombra honda verde azulada entre mata y mata; el borde con `contorno_tenido()` (contorno oscuro con algo del verde de adentro) |
| Colores | Solo los de la paleta. Uno nuevo se agrega en `arte_temporal.py` con nombre en español y se anota aquí |
| Estilo | Andes colombianos: guadua, teja de barro, bahareque, ruana, sombrero aguadeño, Blanco Orejinegro, gallina criolla. No se copian sprites, paletas ni poses de otros juegos |
| Origen | Todo se dibuja con Python + Pillow desde `herramientas/`, con `random.Random(semilla)`: correr un script dos veces da los mismos PNG |

Cada color tiene tres tonos: base, `_OSC` (sombra) y `_CLA` (luz). Un objeto
pequeño usa uno o dos tonos más el contorno; uno grande, los tres.

### Revisar lo que se dibuja

Escalar el PNG x6 con `Image.NEAREST` a una carpeta de `mktemp -d` y mirarlo
antes de darlo por bueno. Se revisa: que el contorno cierre, que la luz venga de
arriba a la izquierda y que en movimiento no "tiemble" (los pies no se corren).

## Paleta

Está en `herramientas/arte_temporal.py`; `arte_mundo.py` y `arte_objetos.py` (lo de
las fichas de diseño) la importan; `arte_mundo.py` agrega la suya.

**La curva viva (ronda 3).** Todo píxel que se pinta con `Lienzo.p()` pasa por
`vivo()`: sube un poco el contraste y la saturación (mucho menos en blancos, grises,
contorno, tierras y maderas) y le da temperatura a cada rampa: en los verdes lo claro
se va al amarillo (sol de páramo) y lo oscuro al azul (sombra fresca); en tierras,
tejas y maderas lo claro se dora y lo oscuro se enrojece; el agua clara tira a
turquesa. Por eso los valores RGB del código son la *base* y los hex de estas tablas
son los que se ven en el juego (los que hay que usar en Godot, por ejemplo en
`efectos.gd`). Para sacar el color final de uno nuevo:
`python3 -c "import sys; sys.path.insert(0, 'herramientas'); import arte_temporal as a; print(a.vivo((r, g, b)))"`.

### Base (arte_temporal.py)

| Nombre | Hex | Para qué |
| --- | --- | --- |
| `CONTORNO` | #21140e | Contorno de todo |
| `PASTO_SOMBRA` | #23624c | Matas hondas, sombra fresca bajo lo alto |
| `PASTO` / `_OSC` / `_CLA` / `_BRILLO` | #62aa2d / #35803a / #9ac931 / #dfe450 | Suelo de pasto, matas |
| `TIERRA` / `_OSC` / `_CLA` | #c09155 / #996740 / #dbb873 | Camino de tierra, polvo al caminar |
| `ARADA` / `_OSC` / `_CLA` | #6c402c / #4d2b20 / #895738 | Tierra arada, terrones al arar |
| `MOJADA` / `_OSC` / `_CLA` | #422520 / #2c1918 / #5d382f | Tierra regada |
| `AGUA` / `_OSC` / `_CLA` | #2784ce / #1955a6 / #5ec4eb | Agua, gotas de la regadera |
| `ESPUMA` | #e4f9fd | Espuma, brillo de las gotas |
| `ORILLA` | #7c5832 | Borde de agua |
| `BLANCO` / `BLANCO_SOMBRA` | #f6f3e5 / #dbd3c0 | Paredes encaladas, chispas claras |
| `TEJA` / `_OSC` / `_CLA` | #c54323 / #8d251b / #e66f36 | Techos de barro, bebedero |
| `MADERA` / `_OSC` / `_CLA` | #90542b / #653420 / #b67839 | Madera, cabos de herramientas, astillas |
| `VERDE_PUERTA` / `_OSC` | #268a68 / #186255 | Zócalos, postigos |
| `AZUL_PUERTA` / `_OSC` | #246ac0 / #184493 | Puertas |
| `VIDRIO` / `VIDRIO_BRILLO` | #2b3753 / #77a5c5 | Ventanas |
| `GUADUA` / `_OSC` / `_NUDO` / `_CLA` | #cfc861 / #9b8d3c / #77672c / #e9e68c | Guadua, paja |
| `ROJO` | #e82621 | Ruana de Diana, flores |
| `ROSADO` | #fd6d9c | Flores |
| `AMARILLO` | #ffe33e | Rayas de la ruana, maíz, brillos de cosecha |
| `LILA` | #af76eb | Flor de papa |
| `NARANJA` | #ff941b | Naranjas, chispas del pico |
| `PARED_INT` / `_OSC` | #dcc899 / #c3ac7b | Paredes por dentro |
| `PAPA` / `_OSC` / `_CLA` | #caa965 / #a47c47 / #e5ca8a | Papa |
| `FRESA` / `_OSC` / `_CLA` | #ea212b / #b21120 / #ff6060 | Fresa |
| `HUEVO` / `_OSC` / `_CLA` | #f1e8cd / #d2c198 / #fdfcf5 | Huevos |
| `CRESTA` / `PICO` | #eb1919 / #fbcf35 | Cresta y pico/patas de la gallina |
| `VACA` / `_OSC` / `_CLA` | #f2f0e6 / #cbc5b7 / #ffffff | Pelo blanco de la Blanco Orejinegro |
| `VACA_NEGRO` / `VACA_HOCICO` | #201d1f / #3a3537 | Orejas, borla de la cola, hocico |
| `CUERNO` / `PEZUNA` / `UBRE` | #e4dcb6 / #2d2522 / #e8b2a4 | Vaca |
| `HOJA` / `_OSC` / `_CLA` | #5eaa33 / #337e23 / #a7d451 | Cultivos, hojas al arrancar maleza |
| `CONTORNO_PLANTA` | #123415 | Contorno de los cultivos |
| `BELLOTA` | #7e1f42 | La flor morada del plátano (brillo `TEJA_OSC`) |
| `CREMA` | #efe2c3 | Las hojas de la libreta y la tienda (en `arte_objetos.py`; la cuadrícula y el café son mezclas suaves de `BLANCO_SOMBRA` y `MADERA_CLA` sobre él) |

Diana usa además su paleta propia (`PALETA_DIANA`): sombrero `(232, 220, 176)` y
`(200, 186, 140)`, pelo `(70, 42, 28)`, piel `(224, 168, 120)` y `(192, 132, 88)`,
ruana `(178, 64, 46)` / `(140, 46, 34)` con rayas `AMARILLO`, pantalón
`(61, 90, 138)` / `(46, 68, 108)` y botas `(110, 70, 40)`. El metal de las
herramientas es `(170, 176, 184)`, sombra `(140, 146, 156)` y filo `(220, 224, 230)`.

### Del mundo (arte_mundo.py)

`PIEDRA` #979389 (`_OSC` #6e6a62, `_CLA` #bcb8ac), `LOSA` #c9bea4 / #ab9d81,
`ARCILLA` #b66739 / #944b29, `AZUL_CASA` #4295e7 / #2d69bd, `AMARILLO_CASA`
#fbdb5e / #ddae3f, `SALMON` #f6996b / #d4704f, `VERDE_CASA` #84c969 / #4e9e52,
`BAHAREQUE` #d4be8d / #b49b6e, `MORA` #5b1442 / #9f256e, `UCHUVA` #ffb924,
`CAPACHO` #dcd08e, `GUAYABA` #e5de55 / `GUAYABA_ROSA` #fb8989, `TOMATE_ARBOL`
#e0431e, `DURAZNO` #ffb15c / `DURAZNO_ROJO` #ec5f40, `NEGRO_SUAVE` #222229.
Ojo: `arte_mundo.py` tiene su propio `HOJA` (#318c34, con `_OSC` #1b5d4d verde azulado y `_CLA` #82bb34 verde amarillo), más oscuro que el de los
cultivos; es el de los árboles del mundo.

## Hojas de sprites

Todas en `granja-viva/assets/sprites/temporal/` salvo que se diga otra cosa.
"Columna" es el cuadro de animación y "fila" la variante o dirección.

| Hoja | Tamaño del cuadro | Distribución | La genera | La usa |
| --- | --- | --- | --- | --- |
| `diana.png` | 16x24 | 6 columnas (quieta, paso A, quieta, paso B, respira, parpadeo) x 3 filas (abajo, arriba, lado). En los pasos las manos asoman por delante o por detrás de la ruana | `arte_temporal.py` `diana()` | `diana_frames.tres` (lo arma `importar_arte_temporal.gd`) y el retrato del diálogo |
| `diana_herida.png` | 32x32 | 7 columnas: 0-2 herida (se encoge con chispitas de dolor, se dobla, se repone), 3-6 desmayo (se tambalea, de rodillas, se va de lado, tendida con el sombrero al lado). Diana como en `diana_acciones.png` | `diana_herida()` | `diana_frames.tres`: `herida` y `desmayo` (y las mismas con `_abajo`, `_arriba`, `_lado`), sin bucle |
| `diana_acciones.png` | 32x32 | 4 columnas (cuadros) x 15 filas: de a tres (abajo, arriba, lado) para azadón, hacha, pico, regar y agacharse (3 cuadros). Diana va en x 8-23 con los pies en y 27, igual que en `diana.png` centrada | `diana_acciones()` | `diana_frames.tres`: animaciones `<accion>_<lado>` |
| `personajes/<id>.png` | 16x24 | Igual que Diana (6 columnas) | `arte_personajes.py` | `scenes/personajes/`; `vecino_respira.gd` pasa por las columnas 0, 4 y 5 |
| `gallinas.png` | 16x16 | 6 columnas (quieta, paso, picotea, paso con patas juntas, picotea a medio bajar, echada dormida) x 3 filas (colorada, negra, blanca) | `gallinas()` (`POSES_GALLINA`) | `scenes/animals/gallina.tscn` (`hframes=6`, `vframes=3`) |
| `vaca.png` | 32x32 | 10 columnas: quieta, paso, come pasto, paso (otra pata), quieta con la cola al lado, come mascando, echada, echada rumiando, come en el pesebre, come en el pesebre mascando | `vaca()` (`POSES_VACA`) | `scenes/animals/vaca.tscn` (`hframes=10`) |
| `comedero.png`, `bebedero.png` | 16x16 | 2 columnas (vacío, lleno) | `comedero()`, `bebedero()` | `scenes/world/objetos/` |
| `ternera.png` | 32x32 | Aurora, la ternera blanco orejinegro: los mismos 10 cuadros que `vaca.png`, más chica y sin cuernos. Su retrato: `retratos/aurora.png` | `arte_vida.py` `ternera()` | `corral_animales.gd` (por conectar) |
| `pesebre.png` | 32x16 | 2 columnas (vacío, con pasto) | `pesebre()` | `pesebre.tscn` |
| `cultivos.png` | 16x32 | 5 columnas (semilla y 4 etapas) x 5 filas (fríjol, maíz, pasto de corte, papa, fresa) | `cultivos()` | `CultivoData.etapas` y `fila_en_hoja` |
| `iconos.png` | 16x16 | 8 x 5: las filas 0 a 2 en el docstring de `iconos()`, las 3 y 4 en `ICONOS_NUEVOS` de `arte_objetos.py`. Ronda 3: ahumador en (5, 4) = `Rect2(80, 64, 16, 16)` y miel en (6, 4) = `Rect2(96, 64, 16, 16)`. Ronda 4: machete en (7, 4) = `Rect2(112, 64, 16, 16)`; la fila 4 queda llena | `iconos()` | `data/items/*.tres` |
| `leche.png` | 16x16 | 3 columnas (corriente, buena, excelente) | `iconos_leche()` | ítems de leche |
| `huevo.png`, `cerca_rota.png`, `cursor.png` | 16x16 | 1 cuadro | `arte_temporal.py` | objetos del mundo |
| `cama.png`, `letrero.png`, `cajon_envio.png`, `matera.png`, `porton_*.png` | 16x24 | 1 cuadro, base abajo | `arte_temporal.py` | objetos |
| `arbol_*.png` | 32x48 | 1 cuadro, tronco abajo al centro | `arbol()` | `arbol.tscn` |
| `casa_abuela.png` | 112x96 | 1 cuadro | `casa_abuela()` | finca |
| `mundo/*.png` | varios | Frutales y silvestres: 2 columnas (con fruta, sin fruta). Mariposas y abeja: 2 columnas (alas abiertas, cerradas). `cascadas.png`: 3 columnas | `arte_mundo.py` | `scenes/world/objetos/mundo/` |
| `platano.png`, `platano_vaiven.png` | 32x48 | 5 columnas (colino, joven, grande, con bellota, con racimo); el vaivén corre las hojas 1 px | `arte_objetos.py` | el cultivo `platano` |
| `pila.png`, `pila_gota.png` | 32x32 | 2 columnas (brillo del agua) y 3 columnas (gota) | `arte_objetos.py` | la pila de la finca |
| `compostera.png` | 32x32 | 3 columnas (vacía, con material, lista); `compostera_vapor.png` 2 columnas | `arte_objetos.py` | la compostera |
| `boniga.png` | 16x16 | 1 cuadro, base abajo | `arte_objetos.py` | las boñigas del corral |
| `nidal.png` | 32x16 | 2 columnas (vacío, con huevos) | `arte_objetos.py` | el nidal del gallinero |
| `comedero_tolva.png` | 16x32 | 3 columnas (vacío, a medias, lleno) | `arte_objetos.py` | `comedero.tscn` con la tolva |
| `bebedero_flotador.png` | 16x16 | 2 columnas (poca agua, lleno) | `arte_objetos.py` | `bebedero.tscn` con el flotador |
| `libreta*.png`, `retratos/*.png` | varios | Ver la libreta en [ENTREGAS_RONDA2.md](ENTREGAS_RONDA2.md) | `arte_objetos.py` | la libreta de campo |
| `lluvia_gota.png`, `lluvia_gota_lejos.png`, `lluvia_salpicadura.png` | 2x7, 1x4, 5x3 | 1 cuadro, con transparencia | `arte_objetos.py` | `scenes/world/lluvia.tscn` (tres capas de `CPUParticles2D`) |
| `radio.png` | 16x16 | 1 cuadro | `arte_objetos.py` | `radio.tscn` |
| Lo nuevo de la ronda 2 | varios | Ver [ENTREGAS_RONDA2.md](ENTREGAS_RONDA2.md) | `arte_objetos.py` | fichas de `docs/diseno/` |
| Lo nuevo de la ronda 3 | varios | Ver [ENTREGAS_RONDA3.md](ENTREGAS_RONDA3.md) | `arte_vida.py` | qué quedó conectado y qué falta |
| `tiles/temporal/finca_temporal.png` | 16x16 | Atlas 8 x 10; ver `atlas_tiles()`. Fila 6, columnas 4 a 7: tierra rica (seca, mojada) y cansada (seca, mojada). Fila 9 (ronda 3): pasto variado, se ara como el pasto: margaritas, botoncillos, trébol, piedritas, parche de sol, hojarasca, pasto alto y flores de monte | `arte_temporal.py` | `finca_temporal.tres`; la fila 9 la riegan `Mapa.variar_pasto()` de `generar_mapas.py` y `vida_escenas.py` (finca), al 13 % del pasto liso |
| `sombras/<cual>.png` | `persona` 12x5, `gallina` 10x4, `vaca` 26x6, `objeto` 16x5, `edificio` 32x8 | 1 cuadro, semitransparente | `arte_vida.py` | Nodo `Sombra` de jugador, vecino, gallina, vaca, cajón, compostera y casa de la abuela (`vida_escenas.py`) y de los objetos y edificios del mundo (`generar_mapas.py`, estirada a lo ancho) |
| `tiles/temporal/mundo_temporal.png` | 16x16 | Atlas 8 x 6; ver `atlas_mundo()` | `arte_mundo.py` | `mundo_temporal.tres` |
| `ambiente/copeton.png`, `ambiente/periquito.png`, `ambiente/luciernaga.png` | 10x9, 8x6, 5x5 | 5 columnas (quieto, picotea, salta, vuela A, vuela B); 2 (alas arriba, abajo); 2 (prendida, bajita) | `arte_vida.py` | `copetones.tscn`, `bandada_pericos.tscn`, `luciernagas.tscn` |
| `../enemigos/abeja.png`, `../enemigos/avispa.png` | 8x8 | 2 columnas (alas arriba, abajo). Miran a la derecha | `arte_vida.py` `bicho_volador()` | `data/enemigos/*.tres` (rama vida-enemigos) |
| `../enemigos/panal.png`, `../enemigos/avispero.png` | 16x16 | 1 cuadro, cuelga de una rama en la fila 0 | `colmena()` | `scenes/enemigos/panal.gd` |
| `../enemigos/culebra.png` | 32x16 | 4 columnas: se arrastra (la onda corre), lengua afuera en la 0 y la 2 | `culebra()` | `data/enemigos/culebra.tres` |
| `../enemigos/rata.png` | 16x16 | 4 columnas: 0-1 corre, 2-3 quieta olfateando | `rata()` | `data/enemigos/rata.tres` |
| `../enemigos/zorro.png` | 32x32 | 4 columnas: 0-1 trota, 2-3 quieto moviendo la cola | `zorro()` | `data/enemigos/zorro.tres` |
| `../ui/corazones.png` | 16x16 | 4 columnas: lleno, vacío, curándose (medio lleno con brillito verde), golpe (blanco y partido) | `corazones()` | `scenes/ui/corazones.gd` |
| `../ui/hud_marco.png` | 20x20, nueve partes (márgenes 6, arriba 8; el medio se repite a lo ancho) | Madera con clavos, tira de ruana roja con franja amarilla y flecos arriba, centro crema | `arte_vida.py` `hud_marco()` | `StyleBoxTexture_marco` del reloj en `hud.tscn` |
| `../ui/hud_ranura.png`, `../ui/hud_ranura_elegida.png` | 24x24, nueve partes (márgenes 5) | Madera con crema; la elegida bordeada de ruana con puntadas amarillas | `hud_ranura()` | `barra.gd`, `EstiloHud.ranura()` (mochila, tienda); si faltan, vuelve a los cuadros lisos |
| `../ui/hud_energia_fondo.png`, `../ui/hud_energia_relleno.png` | 10x16 (márgenes 3) y 10x8 (márgenes 2, arriba 1) | Canal de madera oscura; relleno verde con brillo, con 2 px vacíos a los lados y abajo para no tapar la madera | `hud_energia()` | `Energia` en `hud.tscn` |

Si cambia la distribución de una hoja, se actualizan todos los `.tres` y escenas que
la usan (buscarlos con `grep -rn nombre.png granja-viva`). Las escenas de
`scenes/world/` que salen de `generar_mapas.py` se sobrescriben al regenerar: el
arte de los mapas se cambia en el generador.

## Luz del día

`scenes/world/luz_del_dia.gd` tiñe el mundo con un `CanvasModulate`. Desde la ronda 3:
amanecer rosado (6:00), blanco de 8:00 a 15:30, hora dorada (17:00), atardecer naranja
(18:00), arrebol morado (19:00), anochecer azul (20:00) y noche (21:00 en adelante).

## Animación

| Qué | Cuadros | Velocidad | Notas |
| --- | --- | --- | --- |
| Caminar (personas) | 4 | 8 cuadros/s | El cuerpo baja 1 px en los pasos |
| Quieta (respirar y parpadear) | 0, 4, 0, 5, 0, 4 | lento: ~1,5 s arriba, ~0,7 s abajo; el parpadeo 0,15 s | Solo 1 px, que no parezca que salta. Los vecinos igual, con su propio ritmo (`vecino_respira.gd`) |
| Herida | 3 (golpe, se dobla, se repone) | 10 cuadros/s | Para cuando algo pica o muerde a Diana |
| Desmayo | 4 (tambalea, rodillas, cae, tendida) | 6 cuadros/s, se queda en el último | Para cuando se le acaban los corazones |
| Golpe con herramienta (azadón, hacha, pico) | 4 | 16 cuadros/s (0,25 s en total) | Cuadro 1 levantada (anticipación, dura más), 2 golpe (rápido), 3 apoyo con el cuerpo abajo (remate), 4 vuelve. Duraciones 1,7 / 0,6 / 1,1 / 0,6. La herramienta se ve |
| Regar | 4 | 16 cuadros/s (0,25 s) | Inclina la regadera; gotas desde el cuadro 2 |
| Agacharse (sembrar, recoger) | 3 | 12 cuadros/s (0,25 s) | Baja 2 px y la mano toca el suelo |
| Gallina caminando | 4 (paso, quieta, paso, quieta) | 8 cuadros/s | |
| Gallina picoteando | 4 (medio, abajo, abajo, medio) y una pausa de 0,2-0,6 s | 8 cuadros/s | Quieta, a veces se voltea a mirar |
| Gallina dormida | 1 | | Desde las 6:30 p. m. hasta que amanece |
| Vaca caminando | 4 (paso, quieta, paso, quieta) | 5 cuadros/s | |
| Vaca quieta, pastando, en el pesebre o echada | 2: normal y "gesto" (cola al lado o bocado) | El gesto dura 0,35 s cada 1,2-3,5 s | Se echa siempre desde las 7 p. m. y a ratos de día; va al pesebre si tiene pasto |
| Agua, bichos | 2-3 | 6-8 cuadros/s | `Animado` y `Fauna` |

### Mundo vivo (ronda 3)

Todo en `scenes/efectos/vida/` y `scenes/world/objetos/`; lo ponen `vida_escenas.py`
(escenas hechas a mano) y `generar_mapas.py` (mapas del mundo).

| Qué | Cómo | Dónde |
| --- | --- | --- |
| Cultivos y matas que se mecen | Shader `viento.gdshader` (corre filas de píxeles enteros, más arriba más; cada mata con su fase). Material `viento_mata.tres` | `Plantas` de `campo.tscn` (con `hereda_material.gd`, que pone `use_parent_material` a las matas que crea `campo.gd`); arbustos y silvestres del mundo |
| Copas que respiran | El mismo shader con `firme` alto (el tronco no se mueve) y `respira`: la copa sube y baja 1 px. `viento_arbol.tres`, `viento_ceiba.tres` | `arbol.tscn` y los árboles de `generar_mapas.py` (`VIENTO`) |
| Agua que brilla, maleza y pasto alto que se mecen | Shader `suelo_vivo.gdshader` en las capas `Suelo` y `Objetos`: reconoce el agua por el color (ondas claras que corren y chispitas) y mece las casillas de maleza (2, 6) y pasto alto (6, 9). Ojo: Godot dibuja las casillas con 1 px de relleno, por eso el paso del atlas es 18 | `finca.tscn` y todos los mapas del mundo (no los interiores) |
| Humo de la chimenea | `CPUParticles2D` `Humo` (7 cuadritos grises que suben y se desvanecen) | `casa_abuela_exterior.tscn` (la chimenea está dibujada en `casa_abuela.png`) |
| Mariposas | `Fauna` (ya existía) | `Ambiente` de la finca: amarillas en el jardín, blancas sobre el campo |
| Copetones | `copetones.gd`: picotean y dan saltitos; si Diana se acerca a menos de 40 px salen volando y vuelven al rato. `ambiente/copeton.png`, 5 cuadros de 10x9 | `Ambiente` de la finca (dos grupos) |
| Bandada de pericos | `bandada.gd`: cada 25-55 s cruza la pantalla una bandada de 3 a 6 por encima de todo. `ambiente/periquito.png`, 2 cuadros de 8x6 | `Ambiente` de la finca |
| Luciérnagas | `Fauna` de noche con `modulate` mayor que 1 (2,6) para que brillen aunque la noche oscurezca todo. `ambiente/luciernaga.png`, 2 cuadros de 5x5 | `Ambiente` de la finca (quebrada y monte) |

Nada de esto tiene colisión ni cambia la lógica; los bichos se esconden fuera de su hora.

Reglas:

- **Lo visual no cambia la lógica.** El efecto de una herramienta, una cosecha o un
  huevo pasa en el mismo momento que antes de animarlo; la animación lo acompaña.
- Si una animación frena a Diana, dura menos de 0,3 s. Las pruebas que juegan solas
  deben seguir pasando.
- Las animaciones de personas van en `SpriteFrames` (`AnimatedSprite2D`); las de
  animales y objetos simples con `hframes`/`vframes` en un `Sprite2D`.
- Los cuadros más grandes que la persona (acciones con herramienta) se centran igual
  que el cuadro de 16x24, para que los pies no salten al cambiar de animación.

### Jugo (efectos cortos)

- **Partículas:** `CPUParticles2D` (no GPU: la laptop puede ir con la gráfica integrada),
  `one_shot`, sin textura (cuadritos de 1-2 px), 4-14 partículas, vida de 0,25-0,7 s,
  colores de la paleta. Se borran solas al terminar.
- **Tweens:** `create_tween()`, de 0,1 a 0,3 s. Sacudidas de ±0,06 rad (como el árbol al
  recibir un hachazo) o saltitos de 1-3 px.
- Sin destellos de pantalla completa ni temblor de cámara fuerte: el juego es tranquilo.

Los efectos están en `scenes/efectos/efectos.gd` (`Efectos.en(nodo, &"tipo", posicion)`,
`Efectos.en_celda(mapa, celda, &"tipo")`, `Efectos.recoger(nodo, posicion)`). Hay:

| Efecto | Cuándo | Colores |
| --- | --- | --- |
| `tierra` | Arar y desarar con el pico | `ARADA`, `TIERRA_OSC` |
| `terrones` | Sembrar (y la mata da un saltito) | `ARADA` |
| `gotas` | Regar (la mata se sacude) | `AGUA_CLA`, `ESPUMA`, `AGUA` |
| `astillas` | Hachazo a un árbol, quitar una cerca o un portón | `MADERA_CLA`, `MADERA`, madera cortada |
| `piedra` (`polvo` + `chispas`) | Cada golpe de pico a una piedra | `PIEDRA`, `AMARILLO`, `NARANJA` |
| `polvo` | Quitar un camino de piedra | `PIEDRA` |
| `hojas` | Arrancar maleza, quitar un arbusto (`arbusto` = astillas + hojas), tumbar un árbol | `HOJA`, maleza |
| `brillo` | Cosechar, recoger un huevo o una fruta silvestre, ordeñar (con `Efectos.recoger`, que además agacha a Diana) | `AMARILLO`, blanco cálido |
| `pasos` | Al caminar, cuando un pie toca el suelo | `TIERRA_CLA`, `TIERRA` |
| `llenar` | Llenar la regadera: burbujas que suben | `AGUA_CLA`, `ESPUMA`, `AGUA` |
| `compost` | Echar compost en la tierra: granitos que caen | `ARADA_OSC`, `MOJADA_OSC`, `MOJADA_CLA` |

## Interfaz

Desde la ronda 6 (08/12/2026). Todo en `granja-viva/scenes/ui/`; los colores, marcos y
botones salen de `EstiloHud` (`estilo_hud.gd`) para que las ventanas se vean como el reloj.

**Dónde va cada cosa en los 640x360** (la prueba `test_interfaz.gd` revisa que no se encimen):

| Zona | Qué | Medidas |
| --- | --- | --- |
| Arriba a la izquierda | Panel `Estado`: los corazones y, debajo, el rayo, la barra de energía horizontal y el número | (4, 4), 106x42 |
| Arriba a la derecha | `Reloj`: clima y fecha; la hora en grande (letra 20) con el día de la semana; el durazno y la plata en verde | (506, 4), 130x58 |
| Debajo del reloj | **Libre** para el panel de objetivos | x 502-636, y 66-176 |
| Abajo al centro | La barra: 5 ranuras de 30x30 (4 px entre ellas) y el botón de la bolsa (22x30) | (224, 322), 192x33 |
| Encima de la barra | Los avisos en fila (letra blanca con contorno; si es largo, dos renglones hacia arriba) | x 180-460, y 306-318 |
| Abajo a la izquierda | La tira "H Controles"; con H o F1, el panel de controles encima | tira 50x14; panel 161x143 |
| Sobre lo que está cerca | El indicador de acción: plaquita oscura con la tecla en un cuadrito crema | una sola a la vez |
| Al centro | Las ventanas (mochila 428x238, tienda 402x313), con el juego en pausa | |

**Reglas:**

- **Marcos:** las ventanas usan `EstiloHud.marco()` (el `hud_marco.png` del reloj: madera, ruana arriba, centro crema). Lo de adentro (ranuras, ícono grande, plata) usa `hud_ranura.png`; lo elegido, `hud_ranura_elegida.png` (ruana con puntadas).
- **Colores de letra:** tinta `#3d2614` sobre crema; títulos en madera `#6b4526`; precios y lo que sale bien en verde `#336628`; lo que no se puede en `TEJA_OSC` `#8d251b`; sobre el mundo, blanco con contorno `#291c14` de 3 px. El número de la ranura elegida, en `AMARILLO`.
- **Letra:** Jersey 10 a tamaño 10 (la hora a 20). La fuente no trae flechas ni corazones: se escriben con palabras ("Flechas", "1 corazón").
- **Iconitos del HUD** (`IconoPixel`): el durazno de la plata, el rayo de la energía y la bolsa de la mochila, dibujados píxel a píxel con la paleta. Si el artista los dibuja, se cambian por su textura.
- **Teclas a la vista:** cada ranura lleva su número; las pestañas de la tienda dicen Q y E; la tira de abajo recuerda H. Lo que se puede hacer con el ratón también se puede con el teclado.
- **Un solo aviso de acción:** los objetos del mundo no muestran carteles propios; su `Label` `Aviso` lo muestra el indicador del HUD (ver `docs/API_SISTEMAS.md`).
- **Botones:** crema con borde de madera; la acción principal (comprar, vender) en ruana con letra blanca. Apagado, dice por qué al lado.
- **Movimiento:** las ventanas aparecen en 0,12 s (se aclaran y crecen del 96 al 100 %, `EstiloHud.aparecer`). Nada de rebotes largos.
- **Sonido:** los botones suenan con `pasar_pagina` (`EstiloHud.clic`); abrir y cerrar la mochila y la tienda con `mochila_abrir` y `mochila_cerrar`.

## Sonido

- Efectos `.wav` cortos generados por código con `herramientas/sonidos.py` (solo
  librería estándar: `wave`, `struct`, `math`, `random`), en `granja-viva/assets/audio/`.
- Formato: mono, 16 bits, 22 050 Hz. Duración de 0,05 a 0,6 s (el mugido y el dormir
  pueden llegar a 1,2 s).
- Volumen moderado: pico en -6 dBFS como máximo. Envolvente con ataque de 3-10 ms y
  caída suave: nada de chasquidos al empezar ni al terminar.
- Se tocan con el autoload `Sonido` (`autoload/sonido.gd`): `Sonido.tocar(&"azadon")`,
  o `Sonido.tocar_en(&"cacareo", posicion)` para lo que sale de un punto del mundo (se
  oye más pasito lejos de Diana y nada a más de 260 px). Cada vez cambia un poco el tono
  (±6 %) para que no canse oírlo, y el mismo sonido no se repite antes de 0,04 s.
- Sin ventana (`--headless`, las pruebas) `Sonido` hace todo menos sonar.
- Un sonido nuevo: una función en `sonidos.py`, su nombre en `SONIDOS`, correr el script
  y `godot --headless --path . --import`, y anotarlo en esta tabla.

| Sonido | Cuándo suena | Dónde se llama |
| --- | --- | --- |
| `pasos` | Cada vez que un pie toca el suelo (muy bajito) | `jugador.gd` |
| `azadon`, `hacha`, `pico`, `regar` | Al usar la herramienta | `jugador.gd` |
| `sembrar` | Al usar una semilla o algo para construir | `jugador.gd` |
| `cosechar` | Cosechar, recoger un huevo o una fruta silvestre, ordeñar | `Efectos.recoger()` |
| `cacareo` | Al hablarle a una gallina y, de día, cada 15-45 s | `gallina.gd` |
| `mugido` | Al hablarle a Lucero o al ordeñarla y, de día, cada 30-80 s | `vaca.gd` |
| `monedas` | Cada vez que cambia la plata (comprar, vender, el cajón) | `Sonido` (señal `Partida.dinero_cambiado`) |
| `mochila_abrir`, `mochila_cerrar` | Abrir y cerrar la mochila, el cajón o la tienda | `mochila.gd`, `tienda.gd` |
| `dialogo` | Cada 4 letras mientras se escribe un diálogo | `dialogo.gd` |
| `puerta` | Al cambiar de mapa | `Sonido` (señal `EventBus.cambio_de_mapa_pedido`) |
| `dormir` | Al terminar el día | `Sonido` (señal `TimeManager.dia_terminado`) |
| `machete` | Cada golpe al tumbar el plátano y cada uso del machete | `campo.gd`, `jugador.gd` (`SONIDO_HERRAMIENTA`) |
| `llenar_regadera`, `regadera_vacia` | Llenar la regadera; querer regar sin agua | por conectar |
| `echar_compost` | Echar compost en una casilla | por conectar |
| `voltear_compost`, `recoger_boniga` | Voltear la compostera; recoger una boñiga | por conectar |
| `chapoteo` | Al fabricar la cuajada | por conectar |
| `abrir_libreta`, `pasar_pagina`, `lapiz` | Abrir o cerrar la libreta; pasar página (y el clic de los botones de las ventanas); abrir una nota nueva | `EstiloHud.clic()`; lo demás por conectar |
| `grano`, `cacareo_huevo`, `recoger_huevos`, `chorrito` | Llenar un comedero; la gallina que puso; recoger del nidal; el flotador llenando | por conectar |
| `golpe_diana`, `picadura` | A Diana le pegan; la pica una abeja o una avispa | ronda 3, por conectar (enemigos) |
| `zumbido` | En bucle (0,5 s, `loop_mode` adelante en su `.import`) cerca de un enjambre | ronda 3, por conectar |
| `culebra`, `rata`, `zorro` | El siseo, el chillido y el ladrido de cada bicho | ronda 3, por conectar |
| `desmayo`, `curar_corazon` | Se acaban los corazones; se llena uno | ronda 3, por conectar |
| `humo` | Usar el ahumador | ronda 3, por conectar |
- Nada de música ni sonidos descargados.

### Música

- Se sintetiza con `herramientas/musica.py` (solo librería estándar, determinista) en
  `granja-viva/assets/audio/musica/`. Instrumentos andinos y de cuerda: el tiple y la
  guitarra son cuerdas pulsadas (Karplus-Strong) y la flauta un seno con vibrato y
  soplo. Ritmos de aquí (pasillo, bambuco), melodías propias: no se copian canciones.
- Va en bucle: la cola que sobra se suma al principio y el `.import` lleva
  `edit/loop_mode=2`. Pico en -7 dBFS y en el juego a -14 dB, por debajo de los efectos.
- `finca_dia`: pasillo lento en mi menor, 16 compases de 3/4 a 88 por minuto (32,7 s).
  Suena al aire libre; `Sonido` la funde al entrar y salir de los techos.
