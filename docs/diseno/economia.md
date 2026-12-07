# Economía de la Fase 1

5 de diciembre de 2026 · diseñador

Cuánto vale cada cosa hoy, cuánto gana Diana por día con cada actividad y qué
hacer con el cajón de envío frente a la tienda de Don Aurelio. Los precios salen de
`granja-viva/data/items/*.tres` (rama `main`, commit 6de1bb2). Nada de esta página
cambia el juego: son cuentas y propuestas para que decida el usuario.

**Aplicado (06/12/2026, decisión del usuario del 05/12):** el cajón paga el 80 %
(`data/economia/economia.tres`) y Aurelio entre el 90 y el 110 %; gallina 180,
concentrado 20, papa de semilla 25 y plántula de fresa 35 en la tienda; receta
`desgranar_maiz` (1 mazorca → 3 de `maiz_desgranado`); encargo de Rosalba a 150 Dz
la docena (`docs/historia.md`). Pesca: 2 de energía por lance, 2 peces por pozo al
día, trucha 40 y capitán 55. Las tablas de abajo muestran los precios de antes.

## 1. Precios actuales

`precio_venta` es lo que paga el cajón de envío (siempre el 100 %) y la base de la
tienda. `precio_compra` es lo que cobra Aurelio con trato "Conocido" (2 o 3 corazones).

| Objeto (id) | Tipo | Venta | Compra | De dónde sale |
| --- | --- | ---: | ---: | --- |
| Semillas de fríjol (`semilla_frijol`) | semilla | 8 | 20 | Aurelio, regalo de la abuela (15) |
| Semillas de maíz (`semilla_maiz`) | semilla | 12 | 30 | Aurelio, regalo (10) |
| Semillas de pasto de corte (`semilla_pasto`) | semilla | 5 | 15 | Aurelio, regalo (10) |
| Papa de semilla (`semilla_papa`) | semilla | 10 | — | solo el regalo (5) |
| Plántulas de fresa (`semilla_fresa`) | semilla | 15 | — | solo el regalo (5) |
| Fríjol (`frijol`) | cosecha | 35 | — | 3 por mata, a los 10 días |
| Mazorca (`maiz`) | cosecha y alimento | 50 | — | 2 por mata, a los 14 días |
| Papa (`papa`) | cosecha | 40 | — | 3 por mata, a los 12 días |
| Pasto de corte (`pasto_corte`) | cosecha y alimento | 10 | — | 4 por corte, cada 5 días |
| Fresa (`fresa`) | cosecha | 25 | — | 2 por mata, cada 4 días |
| Huevo (`huevo`) | animal | 12 | — | gallinas |
| Leche corriente / buena / excelente | animal | 15 / 20 / 28 | — | Lucero, por litro |
| Concentrado de postura (`concentrado`) | alimento | 0 | 25 | Aurelio |
| Gallina criolla (`gallina`) | animal | — | 250 | Aurelio |
| Durazno / tomate de árbol / uchuva / mora | recolección | 25 / 20 / 18 / 15 | — | pueblo y vereda, 1 a 3 cada 3 días |
| Guayaba / berros / guascas / hierbabuena | recolección | 12 / 10 / 8 / 6 | — | vereda |
| Trucha / capitán | pesca | 60 / 80 | — | río Chitaga |
| Leña / piedra / fibra de fique | material | 4 / 2 / 1 | — | hacha, pico, maleza |
| Herramientas, cercas, portón, camino | — | 0 | — | no se venden |

Lo nuevo que proponen las fichas de esta carpeta (todavía no está en `data/`):

| Objeto | Venta | Compra | Ficha |
| --- | ---: | ---: | --- |
| Plátano | 25 | — | [plátano](cultivos/platano.md) |
| Colino de plátano | 20 | 60 | [plátano](cultivos/platano.md) |
| Regadera de zinc | — | 500 | [regadera](objetos/regadera.md) |
| Compost | 6 | — | [compostera](instalaciones/compostera.md) |
| Boñiga | 0 | — | [compostera](instalaciones/compostera.md) |
| Comedero de tolva | — | 300 | [tolva](mejoras/comedero_tolva.md) |
| Kit de flotador | — | 400 | [flotador](mejoras/bebedero_flotador.md) |
| Nidal | — | receta | [nidal](mejoras/nidal.md) |
| Cuajo | 1 | 5 | [cuajada](objetos/cuajada.md) |
| Cuajada | 95 | — | [cuajada](objetos/cuajada.md) |

## 2. Cuánto gana Diana por día con cada actividad

### Cultivos: por casilla y por punto de energía

