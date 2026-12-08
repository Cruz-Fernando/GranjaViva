# Encargos de los vecinos y Tablero de la Junta

**Estado:** en código (arte temporal). **Fase:** 1. **Pedido del usuario (08/12/2026):** "crea mejor gameplay": que cada día haya metas claras y cosas que hacer, con recompensa.

## Para qué sirve

Hasta ahora Diana sembraba, criaba y vendía, pero nadie le pedía nada: el pueblo era bonito y quieto. Los encargos le dan una razón para producir algo concreto en un plazo y para ir a ver a cada vecino; la Junta le da una meta grande para toda la vereda.

## El panel de objetivos

Arriba a la derecha, bajo el reloj, hay un panelito de papel que dice qué hacer: los encargos aceptados con lo que falta ("Rosalba: Huevo 4/12 · quedan 2 días", en verde cuando ya lleva todo), quién está pidiendo algo y hasta 3 objetivos de la historia ("Arregle la cerca del corral (2/4 tramos)", "Compre su primera gallina donde Don Aurelio"...). Con **O** se pliega. Al cumplir un objetivo suena el lápiz y el HUD lo avisa ("¡Objetivo cumplido! La cerca del corral quedó arreglada.").

Los objetivos están en `data/objetivos/historia.json` y salen de las banderas que ya existen. Los puede escribir el guionista: texto de 60 letras como mucho, `aviso` al cumplirlo y las condiciones `cuando` y `hecho`.

## Encargos de los vecinos

Un vecino pide algo concreto (`favor_pide` de [relaciones](../personajes/relaciones.md)): "Rosalba busca una docena de huevos en 3 días, paga 150 Dz".

**Cómo llega un pedido**

- Cada mañana, si hay menos de 2 pedidos publicados, llega uno nuevo con probabilidad 0,7, de un vecino que no tenga otro pedido ni otro encargo y que pida algo que Diana ya puede producir (la `requiere_bandera` de cada encargo: huevos solo con `primera_gallina`, leche con `lucero_regalada`...). El HUD avisa "Rosalba pide una docena de huevos: háblele o mire el tablero de la tienda".
- Se anuncia en la **radio** (después de la noticia: "Razón para la vereda: Rosalba busca una docena de huevos en 3 días, y paga 150 Duraznos...") y sale en el **tablero de encargos** de la tienda de Don Aurelio.
- Un pedido sigue publicado 3 días. Si nadie lo acepta, se quita.

**Cómo se acepta:** hablándole al vecino (él mismo lo pide: "Cuente conmigo" o "Hoy no puedo") o en el tablero de la tienda (E). También una escena de la historia puede abrirlo con el efecto `abre_encargo`: la de Rosalba cuando llegan las gallinas (`rosalba_primer_encargo`). **Máximo 3 encargos aceptados a la vez.**

**Cómo se entrega:** hablándole al vecino con lo pedido en la mochila. Diana dice "Aquí le traigo una docena de huevos, como quedamos" y él da las gracias (su línea `favor_gracias`). Se quitan los objetos, paga, sube +5 de cariño y +8 de confianza y queda con gratitud. Algunos dan un regalo (la abuela no paga: da 3 plántulas de fresa).

**Si vence** (pasa el plazo sin entregarlo): −3 de cariño, −10 de confianza y molestia 1, como dice [relaciones](../personajes/relaciones.md). La próxima vez que Diana le hable, el vecino se lo reclama con su línea `favor_vencido`, una sola vez. Después de cumplirse, vencer o rechazarse, ese vecino espera 5 días para pedir lo mismo.

**El plazo:** con 3 días, si Diana lo acepta el lunes lo puede entregar hasta el jueves; el viernes amanece vencido.

### Los encargos de hoy

Todos para validar con Diana. Un encargo paga entre el 110 y el 125 % de la tienda ([economía](economia.md)), salvo el de Rosalba, que quedó en 150 por decisión del usuario.

| Encargo | Quién | Qué | Plazo | Paga | Desde |
| --- | --- | --- | ---: | ---: | --- |
| `rosalba_huevos` | Rosalba | 12 huevos | 3 | 150 | `primera_gallina` |
| `ines_huevos` | Abuela Inés | 6 huevos | 4 | 3 plántulas de fresa | `primera_gallina` |
| `ruperta_leche` | Doña Ruperta | 4 litros de leche buena | 4 | 100 | `lucero_regalada` |
| `efrain_lena` | Don Efraín | 15 de leña | 3 | 75 | `efrain_junta_vista` |
| `aurelio_papa` | Don Aurelio | 6 papas | 5 | 290 | `aurelio_conocido` |
| `aurelio_maiz` | Don Aurelio | 6 mazorcas | 6 | 360 | `aurelio_conocido` |
| `camila_pasto` | Dra. Camila | 12 de pasto de corte | 3 | 145 | `prologo_visto` |
| `marleny_guayabas` | Profe Marleny | 6 guayabas | 4 | 90 | `marleny_conocida` |
| `lucia_mora` | Lucía | 8 moras | 4 | 145 | `lucia_conocida` |
| `julian_frijol` | Julián | 6 de fríjol | 5 | 255 | `julian_conocido` |
| `yeison_platano` | Yeison | 8 plátanos | 5 | 240 | `colinos_regalados` |
| `fernando_pedido_ciudad` | Fernando | 24 huevos | 5 | 340 | `proyecto_antena_hecho` (la antena de la Junta) |

**Lo que no entró:** "que Camila vacune o desparasite" necesita vacunas en el juego, que todavía no existen. Queda en [PENDIENTES](../PENDIENTES.md).

### Para el programador

- Datos: `data/encargos/encargos.tres` (`EncargosData`: máximo de aceptados, de publicados, probabilidad, días publicado y días para repetir) y un `EncargoData` por encargo en `data/encargos/pedidos/` (`id`, `vecino`, `objeto`, `cantidad`, `que`, `plazo`, `pago`, `texto_pide`, `requiere_bandera`, `regalo`, `regalo_cantidad`, cariño y confianza al cumplir y al vencer). Para agregar uno basta con el `.tres`.
- Lógica: `EncargosSim` (`sim/encargos_sim.gd`), con pruebas en `tests/test_encargos_sim.gd`.
- Juego: el autoload `Metas` (`autoload/metas.gd`) la une con la mochila, el dinero y los vecinos. Ver [API_SISTEMAS](../API_SISTEMAS.md#metas-encargos-junta-y-objetivos).

### Para el guionista

- `texto_pide` de cada encargo lo dice el vecino al pedirlo (marcas `{que}`, `{plazo}`, `{pago}` y `{diana}`; máximo 120 letras ya cambiadas).
- Las gracias y el reclamo salen de las líneas `favor_gracias` y `favor_vencido` de cada vecino. Si no tiene, dice una frase de respaldo.
- Una escena puede abrir un encargo con el efecto `"abre_encargo": "rosalba_huevos"` (el revisor comprueba que exista).
- Al cumplir un encargo queda la bandera `encargo_<id>_cumplido` (por ejemplo `encargo_rosalba_huevos_cumplido`) y `primer_encargo_cumplido`, para que los vecinos y la radio lo comenten.
