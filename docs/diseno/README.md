# Fichas de diseño

Aquí está **qué es** cada cosa nueva del juego y **cuánto** vale, cuesta o tarda. Las
lee quien la programa, quien la dibuja y quien escribe los diálogos, para que todos
trabajen sobre lo mismo. Si una ficha choca con [Historia y mundo](../historia.md),
manda la historia.

Cada ficha tiene: para qué sirve y cuándo aparece, los números con su cuenta, una
sección para el artista, otra para el programador (con lo que el código de hoy ya
soporta) y otra para el guionista. Lo que no sale de los documentos va marcado **"para
validar con Diana"**.

**Estados:** idea · definida · en código · dibujada.

## Índice

| Ficha | Fase | Estado | Quién la tiene ahora |
| --- | --- | --- | --- |
| [Economía de la Fase 1](economia.md): precios, ganancia por actividad, cajón frente a tienda | 1 | en código (cajón al 80 %, precios nuevos y desgranar) | gameplay |
| [Plátano](cultivos/platano.md) | 1 | **en código**, dibujada (falta conectar el arte) | gameplay |
| [Suelo vivo](cultivos/suelo_vivo.md): fertilidad por casilla | 1 | **en código**, dibujada y conectada (07/12/2026) | — |
| [Regadera con capacidad y regadera de zinc](objetos/regadera.md) | 1 | **en código**, dibujada y conectada (barra de agua e ícono de vacía, 07/12/2026) | — |
| [La pila de la abuela](instalaciones/pila.md) | 1 | **en código**, dibujada y conectada (brillo y gota, 07/12/2026) | — |
| [Compostera, compost y boñiga](instalaciones/compostera.md) | 1 | **en código**, dibujada (la receta llega con la tierra cansada o 3 boñigas, 07/12/2026) | — |
| [Nidal](mejoras/nidal.md) | 1 | **en código**, dibujada y conectada (07/12/2026) | — |
| [Comedero de tolva](mejoras/comedero_tolva.md) (con `MejoraData`) | 1 | **en código**, dibujada y conectada (07/12/2026) | — |
| [Bebedero con flotador](mejoras/bebedero_flotador.md) | 1 | **en código**, dibujada y conectada (falta la manguera, 07/12/2026) | mapas |
| [Cuajada y cuajo](objetos/cuajada.md) (queso campesino al final, Fase 2) | 1 | **en código**, dibujada | — |
| [Libreta de campo](objetos/libreta_de_campo.md) | 1 | **en código**, dibujada y conectada (07/12/2026) | — |
| Queso campesino con la prensa de Ruperta | 2 | idea (al final de la ficha de la cuajada) | — |
| [Vida y enemigos](vida_y_enemigos.md): corazones, desmayo, panales, ahumador, miel, culebra, ratas y zorro | 1 | **en código** (arte temporal) | gameplay, artista |
| [Encargos y Tablero de la Junta](encargos_y_junta.md): pedidos de los vecinos, proyectos de la vereda que abren el bosque y el páramo, y el panel de objetivos | 1 | **en código** (arte temporal) | gameplay |

**Nota (06/12/2026):** ya están en `data/` los `.tres` de las mejoras y de la cuajada; los íconos apuntan a la fila 4 de `iconos.png` del artista.

**No hay `.tres` nuevos.** Todo lo de estas fichas necesita código nuevo antes de
funcionar, o aparecería solo en la tienda (lo que tiene `precio_compra`). Los `.tres`
que hay que crear están listados en cada ficha, en la parte del programador.

## Lista de trabajo

En orden. Cada bloque cierra algo que se puede jugar.

### Artista

1. **Plátano:** hoja `platano.png` de 5 cuadros de 32x48; íconos de plátano y colino;
   color nuevo `BELLOTA`; vaivén de 2 cuadros (opcional); sonido `machete.wav`.
   **Dibujada** (ver [entregas](../arte/ENTREGAS_RONDA2.md)).
2. **Regadera:** íconos de regadera vacía y de zinc; barra de agua de 12x2 en la ranura;
   partículas al llenar; sonidos `llenar_regadera.wav` y `regadera_vacia.wav`.
   **Dibujada.**
3. **Pila** de 32x32 con brillo de agua (2 cuadros) y gota (3 cuadros). **Dibujada.**
4. **Tierra arada rica y cansada**, seca y mojada, con las máscaras de unión; partículas
   y sonido de echar compost. **Dibujada** (sin máscaras: la tierra arada de hoy no
   las tiene).
5. **Compostera** de 32x32 en 3 estados; íconos de compost, boñiga y compostera;
   boñiga de 16x16 para el corral; sonidos de voltear y recoger. **Dibujada.**
6. **Mejoras:** nidal de 32x16 (2 cuadros), comedero con tolva (3 cuadros), bebederos con
   flotador (2 cuadros cada uno), íconos de los tres; sonidos de grano, cacareo y
   chorrito. **Dibujada.**
7. **Cuajada y cuajo:** dos íconos de 16x16. **Dibujada** (y el chapoteo al fabricar).
8. **Libreta:** marco en 9 partes, 4 pestañas, íconos de 8x8, retratos de 16x16,
   animaciones de abrir (3 cuadros) y pasar página (4 cuadros); sonidos de abrir, página
   y lápiz. **Dibujada.**

### Gameplay