Cada casilla sembrada se riega una vez al día (1 de energía), así que **lo que da una
casilla por día es lo mismo que da cada punto de energía** mientras no llueva. Arar
cuesta 2 una sola vez y no cambia la cuenta. Semilla comprada a precio normal.

| Cultivo | Ciclo | Cosecha | Cuenta | Dz por casilla al día |
| --- | --- | --- | --- | ---: |
| Maíz | 14 días | 2 × 50 = 100 | (100 − 30) / 14 | **5,0** |
| Pasto de corte (vendido) | 8 días, luego cada 5 | 4 × 10 = 40 | 40 / 5 | **8,0** |
| Fríjol | 10 días | 3 × 35 = 105 | (105 − 20) / 10 | **8,5** |
| Papa | 12 días | 3 × 40 = 120 | 120 / 12 (no se compra semilla) | **10,0** |
| Fresa | 8 días, luego cada 4 | 2 × 25 = 50 | 50 / 4 | **12,5** (10,7 de promedio la primera temporada) |
| Plátano (propuesto) | 14 días, luego cada 7 | 4 × 25 = 100 | 100 / 7 | **14,3** (8,6 la primera temporada, con el colino de 60) |

El plátano gana más por día pero solo después de dos semanas, cuesta 60 el colino y
no se puede sembrar pegado a otro plátano: premia a quien piensa a largo plazo sin
volver inútil a la fresa ni al fríjol.

**El regalo de la abuela** da unos 3.800 Dz en las dos primeras semanas si se vende
todo: 45 fríjoles (1.575), 20 mazorcas (1.000), 15 papas (600), 40 de pasto por corte
(400) y 10 fresas cada 4 días (250). Diana empieza con 500. Por eso las mejoras de
esta carpeta cuestan entre 300 y 500: se compran en la segunda o tercera semana.

### Animales

| Actividad | Cuenta | Neto por día | Energía al día |
| --- | --- | ---: | ---: |
| 8 gallinas con concentrado, bien cuidadas | 0,5 huevos × 8 = 4 huevos × 12 = 48; comen 0,96 de concentrado × 25 = 24 | **24** (3 por gallina) | 0,5 (el bebedero de 4 se vacía en 2 días) |
| 8 gallinas solo con maíz | el maíz tiene 9 % de proteína y piden 16 %: la ración rinde 0,56, unos 2 huevos = 24; 0,96 mazorcas × 50 = 48 | **pierde 24** | 0,5 |
| Lucero con pasto propio, leche corriente | 5 L × 15 = 75; come 3 de pasto (30 si se vendiera) | **45** | 4,5 (3,75 casillas de pasto + agua) |
| Lucero, leche buena | 5 L × 20 = 100 − 30 | **70** | 4,5 |
| Lucero, leche excelente | 5 L × 28 = 140 − 30 | **110** (24 Dz por energía) | 4,5 |
| Cuajada (propuesta) | 3 L de leche buena (60) + cuajo (5) → cuajada (95) | **+30 por cuajada**, unos +50 al día con 5 L | 0 |
| Recolectar una mata de mora | 2 moras × 15 cada 3 días | 10 por mata | 0, pero hay que caminar a la vereda |
| Pescar en el río | un pez cada 6 a 8 s reales: unos 6 por hora de juego × 65 de promedio | **unos 420 por hora de juego** | **0** |

Un día normal a mitad de la temporada (Lucero con leche buena, 8 gallinas y 20
casillas mezcladas) deja unos **300 Dz** y gasta unos 30 de los 100 de energía.

### Problemas que encontré (para decidir)

1. **La pesca rompe la economía.** No gasta energía, no tiene límite y la trucha vale
   60. Una tarde de pesca da más que Lucero en dos semanas. Propuesta: 2 de energía
   por lance (como el hacha), 2 peces por pozo al día que vuelven en la noche (el río
   tiene 3 pozos), y la trucha a 40 y el capitán a 55. Así el río da como mucho 6
   peces, unos 260 Dz por 12 de energía y medio día de camino: bueno, pero no mejor
   que cuidar la finca.
2. **El cajón paga más que Aurelio al principio.** Aurelio empieza con 1 corazón
   ("Distante") y paga el 90 %; el cajón paga el 100 % sin caminar. Nadie iría al
   pueblo a vender. Ver la sección 3.
3. **Dar maíz a los animales no tiene sentido.** Una mazorca vale 50 y el concentrado
   25, y el maíz nutre peor (9 % de proteína). El diseño dice que el maíz es alimento
   animal. Propuesta: una receta "desgranar" (1 mazorca → 3 de maíz desgranado, venta
   12, mismos nutrientes). Así la unidad de alimento casero cuesta 16,7 frente a 25, y
   mezclar 1 de maíz con 2 de concentrado da 14 % de proteína (ración al 89 %).
   **Para validar con Diana.**
