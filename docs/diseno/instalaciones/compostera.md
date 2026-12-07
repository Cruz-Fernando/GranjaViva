# Compostera (con el compost y la boñiga)

| | |
| --- | --- |
| id | instalación `compostera`; objetos `compost` y `boniga` |
| Tipo | instalación que construye Diana |
| Fase | 1 (cierra el [suelo vivo](../cultivos/suelo_vivo.md)) |
| Estado | en código: `CompostaSim`/`ComposterasSim`, escena `compostera.tscn`, boñigas en el corral, `.tres` de compost, boñiga, compostera y la receta. Arte temporal `compostera.png` y `boniga.png`. La receta está desde el día 1 (falta que espere a la abuela) y E echa de a uno (falta "Todo") |
| Quién la tiene | gameplay (sim y escena), artista (sprite, íconos, boñiga en el corral) |

## Para qué sirve

Convierte lo que sobra en la finca (maleza, pasto viejo, la boñiga de Lucero) en
compost, que sube la fertilidad de la tierra. Es la pieza que une animales y cultivos:
Lucero come pasto, deja boñiga, la boñiga se composta y vuelve al pasto. También es
una labor de la historia: "Voltear el compost, semanal. Si se olvida, el abono tarda
más".

Enseña algo real: el estiércol fresco no se echa directo a la huerta (quema las matas
y trae microbios); primero se composta.

**Cuándo aparece:** la abuela le explica la compostera la primera vez que una casilla
queda "cansada" o cuando Lucero ya lleva tres boñigas en el corral, lo que pase
primero. Desde ahí la receta aparece en la mochila.

## Números

Todo **para validar con Diana**. El compostaje real tarda de 2 a 3 meses; aquí está
comprimido a una o dos semanas.

| Dato | Valor | Cuenta o razón |
| --- | --- | --- |
| Receta | 8 leña + 2 piedras → 1 compostera | Un cajón de tablas sobre piedras. 8 leña son 2 árboles (5 leña cada uno) |
| Tamaño | 2 casillas de ancho por 1 de fondo (sprite de 32x32) | Se pone en pasto o tierra libre, como el portón |
| Capacidad | 10 cargas | |
| Qué recibe | fibra de fique = 1 carga; pasto de corte = 1 carga; boñiga = 2 cargas | La boñiga es más rica. Las cosechas buenas no se compostan: se venden o se comen |
| Cómo se llena | E con el material en la mano echa uno; E con "Todo" echa todo lo que quepa | |
| Cuándo empieza | la primera noche con algo adentro se tapa: ya no recibe más hasta vaciarla | Lote cerrado: así no se le echa material al final para sacar compost de una |
| Madurar | 14 puntos. Cada noche suma 1, o 2 si se volteó en los últimos 3 días | Sin voltear: 14 noches. Volteando cada 3 días: 7 noches |
| Voltear | azadón de frente a la compostera, 2 de energía | Una vez al día cuenta |
| Lo que da | 1 compost por cada 2 cargas (5 como mucho) | 10 fibras o 5 boñigas → 5 compost |
| Compost | +25 de fertilidad en una casilla arada; 0 de energía; venta 6 Dz | Ver [suelo vivo](../cultivos/suelo_vivo.md) |

**Boñiga:**

| Dato | Valor |
| --- | --- |
| Cuántas | 1 por noche que Lucero comió. Como mucho 3 en el corral; las demás no aparecen |
| Recoger | E sobre la boñiga, 0 de energía, va a la mochila |
| Venta | 0 (no se vende; Aurelio no la recibe y el cajón tampoco) |
| Si no se recoge | en la Fase 1, nada. En la Fase 2 (limpiar corrales cada 3 días) baja el bienestar |

