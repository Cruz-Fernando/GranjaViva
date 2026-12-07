# La libreta de campo

| | |
| --- | --- |
| id | `libreta` (pantalla, no ocupa espacio en la mochila) |
| Tipo | objeto de la historia e interfaz |
| Fase | 1 ("libreta de campo sencilla" en la hoja de ruta) |
| Estado | en código (06/12/2026), con arte temporal |
| Quién la tiene | funcionalidades (pantalla y registros), artista (marco, íconos, animaciones), guionistas (notas de la abuela) |

## Para qué sirve

La abuela se la entrega en el prólogo: "llena de notas sobre animales, plantas y las
Chorritas". En el juego es donde Diana mira cómo están sus animales, su tierra y sus
vecinos, y donde aprende a llevar registros como en una finca de verdad. En el Acto 3
Diana presenta esos registros en la reunión con Altamira, así que lo que se anota aquí
importa para la historia.

Regla del diseño: "el detalle se muestra solo cuando hay un problema". La libreta no
obliga a nada: la portada de cada sección dice en una línea qué necesita atención.

## Páginas

Se abre con **L** (acción nueva `libreta`) y pausa el juego, como la tienda. Tiene
cuatro pestañas en la Fase 1:

| Pestaña | Página izquierda | Página derecha |
| --- | --- | --- |
| **Animales** | lista: Lucero arriba y las gallinas debajo, cada una con su retrato de 16x16 y un ícono de estado (bien, atención, enferma) | ficha del animal elegido |
| **Cultivos** | mapa de la huerta por fertilidad | lo sembrado y lo que Diana sabe de cada cultivo |
| **Vecinos** | los vecinos que Diana ya conoce, con sus corazones | ficha del vecino elegido |
| **Notas de la abuela** | índice de notas | la nota: dibujos, consejos y recetas aprendidas |

Para la Fase 2 quedan las pestañas de registro genealógico, álbum de aves y Junta.

### Ficha de un animal

| Parte | Qué muestra | De dónde sale hoy |
| --- | --- | --- |
| Encabezado | nombre, raza, edad ("4 años", "8 meses"), día que llegó, retrato de 32x32 | `AnimalSim.nombre`, `raza`, `edad_dias` |
| **Los cuatro factores** | cuatro barras de 0 a 1: Potencial (de la raza: "5 L en un día perfecto", "1 huevo cada 2 días"), Nutrición, Salud y Bienestar | `RazaData.potencial`, `AnimalSim.nutricion`, `salud`, `bienestar` |
| Producción de hoy | "Potencial × Nutrición × Salud × Bienestar ≈ 2,6 L, leche corriente". Se muestra la multiplicación: es lo que el juego enseña | `produccion_esperada()` y `calidad()` |
| Ración | energía, proteína y fibra del comedero frente a lo que pide la raza: "falta", "en su punto" o "sobra" | `InstalacionSim.energia/proteina/fibra` y `RazaData.*_requerida` |
| Condición corporal | de 1 a 5, en pasos de 0,25 | **No existe.** Provisional: `1 + 2,5 × nutrición` (nutrición 1 = 3,5, la ideal para una vaca de leche). **Para validar con Diana** |
| Estado | sana, o la enfermedad y cuántos días de cuidado le faltan; preñez y días para el parto; anoche: comió, bebió, ordeñada | `enfermo`, `enfermedad`, `dias_de_cuidado`, `dias_prenez`, `comio_hoy`, `bebio_hoy` |
| **Registro** | Lucero: litros de cada uno de los últimos 14 días en barras pintadas por calidad, más el total y el promedio del mes y los días de leche excelente. Gallinas: huevos de esa gallina en la temporada y la gráfica de huevos del gallinero por día | **No existe:** hace falta guardar un registro por noche |

Una nota de Diana al pie, en primera persona, sale de `AnimalSim.descripcion()`:
"Anoche no bebió. Revisar el bebedero".

### Cultivos

- **Mapa de la huerta:** cada casilla arada es un cuadrito de 3x3 px con 1 px de
  separación, del color de su banda de fertilidad (rica, normal, cansada, agotada). Un
  punto encima si está lista para cosechar (`AMARILLO`) o si falta regarla (`AGUA`).
  Solo se dibuja el rectángulo donde hay casillas aradas; si no cabe en 192x150 px, se
  baja a 2x2 px.
