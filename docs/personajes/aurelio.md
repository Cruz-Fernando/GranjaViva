# Don Aurelio

| | |
| --- | --- |
| id | `aurelio` |
| Edad | 58 |
| Vive | Cuarto de atrás de `tienda_aurelio` |
| Trabaja | `tienda_aurelio` |
| Cumpleaños | Verano grande 15 |
| Romance | No |
| Fase | 1 (MVP) |

## Quién es

Aurelio Quintero heredó la tienda de su papá, que la heredó del suyo. Vende de todo: semillas, herramientas, panela, velas, cuadernos y remedios para animales. Lleva cuarenta años anotando el fiado en un cuaderno de tapa roja que nadie más puede leer.

Es hablador, negociante y desconfiado con la plata, pero generoso con la gente que le cumple. Lee el periódico atrasado que le trae Yeison y se cree el mejor informado del pueblo, cosa que Rosalba le discute todos los días. Le arrienda a Fernando el cuarto de arriba de la tienda.

## Cómo es con Diana: el regateo y los celos de negocio

- **Precios según el cariño**, como dice el [sistema](relaciones.md#por-cariño). Él lo dice en voz alta: "A usted se lo dejo en tanto, pero no le cuente a nadie".
- **Regatear:** en la tienda Diana puede pedir rebaja una vez al día. Gana si tiene 4 corazones o más (o con suerte desde 2), y esa compra le sale 10 % más barata. Si regatea dos veces el mismo día, Aurelio queda con molestia 1.
- **Celos de negocio:** si en una semana Diana le vende más a la cooperativa o al mercado que a él, le da celos 1. "¿Y ahora ya no me trae nada a mí?".
- **Fiado:** con confianza 60 le fía hasta 500 Dz. Si Diana no paga en 14 días, molestia 2 y −15 de confianza.
- Publica los encargos del tablero de la tienda. Con más confianza, los encargos pagan mejor.

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 1 corazón |
| Confianza inicial | 20 |
| Perdón | normal ("Cuentas claras, amistades largas") |
| Chisme | 0,8 |
| Celoso | 0,6 |
| Valora | negocio, palabra, trabajo |
| Red | `rosalba`, `yeison`, `fernando` |
| Ánimo propio | No |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Mermelada de durazno*, *durazno* de calidad excelente, *almojábanas* | Huevos, maíz, fríjol, *panela*, cosechas de calidad buena, plátano | Cosechas de calidad corriente ("¿Y esto quién me lo compra?"), *flores silvestres* | *Trucha* (no soporta el olor a pescado) |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Encargos del tablero: 10 de maíz, 5 de fríjol, huevos |
| 30 a 59 | Cuidarle la tienda una hora mientras almuerza (Diana vende por él), llevar un pedido a la vereda |
| 60 a 79 | Ser su proveedora fija de huevos: un pedido cada lunes con mejor precio. Fiado |
| 80 a 100 | Decidir si vende la tienda (ver secreto) |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 0 | — | `aurelio_primera_compra` | Primera visita: le vende semillas "con precio de bienvenida" y le enseña el tablero de encargos |
| — | — | `aurelio_miel` | Con la bandera `receta_ahumador`, en la tienda: le ofrece comprarle la miel de monte, limpia, colada y en frasco de vidrio. Si Diana pregunta por Lucía, sigue `aurelio_miel_lucia` |
| 3 | 30 | `aurelio_cuaderno_rojo` | Le muestra el cuaderno del fiado: ahí está la deuda del abuelo Ramón, perdonada hace años |
| 5 | 45 | `aurelio_tienda_sola` | Le pide cuidarle la tienda. Abre el favor de ayudas |
| 7 | 60 | `aurelio_deuda` | El secreto |
| 9 | 80 | `aurelio_decision` | Favor de vida: vender o quedarse |

## Secreto

**Está endeudado con el banco** desde que remodeló la tienda, y **Altamira le ofreció comprarle el local** para poner una oficina. No le ha contado ni a Rosalba.

- Si Diana se lo cuenta a Rosalba, Aurelio queda con molestia 3, y durante una semana sube los precios un 25 % "porque toca".
- Favor de vida: con confianza 80, Aurelio le pide consejo. Si Diana es su proveedora fija y la Plaza de mercado de la Junta está completa, la tienda se salva y él no vende. Si no, aguanta "hasta el otro año".

## Celos

**Celos de negocio** (ver arriba). Se le pasan si Diana le vende algo de calidad buena o excelente.

## Resentimiento y reconciliación

**Gesto:** pagarle todo lo que le debe y comprarle algo de 100 Dz o más el mismo día. Saca el cuaderno rojo, tacha el nombre de Diana y dice: "Borrón y cuenta nueva".

## Horario

| Hora | Lunes a sábado | Martes y viernes | Domingo | Festival |
| --- | --- | --- | --- | --- |
| 6:00 a 7:00 | `tienda_aurelio` (atrás) | Igual | `tienda_aurelio` (atrás) | `tienda_aurelio` (atrás) |
| 7:00 a 12:00 | `tienda_aurelio` | Igual | `tienda_aurelio` (día de mercado) | En el festival |
| 12:00 a 13:00 | `tienda_aurelio` (atrás, almuerza) | Igual | `tienda_aurelio` | En el festival |
| 13:00 a 19:00 | `tienda_aurelio` | Igual | `iglesia` 13:00 a 14:00, después `plaza` | En el festival |
| 19:00 a 21:00 | `plaza` | `cancha_tejo` | `tienda_aurelio` (atrás) | En el festival |
| 21:00 | `tienda_aurelio` (atrás) | Igual | Igual | Igual |

La tienda abre de 7:00 a 19:00 y cierra en los festivales. Con lluvia no cambia nada: "La plata no se moja".

## Cómo habla

- Rápido y con números: "Eso le sale en 45, pero porque es usted".
- "Mi señora", "mi reina", "patrona" para Diana; nunca "mija".
- Dichos de negocio: "El que fía no cobra", "Cuentas claras".
- Comenta las noticias del periódico atrasado como si fueran de hoy.
- Cuando está celoso, se hace el ofendido de forma teatral.

## En el juego

- Líneas de vender lo nuevo de la Fase 1 en `data/dialogos/aurelio.json`: regadera de zinc y kit de flotador (charla con `lugar: tienda_aurelio`), colino (`colinos_regalados`, la pone `ines_colinos`), comedero de tolva (`gallinas_llegaron`), cuajo y cuajada (`receta_cuajada`, la pone `ruperta_cuajada`). Tres líneas de tipo `tienda` con peso 0,5 para que salgan de vez en cuando al abrir la tienda sin tapar las del precio según el cariño.
- Banderas de otros que lee: `colinos_regalados`, `receta_cuajada` y `gallinas_llegaron` (todavía nadie la pone; otros diálogos usan `primera_gallina` para lo mismo: hay que unificarlas o poner las dos cuando llega la primera gallina).
- `aurelio_miel` (bandera `receta_ahumador`, en `tienda_aurelio`) dice que compra la miel de monte; el precio lo pone el objeto `miel`. Charlas nuevas: la miel (`receta_ahumador`) y su ojo hinchado por tumbar un avispero (verano grande, lo cuentan también Rosalba y la radio).
