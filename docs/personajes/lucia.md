# Lucía ♥

| | |
| --- | --- |
| id | `lucia` |
| Edad | 26 |
| Vive | `casa_lucia`, en la vereda |
| Trabaja | `colmenas`; también poliniza en `huertos_durazno` |
| Cumpleaños | Veranillo 7 |
| Romance | Sí |

## Quién es

Lucía Mantilla aprendió las abejas de su abuelo Toño, que le dejó el apiario cuando murió. Nunca se fue de la vereda y nunca quiso. Sabe el nombre de cada flor y de cada pájaro. Les canta a las abejas cuando abre las colmenas, porque dice que así se calman.

Es tranquila, cálida y muy terca con todo lo que tenga que ver con la naturaleza. Con la gente es tímida y se cansa rápido, por eso prefiere estar en el apiario. Es amiga de infancia de Mateo y de Julián.

## Cómo es con Diana: su ánimo sigue a las abejas

- **Valora la naturaleza más que nadie.** Las acciones de Diana en la finca le suben o bajan cariño aunque no hable con ella: sembrar árboles nativos o flores +2, hacer una cerca viva +2, usar *veneno para plagas* −3 y molestia 1.
- **Tiene un ánimo propio, triste:** se prende cuando sus abejas están mal (en la misión "Las abejas se fueron" y en Verano grande sin flores). Mientras está triste, no acepta coqueteo, pero un regalo de flores vale el doble.
- **Le enseña** abejas y polinización. Con una colmena propia, los cultivos de Diana cerca del apiario rinden más.
- **Celos callados:** no reclama, se aleja. Si está celosa, se queda en el apiario y no va a la panadería.

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 1 corazón |
| Confianza inicial | 20 |
| Perdón | normal |
| Chisme | 0,3 |
| Celoso | 0,4 |
| Valora | naturaleza, animales, tradición |
| Red | `mateo`, `julian`, `ines` |
| Ánimo propio | triste |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Flores silvestres*, *orquídea*, *plántula nativa* | *Durazno*, frutas, huevos, *café tostado de la finca*, plátano | *Panela* ("¿Panela, a la que tiene miel?") | *Veneno para plagas*, *plántula de pino* |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Traerle flores, contarle si vio abejas en la finca |
| 30 a 59 | Ayudarle a cosechar miel, sembrar flores alrededor del apiario |
| 60 a 79 | Cuidar las colmenas mientras va al municipio, hablar con el vecino del insecticida |
| 80 a 100 | Ayudarle a decirle al pueblo lo de las Chorritas (ver secreto) |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 1 | — | `lucia_apiario` | Diana llega sin velo y Lucía le presta el suyo sin decir nada |
| 3 | 30 | `lucia_abejas_se_fueron` | Abre la misión "Las abejas se fueron" |
| 5 | 40 | `lucia_canto` | Diana la oye cantarles a las abejas. Le da pena, pero le enseña la canción |
| 6 | 45 | `lucia_cita` | Romance: la invita a ver las flores del durazno al amanecer. Si Diana dice que sí, pasan a Saliendo |
| 7 | 60 | `lucia_chorritas` | El secreto |
| 8 | 60 | `lucia_declaracion` | Romance: en la Siembra comunitaria siembran un árbol juntas |
| 8 | 50 | `lucia_abuelo_tono` | En el aniversario de la muerte de Toño, le cuenta que a las abejas hay que contarles las cosas importantes |
| 10 | 80 | `lucia_propuesta` | Con la *ruana tejida* y siendo novias |

## Secreto

**Lucía ve a las Chorritas desde niña**, entre las flores del apiario. Nunca lo dijo porque se burlaban de su abuelo por decir lo mismo.

- Si Diana se lo cuenta a Rosalba, el pueblo se ríe "de la loca de las abejas". Lucía queda con molestia 3 y triste. Cuando aparecen las Chorritas de verdad en el acto 2, el pueblo le pide perdón y la molestia se borra.
- Si Diana se lo cuenta a Inés (no a Rosalba), se abre la escena `lucia_ines_chorritas`, en la que las dos se dan cuenta de que vieron lo mismo. Sube +5 de cariño con las dos.

## Resentimiento y reconciliación

**Gesto:** sembrar cinco *flores silvestres* junto a las colmenas. Lucía no dice nada, pero al día siguiente hay un frasco de miel en la puerta de la finca.

## Horario

| Hora | Lunes a sábado | Domingo | Con lluvia |
| --- | --- | --- | --- |
| 5:30 a 7:00 | `casa_lucia` | Igual | Igual |
| 7:00 a 11:00 | `colmenas` | Chiva al pueblo | `casa_lucia` (las abejas no salen) |
| 11:00 a 14:00 | `huertos_durazno` (martes y jueves); el resto, `colmenas` | `mercado` (vende miel) | `casa_lucia` |
| 14:00 a 17:00 | `colmenas` | `mercado` | `casa_lucia` |
| 17:00 a 19:00 | `cascadas` | Chiva a la vereda | `casa_lucia` |
| 19:00 a 21:00 | `casa_lucia` | `casa_lucia` | `casa_lucia` |

## Cómo habla

- Pocas palabras, suaves, con pausas.
- Habla de las abejas como personas: "Hoy están bravas, no las moleste".
- Le dice "Diana" siempre, y "vecina" cuando bromea.
- Cuando algo de la naturaleza la indigna, habla claro y fuerte, y se sorprende de sí misma.

## En el juego

- Charlas nuevas de abejas de monte: no quemar ni fumigar los panales, no manotear y meterse a la quebrada si persiguen, los enjambres de verano grande y de veranillo (se pueden pasar a una colmena), las avispas (pican y vuelven) y sacar solo la miel de la orilla (`receta_ahumador`). **Para validar con Diana.**
