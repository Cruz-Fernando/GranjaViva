# Comedero de tolva

| | |
| --- | --- |
| id | `comedero_tolva` |
| Tipo | mejora del gallinero |
| Fase | 1 |
| Estado | definida |
| Quién la tiene | gameplay (capacidad y la forma de poner mejoras), artista (sprite) |

## Para qué sirve

Un comedero con tolva de lámina: se llena por arriba y el alimento baja solo a medida
que las gallinas comen. Diana pasa de llenar el comedero cada 5 días a hacerlo cada
2 o 3 semanas. Es la mejora que pide el diseño para que "la zootecnia no se vuelva
tediosa".

**Lucero no tiene tolva**: el pasto de corte se da fresco y no aguanta días en un
recipiente. Su automatización llega en la Fase 2 con el ensilaje.

**Cuándo aparece:** Aurelio la vende desde que llega la primera gallina.

## Números

Todo **para validar con Diana**.

| Dato | Hoy | Con tolva |
| --- | ---: | ---: |
| Capacidad del comedero | 5 unidades | 20 unidades |
| Días que dura con 8 gallinas (0,12 cada una al día = 0,96) | 5,2 | 20,8 |
| Precio | — | 300 Dz donde Aurelio |

**La cuenta:** llenar el comedero no gasta energía, así que la tolva no ahorra
energía: ahorra olvidos. Un día sin comida baja la salud 0,15 y el bienestar 0,2, y la
postura tarda unos 3 días en volver. Con 8 gallinas son unos 4 a 6 huevos perdidos
(50 a 70 Dz) por olvido. 300 Dz son unos 5 olvidos, o lo que dejan las gallinas en 12
días. Llega en la tercera semana, cuando ya hay 8 gallinas.

Para llenarla hacen falta 20 de concentrado (500 Dz) o maíz; la cuenta de la ración
no cambia.

## Para el artista

- **Sprite** del comedero con tolva, del mismo ancho que `comedero.png` y 16 px más
  alto (tolva de lámina `BLANCO_SOMBRA` y `VIDRIO_BRILLO` sobre la canoa de `MADERA`).
  **3 cuadros** como el de hoy: vacío, a medias y lleno (se ve el maíz `AMARILLO` por
  una ventanita).
- **Ícono** de 16x16.
- **Sonido:** grano cayendo (0,4 s) al llenar; sirve también para el comedero de hoy.

## Para el programador

| Qué | ¿Lo soporta el código de hoy? |
| --- | --- |
| Capacidad del comedero | **Sí** como dato (`InstalacionData.capacidad_comedero`), pero es una sola por instalación |
| Venta en la tienda | **Sí** con `precio_compra`, pero no la dejé creada: sin el efecto, se compraría algo que no hace nada |
| Mejoras de una instalación | **No.** Es lo nuevo que piden la tolva, el [flotador](bebedero_flotador.md) y el [nidal](nidal.md) |

**Propuesta para las tres mejoras** (el programador decide la forma final):

- Clase `MejoraData` (`data/mejora_data.gd`, un `.tres` por mejora en `data/mejoras/`):
  `id`, `nombre`, `instalacion` (`&"gallinero"`, `&"corral"` o vacío si sirve en las
  dos), `capacidad_comedero_extra: float`, `llena_bebedero: bool`,
  `noches_huevos: int`, `bienestar_extra: float`.
- `ItemData.mejora: MejoraData`. El objeto se compra o se fabrica, va a la mochila y se
  pone con E sobre el comedero, el bebedero o el gallinero. Se gasta al ponerlo.
- `InstalacionSim.mejoras: Array[StringName]`, que se guarda con la instalación, y
  funciones que suman los efectos (`capacidad_comedero()`, `tiene(&"flotador")`...).
- No se quitan en la Fase 1.

Pruebas: con tolva caben 20; sin tolva siguen cabiendo 5; la mejora se guarda y se
carga.

## Para el guionista

- **Don Aurelio** la vende: "Con eso las gallinas comen solas y usted duerme hasta las
  seis".
- **Doña Ruperta** desconfía: "En mis tiempos uno les daba de comer con la mano y las
  conocía por el nombre".
