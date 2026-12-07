# Suelo vivo: la fertilidad de cada casilla

| | |
| --- | --- |
| id | sistema `fertilidad` (sin objeto propio) |
| Tipo | sistema de cultivos |
| Fase | 1 (está en "Pendiente de la Fase 1") |
| Estado | en código: `CultivosSim` (fertilidad, último cultivo, cosecha por banda, compost), números en `data/suelo/suelo.tres`. Falta el dibujo de la tierra rica y cansada |
| Quién la tiene | gameplay (`CultivosSim`), funcionalidades (guardado y libreta), artista (tierra rica y cansada) |

## Para qué sirve

El diseño dice: "Sembrar lo mismo seguido gasta el suelo; rotar con leguminosas
(fríjol) lo recupera. El estiércol de los animales se composta y vuelve al suelo, así
que cultivos y animales se alimentan entre sí". Esta ficha le pone números a eso. El
jugador aprende a rotar sin leer un manual: ve la tierra pálida y la cosecha más
corta, y la abuela le dice por qué.

## Números

Todo es valor de juego, **para validar con Diana** (y con alguien de agronomía).

**Fertilidad de 0 a 100 por casilla**, en cuatro bandas que el jugador ve:

| Banda | Fertilidad | Cosecha | Se ve |
| --- | --- | --- | --- |
| Rica | 75 a 100 | × 1,25 | tierra más oscura, con brillo |
| Normal | 45 a 74 | × 1,00 | como hoy |
| Cansada | 20 a 44 | × 0,75 | tierra pálida |
| Agotada | 0 a 19 | × 0,50 | pálida y agrietada |

La cosecha se calcula como en las razas: `cantidad_cosecha × factor`; la parte entera
es segura y lo que sobra es probabilidad (2 × 1,25 = 2,5 mazorcas: 2 seguras y 50 % de
una más). Nunca baja de 1. **El tiempo de crecimiento no cambia**, así las pruebas de
días a cosecha siguen igual.

**Qué la mueve:**

| Evento | Cambio | Razón |
| --- | ---: | --- |
| Arar pasto por primera vez | empieza en 65 | Tierra que descansó años: normal, cerca de rica |
| Cosechar maíz | −15 | Cultivo exigente en nitrógeno |
| Cosechar papa | −15 | Exigente; además, en la vida real repetir papa trae gusano y gota |
| Cosechar fríjol | +10 | Leguminosa: fija nitrógeno con sus raíces |
| Cortar pasto de corte | −4 por corte | Se lleva hoja cada 5 días |
| Cosechar fresa | −3 por cosecha | Mata pequeña que da seguido |
| Cosechar plátano | −4 por racimo | Ver [plátano](platano.md) |
| Sembrar lo mismo que se cosechó la última vez en esa casilla | −10 al sembrar | Monocultivo: plagas y enfermedades del suelo. No aplica a perennes |
| Echar 1 compost | +25 | Ver [compostera](../instalaciones/compostera.md) |
| Noche con la casilla arada y vacía | +1, hasta 65 | Descanso: se recupera solo, pero no llega a rica |
| Noche de una casilla desarada (volvió a pasto) | +1, hasta 65 | Igual |

**La fertilidad se recuerda aunque se desare la casilla.** Si no, desarar y volver a
arar (4 de energía) la dejaría en 65 de una vez.

**Cómo se ve en la práctica** (empezando en 65):

| Manejo | Cosechas | Lo que pasa |
| --- | --- | --- |
| Maíz tras maíz | 65 → 50 → (−10) 40 → 25 → (−10) 15 | La segunda mazorca sale "cansada" (× 0,75) y la tercera "agotada" (× 0,5). En 42 días la casilla no sirve |
| Maíz y fríjol alternados | 65 → 50 → 60 → 45 → 55 → 40 | Baja 5 cada pareja: aguanta toda la temporada y pide compost en la siguiente |
| Fríjol tras fríjol | 65 → 75 → (−10) 65 → 75 | Se sostiene: la leguminosa compensa |
| Pasto de corte para Lucero | 5 cortes en una temporada (días 8, 13, 18, 23 y 28): 65 → 45 | Al final de la temporada pide compost. Ahí cierra el círculo: la boñiga de Lucero vuelve a su pasto |

**Cuánto vale un compost** para el jugador: en una casilla de maíz, pasar de normal a
rica son 0,5 mazorcas más (25 Dz) por ciclo; en una de pasto cansada, volver a normal
es 1 de pasto más por corte durante semanas. Compost por 6 Dz en el cajón no paga:
conviene usarlo.

## Para el artista

- **Tierra arada en dos variantes nuevas**, seca y mojada, con las mismas máscaras de
  unión que la tierra arada de hoy:
  - **Rica:** `ARADA_OSC` y `MOJADA_OSC` de base, motas de `PASTO_OSC` (raicillas) y 1 o
    2 píxeles de `ARADA_CLA` de brillo.
  - **Cansada:** `TIERRA_OSC` y `TIERRA` de base, grietas finas de `ORILLA`.
  - "Agotada" usa la de cansada con más grietas o la misma; no hace falta una tercera.
- **Efecto al echar compost:** 4 a 6 partículas de `ARADA_OSC` que caen, menos de 0,3 s.
- **Sonido:** `echar_compost.wav`, un "pff" de tierra suelta, 0,2 s.

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Fertilidad por casilla | **No.** Propuesta: `Parcela.fertilidad: int = 65` y `Parcela.ultimo_cultivo: StringName` en `CultivosSim`, más un diccionario de fertilidad de casillas desaradas (en `CultivosSim` o `FincaSim`) |
| Cuánto gasta cada cultivo | **No.** Propuesta: `CultivoData.efecto_suelo: int` (−15 maíz, +10 fríjol, −4 pasto, −15 papa, −3 fresa, −4 plátano) |
| Cosecha según la fertilidad | **No.** Hoy `cosechar()` devuelve el `CultivoData` y quien llama da `cantidad_cosecha`. Propuesta: `cosechar(celda, azar) -> Dictionary` con `{"cultivo", "cantidad"}`, o `cantidad_de_cosecha(celda, azar)` aparte para no romper a quien ya llama. Las pruebas actuales cuentan con 65 (normal, × 1), así que no cambian |
| Echar compost | **No.** Un objeto `compost` en la mano usado sobre una casilla arada: +25, gasta 1, 0 de energía |
| Noche | **Parcial:** `nuevo_dia()` ya recorre las parcelas; se suma el +1 de las vacías |
| Guardado | `guardar()`/`cargar()` de `CultivosSim` suman `fertilidad` y `ultimo_cultivo` (con valor por defecto 65 al cargar partidas viejas) |
| Ver la fertilidad | E sobre una casilla arada vacía: "Tierra rica", "Tierra cansada: le vendría bien fríjol o compost". La libreta muestra el mapa (ver [libreta](../objetos/libreta_de_campo.md)) |

Pruebas: los cuatro casos de la tabla "Cómo se ve en la práctica"; que desarar y arar
no reinicie la fertilidad; que el compost no pase de 100.

## Para el guionista

- **Abuela Inés** enseña la rotación la primera vez que una casilla queda cansada:
  "Mija, la tierra se cansa como uno. Siémbrele fríjol, que el fríjol le devuelve lo
  que el maíz se lleva".
- **Doña Ruperta** y **Don Efraín** pueden hablar del "abono de corral" que usaban
  antes de que llegaran los químicos.
- La **Dra. Camila** o la radio pueden repetir el consejo con lenguaje técnico
  (leguminosas, nitrógeno) para el jugador que quiera el porqué.
