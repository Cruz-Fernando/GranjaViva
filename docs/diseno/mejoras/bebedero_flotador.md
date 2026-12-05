# Bebedero con flotador

| | |
| --- | --- |
| id | `kit_flotador` |
| Tipo | mejora del bebedero (gallinero o corral) |
| Fase | 1 |
| Estado | definida |
| Quién la tiene | gameplay (efecto en la noche), artista (sprites), mapas (la manguera) |

## Para qué sirve

Un flotador con válvula y una manguera desde la [pila](../instalaciones/pila.md):
cuando el agua baja, el flotador abre la llave y el bebedero se vuelve a llenar. Es el
bebedero de nivel constante que se ve en cualquier finca con agua. Diana deja de cargar
agua para los animales, la labor más fácil de olvidar.

Conecta con la historia: el flotador depende de que llegue agua a la pila. En la Fase 2,
cuando la quebrada baje en Verano grande, los bebederos automáticos también se quedan
sin agua y Diana lo nota. Así el tema del agua se siente en la finca.

**Cuándo aparece:** Aurelio lo vende desde el principio. Sirve para cualquiera de los
dos bebederos; cada uno necesita su kit.

## Números

Todo **para validar con Diana**.

| Dato | Valor |
| --- | --- |
| Precio | 400 Dz por kit, donde Aurelio |
| Efecto | cada noche, **antes** de que los animales beban, el bebedero se llena hasta su capacidad |
| Llenarlo a mano | ya no hace falta, pero se puede |
| Si no llega agua a la pila | no se llena (Fase 2, con el clima) |

**La cuenta:**

| | Gallinero | Corral de Lucero |
| --- | --- | --- |
| Bebedero / lo que beben al día | 4 / 2 (8 gallinas × 0,25) | 10 / 5 |
| Llenadas a mano por semana | 3,5 | 3,5 |
| Energía que ahorra por semana | 3,5 | 3,5 |
| Lo que cuesta un día sin agua | salud −0,2 y bienestar −0,25: unos 4 a 6 huevos en los días siguientes (50 a 70 Dz) | la leche baja de excelente a buena unos 3 días: 3 × 5 L × 8 = 120 Dz, más el riesgo de enfermar |

400 Dz son unos 3 olvidos con Lucero o 6 con las gallinas. Para el corral se paga en
el primer mes; para el gallinero tarda más, y es justo que así sea: es comodidad.

## Para el artista

- **Bebedero con flotador** para los dos bebederos (`bebedero.png` del gallinero y el
  del corral): el mismo bebedero con una cajita de `BLANCO_SOMBRA` en una esquina, la
  bola del flotador (`NARANJA`) y la manguera (`CONTORNO`) que sale por un lado. 2
  cuadros como hoy: con poca agua y lleno.
- **Manguera en el mapa:** un trazo de 1 px de `CONTORNO` sobre el pasto desde la pila
  hasta cada bebedero. Puede ser un `Line2D` en vez de tiles; lo decide quien ponga la
  pila.
- **Ícono** de 16x16 del kit (flotador naranja y rollo de manguera).
- **Sonido:** chorrito que se corta (0,5 s) al llenarse en la mañana, si Diana está
  cerca. Opcional.

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Llenar el bebedero | **Sí:** `InstalacionSim.llenar_bebedero()` |
| Llenarlo cada noche | **No.** En `InstalacionSim.pasar_dia_animales()`, antes de calcular `fraccion_agua`: si `tiene(&"flotador")`, `agua = capacidad_bebedero` |
| Poner la mejora | Ver la propuesta de `MejoraData` en [comedero de tolva](comedero_tolva.md) |
| El aviso del bebedero | "Bebedero con flotador: siempre lleno" en vez de "Se llena con la regadera" |
| Agua en la pila | Fase 2. En la Fase 1 siempre hay |

Pruebas: con flotador y el bebedero vacío, los animales beben esa noche; sin flotador
pasan sed, como hoy.

## Para el guionista

- **Don Aurelio:** "El flotador ese es como un mayordomo: no come y no pide prima".
- **Dra. Camila:** "Agua limpia y siempre disponible: eso solo ya le sube la leche".
- **Don Efraín** puede advertir en Veranillo que "si la quebrada se seca, ni flotador
  ni nada" (prepara el Acto 2).