- **Lo sembrado:** tabla por cultivo con casillas, listas hoy, próxima cosecha (días) y
  regadas hoy.
- **Lo que sabe Diana:** al elegir un cultivo, sus días, si rebrota, cuánto da y qué le
  hace a la tierra ("el fríjol le devuelve vida a la tierra").

### Vecinos

Lista con retrato (16x24), nombre y diez corazones. Ficha: dónde vive, dónde está ahora
según su horario, cumpleaños, **regalos que Diana ya probó** (solo los descubiertos, en
ama, gusta, disgusta y odia) y favores abiertos. Es la "libreta de relaciones" que
pide `PENDIENTES.md`.

### Notas de la abuela

Páginas que se abren con banderas de la historia: el dibujo de la Chorrita (Acto 1,
paso 5), la receta de la cuajada, cómo se hace la compostera, por qué rotar. Las
escriben los guionistas; texto corto, con la voz de Inés.

## Cómo se ve en 640x360

```
  x=104                                                         x=536
y=36 ┌──────────────────────────────┬──────────────────────────────┐┌──┐
     │ ANIMALES                     │ Lucero               [retrato]││An│ y=52
     │                              │ Blanco Orejinegro · 4 años   ││im│
     │ [v] Lucero         •         │ Llegó: Primeras lluvias 6    │└──┘
     │ [g] Pinta          •         │ ─────────────────────────    │┌──┐
     │ [g] Copetona       !         │ Potencial  ██████████  5 L   ││Cu│ y=104
     │ [g] Colorada       •         │ Nutrición  ███████░░░  0,72  ││lt│
     │ [g] Saraviada      +         │ Salud      █████████░  0,90  │└──┘
     │ ...                          │ Bienestar  ████████░░  0,80  │┌──┐
     │                              │ Hoy ≈ 2,6 L · corriente      ││Ve│ y=156
     │                              │ ─────────────────────────    ││ci│
     │                              │ Ración: E en su punto        │└──┘
     │                              │   P falta · F en su punto    │┌──┐
     │                              │ Condición corporal 2,75      ││No│ y=208
     │                              │ Preñada: faltan 12 días      ││ta│
     │                              │ ─────────────────────────    │└──┘
     │ Atención: Copetona no comió  │ ▂▃▅▅▆▃▂▅▆▇▇▆▅▆  últimos 14  │
     │                              │ Mes: 96 L · prom. 4,1 L      │
y=316└──────────────────────────────┴──────────────────────────────┘
          Q/E: pestaña   ↑↓: elegir   rueda: pasar página   Esc: cerrar
```

| Medida | Valor |
| --- | --- |
| Libreta abierta | 432x280 px en (104, 36); borde de tapa de 4 px |
| Cada página | 208x272; lomo de 8 px en el centro; margen interior de 8 px: texto en 192x256 |
| Letra | Jersey10 a 10 px (la del HUD), renglón de 12 px: 21 renglones por página; números chicos a 8 px |
| Pestañas | 4 de 20x48 por fuera del borde derecho, en y = 52, 104, 156 y 208 |
| Barras de factores | 100x6 px |
| Gráfica | 14 barras de 10 px con 3 de separación, 40 px de alto |
| Ayuda | una línea a 8 px debajo de la libreta, en y = 326 |
| Fondo | el juego detrás, oscurecido al 50 % |

## Números

No tiene precio ni gasta energía. Abrirla pausa el reloj (`TimeManager.corriendo =
false` o la pausa del árbol, como la tienda). Registro: **28 noches por animal** (una
temporada); lo más viejo se borra.

## Para el artista

- **Marco** `libreta.png`: tapa de cuero (`MADERA_OSC` y `MADERA`, costuras de
  `MADERA_CLA`), hojas color crema (el `CREMA` de la tienda, 239, 226, 195) con
  cuadrícula de 8 px en `BLANCO_SOMBRA` muy suave y una mancha de café en una esquina.
  Mejor en 9 partes (esquinas, bordes y centro) para estirarla con `NinePatchRect`.
- **Pestañas** de 20x48 con el color de cada sección: Animales `TEJA`, Cultivos
  `PASTO`, Vecinos `AZUL_PUERTA`, Notas `AMARILLO`; la elegida sobresale 4 px más.
