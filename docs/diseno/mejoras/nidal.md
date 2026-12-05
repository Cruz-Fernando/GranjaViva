# Nidal de madera

| | |
| --- | --- |
| id | `nidal` |
| Tipo | mejora del gallinero |
| Fase | 1 |
| Estado | definida |
| Quién la tiene | gameplay (efecto en `GallineroSim`), artista (sprite), funcionalidades (guardado) |

## Para qué sirve

Hoy las gallinas ponen donde caen y Diana recoge huevo por huevo; el que no se recoge
se pierde la noche siguiente. Con un nidal las gallinas ponen en sus cajones con paja:
los huevos quedan juntos, limpios y se recogen de una vez. Es la primera mejora,
barata y fabricada en casa, porque recoger huevos es lo más repetitivo del gallinero.

Bienestar: anidar es un comportamiento natural de la gallina (la cuarta libertad,
"libre de expresar su comportamiento").

**Cuándo aparece:** la receta se ve desde que llega la primera gallina.

## Números

Todo **para validar con Diana**.

| Dato | Valor | Razón |
| --- | --- | --- |
| Receta | 3 leña + 4 fibra de fique → 1 nidal | Cajón de tablas con cama de fique |
| Cuántos | 1 por gallinero | Tiene 4 puestos: sirve para las 8 gallinas. Las guías hablan de un nido por cada 4 o 5 gallinas: 4 puestos para 8 es generoso, a propósito |
| Recoger | E en el nidal recoge todos los huevos que quepan en la mochila | |
| Huevos sin recoger | duran **2** noches en vez de 1 | En el nido no se pisan ni se ensucian |
| Bienestar | +0,02 extra cada noche que la gallina esté bien cuidada (además del +0,1 que ya sube) | Anidar |

**La cuenta:** con 8 gallinas, Diana hoy hace hasta 4 recogidas al día (una por
huevo); con el nidal, 1. Si un día no pasa por el gallinero, hoy pierde los 4 huevos
(48 Dz); con el nidal no pierde nada si va al día siguiente. Cuesta 3 leña y 4 fibra
(unos 16 Dz de materiales).

## Para el artista

- **Sprite** `nidal.png`, 32x16, **2 cuadros**: vacío (4 cajones de `MADERA` con paja de
  `GUADUA` y `GUADUA_CLA`) y con huevos (`HUEVO`, `HUEVO_CLA` asomando en la paja).
- **Ícono** de 16x16 para la mochila.
- Una gallina echada en el nido (cuadro extra de `gallinas.png`, 16x16) cuando una
  gallina pone. Opcional.
- **Sonido:** cacareo corto de "puse un huevo" (0,5 s) en la mañana, y
  `recoger_huevos.wav` (toc-toc suave) al recoger.

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Receta | **Sí** (`RecetaData`), pero no la dejé creada: sin el efecto, daría un objeto que no hace nada |
| Poner el nidal | **No.** E con el nidal en la mano dentro del gallinero (o sobre un punto fijo `Granja/Nidal`). Ver la propuesta de `MejoraData` en [comedero de tolva](comedero_tolva.md) |
| Recoger todo | **Parcial:** `GallineroSim.recoger_huevo()` existe; falta `recoger_huevos(cuantos) -> int` |
| Huevos que duran 2 noches | **No.** Hoy `nuevo_dia()` pasa todos los huevos a `huevos_perdidos`. Con nidal: guardar los de anoche aparte y perder solo los de antenoche |
| Bienestar extra | **No.** `AnimalSim.pasar_dia()` recibiría un `bienestar_extra` desde la instalación |
| Dónde aparecen los huevos | Con nidal, en el nidal y no en el piso (`gallinas.gd`) |

## Para el guionista

- **Abuela Inés** da la idea: "Una gallina contenta pone en su nido. Hágale uno con
  fique, como el de mi mamá".
- **Rosalba** nota los huevos más limpios: "Así sí se los recibo".