**Cuánto vale para el jugador:** 10 fibras salen de arrancar maleza con la mano (0 de
energía) y dan 5 compost; con 2 o 3 volteos (4 a 6 de energía) salen en una semana.
Cada compost son unos 25 Dz más de maíz por ciclo o mantener el pasto de Lucero en
"normal". Unos 100 Dz por lote: poco por día, pero sostiene todo lo demás.

## Para el artista

- **Compostera** `compostera.png`, 32x32, **3 cuadros**: vacía (tablas de `MADERA`,
  `MADERA_OSC` y `MADERA_CLA` sobre piedras), con material (montón de `PASTO_OSC`,
  `GUADUA_OSC` y `ARADA`) y lista (montón oscuro de `ARADA_OSC` con motas de
  `MOJADA_CLA`).
- **Animación** mientras madura: 2 cuadros de vapor tenue (`BLANCO_SOMBRA` al 50 %)
  en las mañanas frías, 1 s cada uno. Opcional.
- **Voltear:** sacudida del montón (tween) y 4 partículas de tierra, menos de 0,3 s.
- **Íconos de 16x16:** compost (puñado oscuro en `ARADA_OSC` y `ARADA_CLA`), boñiga
  (`MADERA_OSC` y `ARADA_OSC`, con una mosca de 1 px opcional) y la compostera.
- **Boñiga en el corral:** sprite de 16x16, el mismo dibujo del ícono pero aplastado.
- **Sonidos:** `voltear_compost.wav` (pala en tierra húmeda, 0,3 s) y
  `recoger_boniga.wav` (golpe blando, 0,15 s).

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Receta en la mochila | **Sí:** `data/recetas/compostera.tres` con `RecetaData`. Pero hasta que exista la escena, la receta daría un objeto que no se puede poner: **no la dejé creada** |
| Colocarla como escena | **Parcial:** `ItemData.Colocacion.ESCENA` ya pone el portón, pero en **una** casilla. Hace falta revisar que las 2 casillas estén libres (`casilla_libre`) y guardarla en `FincaSim` como el portón. Se quita con el hacha y vuelve a la mochila (si está vacía) |
| La simulación | **No.** Propuesta: `CompostaSim` en `sim/` (cargas, tapada, puntos, ultimo_volteo, `echar(item) -> bool`, `voltear(dia)`, `nuevo_dia(dia)`, `sacar() -> int`, `guardar()`/`cargar()`). Una por compostera, con clave de celda |
| Usar el compost | Ver [suelo vivo](../cultivos/suelo_vivo.md) |
| Boñiga | **No.** `CorralSim.nuevo_dia()` suma `bonigas` (máx. 3) si la vaca comió; la escena del corral las dibuja en puntos fijos y `recoger_boniga()` las da con `Partida.dar(&"boniga")`. Se guarda con el corral |
| Objetos `compost` y `boniga` | Solo `.tres` de `PRODUCTO`. `boniga` con `precio_venta = 0` para que no se venda en ningún lado (`Partida.se_vende()` y `Gente.le_compra()` ya miran que el precio sea mayor que 0) |

Pruebas en GUT: lote cerrado al pasar la noche; 14 noches sin voltear y 7 volteando;
10 cargas dan 5 compost; la boñiga cuenta 2; el corral no pasa de 3 boñigas.

## Para el guionista

- **Abuela Inés** enseña a hacerla: "Lo que la tierra da, a la tierra vuelve. Hasta la
  boñiga, mija, que eso es oro".
- **Ing. Saldaña** odia el compost (`abono_o_compost` en sus gustos): puede arrugar la
  nariz si Diana se lo da. Ojo: hoy el id del gusto no coincide con `compost`.
- **Lucía** (apicultora) celebra que Diana no use químicos: buen gancho para la misión
  "Las abejas se fueron".

## Para después

- Gallinaza al limpiar el gallinero (Fase 2, con la labor de limpiar cada 3 días).
- Lombrices rojas en la compostera como proteína para las gallinas (Fase 2): mezcladas
  con maíz darían una ración casera completa. **Para validar con Diana.**
