# Encargos de los vecinos y Tablero de la Junta

**Estado:** en código (arte temporal). **Fase:** 1. **Pedido del usuario (08/12/2026):** "crea mejor gameplay": que cada día haya metas claras y cosas que hacer, con recompensa.

## Para qué sirve

Hasta ahora Diana sembraba, criaba y vendía, pero nadie le pedía nada: el pueblo era bonito y quieto. Los encargos le dan una razón para producir algo concreto en un plazo y para ir a ver a cada vecino; la Junta le da una meta grande para toda la vereda.

## El panel de objetivos

Arriba a la derecha, bajo el reloj y el estado (en la zona libre de 134 x 110 px que deja el HUD), hay un panelito de papel que dice qué hacer: los encargos aceptados con lo que falta ("Rosalba: Huevo 4/12 · quedan 2 días", en verde cuando ya lleva todo), quién está pidiendo algo y hasta 3 objetivos de la historia ("Arregle la cerca del corral (2/4 tramos)", "Compre su primera gallina donde Don Aurelio"...). Con **O** se pliega. Al cumplir un objetivo suena el lápiz y el HUD lo avisa ("¡Objetivo cumplido! La cerca del corral quedó arreglada.").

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

## Tablero de la Junta

La meta grande de la vereda ([historia](../historia.md#proyectos-de-la-junta)). El tablero está en la pared de la casa comunal y se lee con E. Hasta que Don Efraín se lo explica (su escena `efrain_junta`, bandera `tablero_junta_abierto`) solo dice que hay que hablar con él.

**Cómo se aporta:** cada proyecto pide tres objetos y Duraznos. En el tablero, E sobre una fila aporta todo lo que Diana lleve de ese objeto (nunca más de lo que falta) o 50 Dz. El primer aporte deja la bandera `junta_primer_aporte`. Con el último aporte la Junta lo termina: queda la bandera del proyecto, sube +2 de cariño con todos los vecinos que Diana conoce y +5 con Efraín, y el HUD lo anuncia ("¡La Junta terminó el puente colgante! Ya se puede subir al bosque de niebla.").

### Los proyectos de hoy

Todos para validar con Diana. La historia pide tablas, guaduas, fique, árboles nativos o postes, que todavía no existen en el juego: se cambiaron por lo que Diana ya puede conseguir (leña, fibra, piedra, cercas, compost).

| Proyecto | Pide | Sale | Cambia el mundo |
| --- | --- | --- | --- |
| El puente colgante | 30 de leña, 20 de fibra, 10 piedras, 250 Dz (unos 410 Dz) | con el tablero abierto | **se abre el bosque de niebla** |
| Arreglar el camino real | 40 piedras, 10 de camino de piedra, 10 de leña, 250 Dz (unos 400) | con el puente | **el cajón de envío paga el 90 %** en vez del 80 % |
| La Reserva del nacimiento | 12 cercas, 10 de compost, 20 de leña, 350 Dz (unos 530) | con el puente | **se abre el páramo** |
| La antena de Fernando | 20 piedras, 12 huevos, 10 de leña, 500 Dz (unos 720) | con el camino real | Fernando empieza a pedir cosas para la ciudad (su encargo de 24 huevos) |

El tablero muestra dos proyectos a la vez; los demás salen como "Después: ...".

### Las zonas altas, cerradas (decisión)

El bosque y el páramo se cierran hasta que se terminen sus proyectos: era simple (dos datos nuevos en la puerta, `requiere_bandera` y `aviso_cerrada`) y no rompe nada, porque hoy esos dos mapas solo tienen paisaje (árboles, frailejones, niebla y mariposas: nada que Diana necesite). Las pruebas de puertas los prueban abiertos y también cerrados. Si Diana pisa la salida cerrada, el HUD dice "El puente colgante de la quebrada está caído. La Junta lo quiere volver a colgar: mire el tablero de la casa comunal."

**Para validar con el usuario:** una partida vieja que ya había subido al bosque lo encuentra cerrado otra vez hasta hacer el puente.

### Para el programador

- Datos: `data/junta/*.tres` (`ProyectoData`). Para agregar un proyecto basta con el `.tres`; si abre una zona, se pone su bandera en la `Puerta`.
- Lógica: `JuntaSim` (`sim/junta_sim.gd`); en el juego, `Metas` (aportar, terminar, guardar). Ver [API_SISTEMAS](../API_SISTEMAS.md#tablero-de-la-junta).
- Pruebas: `tests/test_junta_sim.gd` y `herramientas/pruebas_juego/prueba_junta.gd` (juega el puente entero y sube al bosque).

### Para el guionista

- Al terminar cada proyecto queda `proyecto_<id>_hecho` (`proyecto_puente_colgante_hecho`, `proyecto_camino_real_hecho`, `proyecto_reserva_nacimiento_hecho`, `proyecto_antena_hecho`): sirve en `cond` para que los vecinos y la radio lo comenten.
- `junta_primer_aporte` queda con el primer aporte.

## Lo que se nota al cumplir

Para que cumplir se sienta en el pueblo, no solo en la plata:

- **Los vecinos lo comentan** en su charla (líneas con `cond` de bandera): Rosalba por los huevos (`encargo_rosalba_huevos_cumplido`), Aurelio por las papas, la abuela Inés por el primer encargo (`primer_encargo_cumplido`), Efraín por el primer aporte y por el puente, Yeison por el camino real, Julián por la Reserva y Fernando por la antena.
- **La radio lo anuncia** como noticia: el primer encargo cumplido y cada proyecto terminado (`data/radio/radio.json`).
- **Regalos de la Junta:** el puente colgante deja 10 semillas de maíz y la Reserva 8 de pasto de corte (Don Efraín se las da "de parte de la Junta, por ayudar"). Además cada proyecto sube +2 de cariño con todos los vecinos conocidos y +5 con Efraín.

## La feria de fin de temporada

El último día de cada temporada (el 28) hay feria en Los Chorros. Esa mañana el HUD lo avisa, la radio lo recuerda y el panel de objetivos dice "Hoy es la feria: lleve 5 de un producto de su finca a Don Efraín". Si Diana le habla a Efraín con 5 de un mismo producto de su finca (huevos, leche, cuajada, fríjol, maíz, papa, fresa, plátano, miel o trucha), él la premia: la Junta se los compra al **150 %** del precio de la tienda (con varios, se lleva el que más vale), sube +3 de cariño con él y quedan las banderas `feria_<año>_<temporada>_ganada` y `feria_ganada`. Una vez por feria. Números en `data/encargos/encargos.tres` (grupo "Feria de fin de temporada"), para validar con Diana.

Es la versión pequeña de las fiestas de la historia (San Isidro, la Feria ganadera, la de la trucha): un solo jurado y un solo premio, sin puestos ni concurso entre vecinos. Pruebas en `tests/test_feria.gd`.