4. **Las gallinas tardan 83 días en pagarse** (250 / 3 al día) y la Fase 1 dura una
   temporada de 28. Su valor hoy es social: encargos, regalos (a ocho vecinos les
   gustan los huevos) y la Junta. Propuesta: bajar la gallina a 180 y el concentrado a
   20; así se pagan en unos 50 días. El nidal ayuda a no perder huevos.
5. **Papa y fresa no se pueden volver a comprar.** Cuando se acaba el regalo, no hay
   más. Propuesta: papa de semilla a 25 y plántula de fresa a 35 donde Aurelio (la
   fresa da 12,5 por día: a 35 se paga en la tercera cosecha).
6. **El encargo de Rosalba paga menos que el cajón:** 3 docenas por 180 son 5 Dz por
   huevo, y el cajón paga 12. Regla propuesta: un encargo paga entre el 110 y el 125 %
   del precio de la tienda, más cariño. Para Rosalba: "una docena de huevos para el
   viernes" por 150 Dz.
7. **Los gustos de los vecinos usan otros nombres** que los objetos: `huevos` en
   `personajes.json` y `huevo` en `data/items`, `leche` frente a `leche_buena`,
   `abono_o_compost` frente a `compost`. `RelacionesSim.categoria_de()` compara el id
   exacto, así que hoy regalar un huevo cuenta como "neutro". Lo tienen que alinear los
   guionistas o funcionalidades.

## 3. El cajón de envío frente a la tienda

Hoy los dos compran lo mismo: el cajón a `precio_venta` cada noche y Aurelio con el
factor de cariño de `TiendaSim` (90 % "Distante", 100 % "Conocido", 105 % "Amigo",
110 % desde 6 corazones; −10 % si está molesto).

| Opción | Cómo queda | A favor | En contra |
| --- | --- | --- | --- |
| A. Quitar el cajón | Solo se vende donde Aurelio (y luego en el mercado y la cooperativa) | Obliga a ir al pueblo y hablar con la gente | Tedioso: todos los días al pueblo; choca con el pilar "ritmo acogedor" |
| **B. El cajón paga 80 %** | La chiva de Yeison recoge el cajón en la madrugada y cobra el flete. Aurelio paga entre 90 y 110 % | Elegir entre comodidad y precio; la amistad con Aurelio paga; tiene sentido local (el intermediario se queda con una parte) | Hay que cambiar el cálculo del cajón y sus pruebas |
| C. Igual que hoy | Cajón al 100 %, Aurelio entre 90 y 110 % | No hay que tocar nada | La tienda no sirve para vender hasta tener 4 corazones |
| D. El cajón solo recibe algunas cosas | Por ejemplo, solo leche y huevos (lo perecedero) | Cuenta la lógica de la cantina de leche en la vía | Reglas que el jugador tiene que aprender; deja la cosecha sin canal cómodo |

**Recomiendo la B, con el cajón al 80 %.** La cuenta con la primera cosecha de fríjol
(45 fríjoles):

| Dónde vende | Precio por fríjol | Total | Frente al cajón |
| --- | ---: | ---: | ---: |
| Cajón (80 %) | 28 | 1.260 | — |
| Aurelio, 1 corazón (90 %) | 32 | 1.440 | +180 |
| Aurelio, 2 corazones (100 %) | 35 | 1.575 | +315 |
| Aurelio, 6 corazones (110 %) | 39 | 1.755 | +495 |

Por qué la B:

- **La tienda siempre paga más que el cajón**, desde el primer día y cada vez más con
  la amistad. Así el sistema de cariño que ya está programado sirve para algo.
- **El cajón sigue siendo útil** el día que Diana no puede bajar al pueblo (lluvia,
  festival, mucho trabajo). Pierde un 20 %, no todo: nada castiga duro.
- **Tiene sentido en la vereda:** el que recoge la cosecha en la vía se queda con una
  parte. Lo hace Yeison, que ya lleva productos al mercado según la historia, y deja
  lugar a que después la cooperativa y el mercado de los domingos paguen mejor.
- Con 75 % el cajón se siente como castigo; con 85 % la diferencia con Aurelio
  "Distante" (5 puntos) no paga la caminada.

Orden de precios que queda para el resto del juego: cajón 80 % < tienda 90 a 110 % <
encargos 110 a 125 % < mercado de los domingos y cooperativa (Fase 2 y 3, con calidad).

**Lo decide el usuario.** Si escoge la B, ver la [lista de trabajo](README.md#lista-de-trabajo).