Bloques 1 a 4 en código (rama `ronda2/gameplay-a`, 06/12/2026).

1. **Regadera con capacidad:** `ItemData.capacidad_agua`, el agua de la regadera en
   `Partida`, llenar en las casillas con custom data `agua` y en la pila,
   `llenar_bebedero(cargas)`. Después, el `.tres` de la regadera de zinc.
2. **Plátano:** `CultivoData.tamano_cuadro` y `separacion`, el dibujo de 32x48 en
   `campo.gd`, tumbarlo con el hacha y los tres `.tres`.
3. **Suelo vivo:** `fertilidad` y `ultimo_cultivo` en cada parcela, `efecto_suelo` en
   cada cultivo, la cosecha según la banda y usar el compost.
4. **Compostera y boñiga:** `CompostaSim`, la escena de 2 casillas, las boñigas del
   corral y los `.tres` de compost, boñiga y la receta.
5. ~~**Mejoras de animales:** `MejoraData`, `InstalacionSim.mejoras`, y los efectos de
   nidal, flotador y tolva.~~ Hecho el 06/12/2026. Los sprites del nidal, la tolva y
   el flotador se ven desde el 07/12/2026.
6. ~~**Cuajada:** `RecetaData.requiere_bandera` e `ItemData.requiere_bandera`, las tres
   recetas y el cuajo en la tienda.~~ Hecho el 06/12/2026.

### Funcionalidades

1. ~~**Cajón de envío**: pagar el 80 % y decirlo en la ventana del cajón ("La chiva de
   Yeison paga el 80 %").~~ Hecho por gameplay el 06/12/2026.
2. **Guardado** de todo lo nuevo: agua de la regadera, fertilidad, composteras,
   boñigas, mejoras y registros. Con valores por defecto para cargar partidas viejas.
3. ~~**Registro por noche** de cada animal (28 noches) y **la libreta**: pantalla,
   acción `libreta` en la tecla L, pausa del reloj.~~ Hecho (06/12/2026); con el arte
   del artista desde el 07/12/2026. ~~Falta la fertilidad en el mapa de la huerta.~~ Hecha (07/12/2026).
4. ~~**Regalos descubiertos** en `RelacionesSim`, para la página de vecinos.~~ Hecho.
5. ~~**Pesca**: energía por lance y límite de peces por pozo (ver
   [economía](economia.md#problemas-que-encontré-para-decidir)).~~ Hecho por gameplay
   el 06/12/2026.

### Guionistas

1. ~~Escena de Inés que regala los 2 colinos (necesita `da_objeto` con cantidad).~~ Hecha: `ines_colinos`; el revisor ya acepta `cantidad` y el juego la da.
2. ~~Escena `ruperta_cuajada` (pone la bandera `receta_cuajada`, +4 de cariño).~~ Hecha.
3. ~~Líneas de Aurelio para vender colino, regadera de zinc, tolva, flotador y cuajo, y
   de Inés para la rotación y la compostera.~~ Hechas (ver "En el juego" en sus fichas).
4. ~~Las notas de la abuela para la libreta (6 a 8, cortas).~~ Hechas: 8 en `data/libreta/notas_abuela.json`.
5. ~~Alinear los gustos de `personajes.json` con los ids de los objetos (`huevos` →
   `huevo`, `leche` → las tres calidades, `abono_o_compost` → `compost`) y sumar
   `platano` y `cuajada` donde tenga sentido.~~ Hecho por funcionalidades (06/12/2026):
   la conversión está en `herramientas/datos_personajes.py` (`VARIOS`) y el plátano y la
   cuajada se sumaron a los gustos en las fichas de `docs/personajes/`.

### Mapas

~~Poner la pila en `finca.tscn`~~ (hecho: `Granja/Pila`, casillas 25 y 26 de las filas 11 y 12), el punto del nidal en el
gallinero y la manguera hasta los bebederos.

## Preguntas para el usuario

**Respondidas el 05/12/2026** (ver "Preguntas abiertas" en `docs/PENDIENTES.md`): cajón al 80 %, pesca con energía, límite y precio más bajo, todos los precios propuestos, la regadera no se llena en el bebedero y Ruperta enseña la cuajada en la Fase 1.

1. **Cajón frente a tienda:** recomiendo que el cajón pague el 80 % (lo recoge la chiva
   de Yeison) y Aurelio entre 90 y 110 %. Ver [economía](economia.md#3-el-cajón-de-envío-frente-a-la-tienda).
2. **Pesca:** hoy da unos 420 Dz por hora de juego sin gastar energía. ¿Se le pone
   energía, límite por pozo y precios más bajos?
3. **La regadera y el bebedero:** entendí que la regadera se llena en la quebrada (y en
   una pila nueva) y llena el bebedero. ¿O el pedido era que también se pudiera sacar
   agua del bebedero?
4. **Precios que propongo cambiar:** gallina 180 y concentrado 20 (hoy se pagan en 83
   días), papa de semilla 25 y plántula de fresa 35 en la tienda (hoy no se pueden
   volver a comprar), una receta para desgranar maíz, y el encargo de Rosalba a 150 Dz
   por una docena.
5. **¿Ruperta entra en la Fase 1?** La hoja de ruta dice 3 personajes. Si no entra, la
   cuajada se puede aprender de Inés (y Ruperta se pone celosa después, como dice su
   ficha).