- **Íconos de 8x8:** bien (punto `PASTO`), atención (`!` en `AMARILLO`), enferma (cruz
  `ROJO`), corazón lleno (`ROJO`) y vacío (`BLANCO_SOMBRA`), gota (`AGUA`), espiga
  (`AMARILLO`).
- **Barras:** relleno `PASTO` desde 0,8; `AMARILLO` de 0,5 a 0,8; `ROJO` debajo de 0,5.
  Fondo `BLANCO_SOMBRA`.
- **Colores de calidad de la leche** en la gráfica: corriente `BLANCO_SOMBRA`, buena
  `AGUA_CLA`, excelente `AMARILLO`.
- **Retratos de 16x16** de cada gallina y de Lucero: un recorte de las hojas de
  `gallinas.png` y `vaca.png`; el de 32x32 de la ficha puede ser el mismo a escala 2.
- **Animaciones:** abrir (3 cuadros de 60 ms: cerrada, a medio abrir, abierta), pasar
  página (4 cuadros de 40 ms con la hoja doblándose), cerrar (abrir al revés).
- **Sonidos:** `abrir_libreta.wav` (golpe suave de cuero, 0,2 s), `pasar_pagina.wav`
  (roce de papel, 0,2 s) y `lapiz.wav` (garabato de 0,3 s cuando se abre una nota nueva).

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Los cuatro factores, la ración, la preñez, el estado | **Sí:** todo está en `AnimalSim`, `RazaData` e `InstalacionSim` |
| Registro por noche | **Sí:** `AnimalSim.registro` (`{"dia", "produjo", "calidad", "comio", "bebio", "enfermo"}`, máx. 28) y `por_temporada`, que llena `AnimalesSim.anotar_noche()` cada noche y entran en el guardado |
| Condición corporal | **Provisional:** `AnimalSim.condicion_corporal()` desde la nutrición (ver arriba) hasta que Diana dé el modelo |
| Fertilidad por casilla | **No:** depende del [suelo vivo](../cultivos/suelo_vivo.md) |
| Corazones y horario de cada vecino | **Sí:** `Gente.relaciones.corazones(id)`, `Gente.lugar_actual(id)` |
| Regalos descubiertos | **Sí:** `Relacion.descubiertos` y `RelacionesSim.descubiertos(id)`, guardados |
| Notas de la abuela | **Sí:** la pestaña lee `data/libreta/notas_abuela.json` (`{"notas": [{id, titulo, texto, requiere_bandera}]}`, 11 notas en el orden del índice); `requiere_bandera` vacío es desde el prólogo. Títulos de 30 letras y textos de 300 como máximo (lo revisa `revisar_dialogos.py`) |
| Tecla L | **Sí:** acción `libreta` |
| Pantalla | **Sí:** `scenes/ui/libreta.gd` en `HUD/Libreta`, con las cuentas en `sim/libreta_sim.gd` |

Pruebas: el registro guarda 28 noches y borra lo viejo; se guarda y se carga; la
condición corporal provisional da 3,5 con nutrición 1.

## Para el guionista

- **Abuela Inés** en el prólogo: "Ahí está todo lo que sé. Lo que usted aprenda lo
  escribe debajo, con su letra".
- ~~Las **notas de la abuela**: 6 a 8 notas cortas para la Fase 1~~ **escritas:** 8
  notas en `data/libreta/notas_abuela.json`. Desde el prólogo: el agua de la quebrada,
  por qué rotar, la compostera y el nido de las gallinas. Con bandera: vaca preñada
  (`lucero_regalada`), la mata del bisabuelo (`colinos_regalados`), cuajada
  (`receta_cuajada`) y las Chorritas (`primer_parto`, el dibujo del Acto 1, paso 5: al
  artista le toca el dibujito de la Chorrita para esa página). **Para validar con Diana**
  lo de secar la vaca y el calostro.
  Nuevas (07/12/2026): la ternera (`primer_parto`: calostro, yodo en el ombligo, la
  placenta a las 12 horas), las abejas de monte y picaduras y mordeduras (desde el
  prólogo). **Para validar con Diana** los primeros auxilios y la placenta.
- **Fernando** (Fase 2): "Ayuda a Diana a pasar su libreta a datos". La libreta es lo
  que él digitaliza.
- **Acto 3:** la reunión con Altamira usa el registro de leche y salud. Conviene que
  la libreta guarde desde ya el total por temporada aunque la Fase 1 no lo muestre.
