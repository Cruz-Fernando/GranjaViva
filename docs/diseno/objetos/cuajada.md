# Cuajada (con el cuajo)

| | |
| --- | --- |
| id | `cuajada` (producto), `cuajo` (ingrediente) |
| Tipo | producto procesado |
| Fase | 1 |
| Estado | definida |
| Quién la tiene | gameplay (receta con bandera), guionistas (escena de Ruperta), artista (íconos) |

## Para qué sirve

La cuajada es lo primero que se hace con la leche en una finca de la vereda: leche
tibia, cuajo, se corta, se desuera y queda un queso fresco y blando que se come con
melao o con arepa. Es el primer producto procesado del juego porque es el más sencillo
y el que tiene sentido local, y abre la relación con **Doña Ruperta**, que en su ficha
"enseña quesos y arequipe".

Le da al jugador una decisión: vender la leche como sale o volverla cuajada y ganar más.

**Cuándo aparece:** después de `ruperta_visita` (3 corazones), cuando Diana le lleva
por primera vez 3 litros de leche buena o excelente, Ruperta la lleva a la quesera y le
enseña. Escena nueva `ruperta_cuajada`. Su ficha dice que cada receta que enseña sube
+4 de cariño. Desde ese día Aurelio vende cuajo.

## Números

| Dato | Valor | Cuenta o razón |
| --- | --- | --- |
| Receta con leche buena | 3 leche buena + 1 cuajo → 1 cuajada | Una cuajada de juego es una libra: unos 3 a 3,5 L de leche. **Para validar con Diana** |
| Receta con leche corriente | 4 leche corriente + 1 cuajo → 1 cuajada | La leche de una vaca mal nutrida tiene menos sólidos y rinde menos. **Para validar con Diana** |
| Con leche excelente | 3 leche excelente + 1 cuajo → 1 cuajada | Se puede, pero casi no gana: la excelente se vende mejor como leche o se le regala a Ruperta |
| Cuajo: compra / venta | 5 / 1 Dz, donde Aurelio | La prueba de la tienda pide venta < compra |
| Cuajada: venta | 95 Dz | Ver la cuenta |
| Energía y tiempo | 0; se hace en la mochila como las cercas | En la Fase 2 puede pasar al fogón y tardar una noche |

**La cuenta** (precio normal):

| Con qué leche | Leche vendida | Cuajada − cuajo | Gana |
| --- | ---: | ---: | ---: |
| 3 L buena | 60 | 95 − 5 = 90 | **+30 (50 %)** |
| 4 L corriente | 60 | 90 | **+30 (50 %)** |
| 3 L excelente | 84 | 90 | +6 |

Lucero con leche buena da 5 L al día: 1,67 cuajadas, unos **+50 Dz al día** frente a
vender la leche. No vuelve inútil a la leche: la excelente sigue siendo mejor sola, y
la misión "El queso de Ruperta" pide leche excelente, no cuajada.

## Para el artista

- **Íconos de 16x16:** cuajada (bloque blanco y blando en hoja de plátano: `BLANCO`,
  `BLANCO_SOMBRA`, hoja en `PASTO` y `PASTO_OSC`) y cuajo (frasquito o sobre con
  etiqueta `AMARILLO`).
- **Quesera de Ruperta:** el mapa de la vereda ya la tiene por fuera. Para la escena
  basta con su retrato; no hace falta el interior en la Fase 1.
- **Sonido:** al fabricar, chapoteo corto (0,3 s).

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Productos `cuajada` y `cuajo` | **Sí**, solo `.tres`. El `cuajo` con `precio_compra` aparece en la tienda desde el día 1, antes de que Ruperta enseñe: por eso **no lo dejé creado** |
| Receta en la mochila | **Sí** (`RecetaData`), tres `.tres` con el mismo resultado |
| Receta que se aprende | **No.** Hoy todas las recetas se ven siempre. Propuesta: `RecetaData.requiere_bandera: String = ""`; la mochila solo muestra la receta si `Gente.relaciones.banderas` la tiene. La escena `ruperta_cuajada` pone `receta_cuajada` con el efecto de banderas que ya existe |
| Cuajo solo después de la escena | **No.** Misma idea: `ItemData.requiere_bandera` para que la tienda lo muestre solo con `receta_cuajada` |
| Calidad de la cuajada | No en la Fase 1: una sola |

## Para el guionista

- ~~**Doña Ruperta**, escena `ruperta_cuajada`~~ **escrita** en `data/dialogos/ruperta.json`:
  le enseña en la quesera, pone `receta_cuajada` y da +4 de cariño en el paso de la sal
  (así queda aunque Diana cierre antes de las opciones). Si Diana contesta que la abuela
  ya le había contado, celos 1 y la escena `ruperta_cuajada_ines`. **Condición:** 3
  corazones y la bandera `ruperta_lucero_vista`, o sea el día después de que le enseña a
  ordeñar a Lucero. Los diálogos todavía no pueden mirar la mochila; si algún día hay una
  condición como `tiene_objeto`, se le agregan los 3 litros de leche buena.
- Hoy los vecinos tienen `queso_campesino` en sus gustos (Inés, Efraín, Camila,
  Julián), no `cuajada`. Sugerencia: a Inés, Julián y Yeison les gusta la cuajada
  (Yeison ama la "arepa con queso").
- **Don Aurelio** la compra y comenta si es de Ruperta: "Esto tiene la mano de doña
  Ruperta, ¿no?".

## Para después: queso campesino (Fase 2)

El queso campesino prensado necesita la **prensa de quesos** que da la misión "El
queso de Ruperta" (leche excelente tres días seguidos). Idea para la Fase 2: 5 L de
leche + 1 cuajo + sal → 1 queso campesino en la prensa durante una noche, venta 160
Dz, con calidad según la leche. Lo piden la Escuela (5 quesos) y la Plaza de mercado
(3 tipos de quesos) de la Junta. No hago ficha completa todavía porque la Fase 1 no
lo necesita.
