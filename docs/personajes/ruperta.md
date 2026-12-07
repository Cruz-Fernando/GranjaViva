# Doña Ruperta

| | |
| --- | --- |
| id | `ruperta` |
| Edad | 70 |
| Vive | `casa_ruperta`, en la vereda |
| Trabaja | `quesera_ruperta` |
| Cumpleaños | Veranillo 18 |
| Romance | No |

## Quién es

Ruperta Gélvez tiene tres vacas criollas, una quesera pegada a la casa y fama de hacer el mejor queso campesino de Los Chorros. Es la mejor amiga de la abuela Inés desde la escuela y su rival en todo lo demás, sobre todo en el arequipe. Llevan cincuenta años discutiendo cuál de las dos lo hace mejor.

Viuda, sin hijos, tiene la casa llena de matas y de gatos. Es regañona y orgullosa, pero lo que más quiere es que alguien aprenda lo que ella sabe antes de que se le olvide.

## Cómo es con Diana: la maestra celosa

- Quiere ser **la que le enseña** a Diana. Las recetas de queso y arequipe se aprenden con ella, y cada una sube +4 de cariño.
- **Celos de maestra:** si Diana aprende una receta de lácteos de otra persona (Rosalba, Inés o un libro), le da celos 1: "Ah, ¿y ahora le enseña la panadera?".
- **La rivalidad con Inés:** en el Festival del Durazno las dos le piden a Diana que pruebe su arequipe y escoja el mejor. La que pierde queda con molestia 1. Si Diana dice que están iguales, las dos quedan con molestia 1, pero se ríen juntas al otro día.
- Mide a Diana por la calidad de la leche: le sube cariño cada vez que Diana le muestra leche de calidad excelente.

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 3 corazones (es amiga de la abuela) |
| Confianza inicial | 40 |
| Perdón | lento |
| Chisme | 0,7 |
| Celoso | 0,8 |
| Valora | tradición, trabajo, animales |
| Red | `ines`, `rosalba`, `efrain` |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Leche* de calidad excelente, *panela*, *flores silvestres* para sus matas | Huevos, maíz, *durazno*, *café tostado de la finca*, cuajada | *Queso campesino* comprado en tienda ("Eso es caucho") | *Arequipe de Inés* |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | No aplica: empieza en 40 |
| 30 a 59 | Traerle leche, ayudarle a voltear los quesos, llevarle un queso a Inés "sin decir que es mío" |
| 60 a 79 | Ordeñarle las vacas un día que no puede levantarse, cuidarle la quesera |
| 80 a 100 | Heredar su cuaderno de recetas |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 3 | 40 | `ruperta_visita` | Conoce a Diana: "Usted es la nieta de Inés. Tiene los mismos ojos de entrometida" |
| 3 | — | `ruperta_lucero` | Con la bandera `lucero_regalada`: Lucero pasó un tiempo en su potrero y le enseña a Diana a ordeñarla con higiene |
| 3 | — | `ruperta_cuajada` | Después de `ruperta_lucero`: le enseña la cuajada en la quesera (+4 de cariño, bandera `receta_cuajada`). Si Diana dice que la abuela ya le había contado, celos 1 |
| — | — | `ruperta_calostro` | Con la bandera `primer_parto`: el calostro el primer día (mamar hoy o tetero si la cría está floja), no se vende ni se hace queso con él. Sigue `ruperta_calostro_cuanto` si Diana pregunta cuánto |
| 4 | 45 | `ruperta_queso` | Abre la misión "El queso de Ruperta" |
| 6 | 55 | `ruperta_arequipe` | Le enseña el arequipe. Le hace jurar que no le dice a Inés el secreto de la receta |
| 8 | 65 | `ruperta_ramon` | El secreto |
| 10 | 80 | `ruperta_cuaderno` | Le entrega su cuaderno de recetas y la *paila de cobre* |

## Secreto

**Ruperta fue novia de Ramón**, el abuelo de Diana, antes de que él se casara con Inés. Por eso empezó la rivalidad del arequipe. Inés lo sabe, pero cree que Ruperta no sabe que ella sabe.

- Si Diana se lo cuenta a Rosalba, el chisme llega a Inés y las dos dejan de hablarse una semana. Ruperta queda con molestia 3. Al final se reconcilian solas con una escena (`ines_ruperta_paz`) en la que las dos se ríen de Ramón.
- Si Diana se lo guarda, a los 10 corazones Ruperta le pide que le diga a Inés que "el arequipe de ella también es bueno". Es lo más cerca de una disculpa en cincuenta años.

## Celos

Celos de maestra (ver arriba). También se pone celosa si Diana visita a Inés tres días seguidos y a ella no. "Como soy la vieja de la vereda…".

## Resentimiento y reconciliación

**Gesto:** llevarle leche de calidad excelente y pedirle que le enseñe algo. Nadie se le resiste a un alumno humilde.

## Horario

| Hora | Lunes a sábado | Miércoles | Domingo | Con lluvia |
| --- | --- | --- | --- | --- |
| 5:30 a 8:00 | `casa_ruperta` (ordeño) | Igual | Igual | Igual |
| 8:00 a 12:00 | `quesera_ruperta` | `casa_ruperta` (llega Inés de 9:00 a 14:00) | Chiva al pueblo | `quesera_ruperta` |
| 12:00 a 15:00 | `casa_ruperta` | `casa_ruperta` | `iglesia` 11:00, después `casa_ines` | `casa_ruperta` |
| 15:00 a 18:00 | `quesera_ruperta` | `quesera_ruperta` | `plaza` y chiva de vuelta | `quesera_ruperta` |
| 18:00 a 20:00 | `casa_ruperta` | Igual | Igual | Igual |

## Cómo habla

- Regaña para querer: "Venga para acá, que así no se voltea un queso".
- "Niña" a Diana; a Inés le dice "esa".
- Usa palabras viejas: "ahoritica", "dizque", "¡Virgen santa!".
- Cuando habla de Ramón se le suaviza la voz y enseguida se regaña a sí misma.

## En el juego

Escenas escritas en `data/dialogos/ruperta.json`: `ruperta_visita` (presentación, después del prólogo), `ruperta_lucero`, `ruperta_cuajada`, `ruperta_queso`, `ruperta_arequipe` y `ruperta_ramon`. Falta `ruperta_cuaderno` (10 corazones).

- Dato nuevo: fue novia de Ramón cuando tenía diecisiete años.
- `ruperta_lucero` enseña el ordeño higiénico: pezones lavados y secos con un trapo por vaca, despunte en un tarro oscuro para ver grumos (mastitis), sellador al terminar, y colar, tapar y enfriar la leche rápido. **Para validar con Diana.**
- Sus líneas también hablan de secar a Lucero unos dos meses antes del parto, del calostro (no se vende ni se hace queso con él), de dejarle un cuarto de la ubre a Aurora, del retiro de la leche de vacas con remedio y de las gallinas (baño de ceniza contra el piojillo, cáscara tostada y molida). **Para validar con Diana**; el secado todavía no existe en el juego.
- `ruperta_cuajada` enseña la cuajada: leche tibia como sale de la vaca, el cuajo que diga el sobre, media hora quieta, cortar cuando el cuchillo sale limpio, desuerar y salar; 3 L de leche buena por libra (4 de leche flaca) y el suero no va a la quebrada. **Para validar con Diana.** Como el juego no sabe si Diana trae leche, la escena sale el día después de `ruperta_lucero` (ver `docs/diseno/objetos/cuajada.md`).
- `ruperta_queso` abre la misión `queso_ruperta` ("El queso de Ruperta" de la historia). `ruperta_arequipe` deja la bandera `receta_arequipe_ruperta`.
- Banderas que ponen sus escenas: `ruperta_conocida`, `ruperta_lucero_vista`, `receta_cuajada`, `receta_arequipe_ruperta` y `ruperta_secreto_contado`.
- Banderas de otros que lee: `prologo_visto`, `lucero_regalada`, `primer_parto` y `gallinas_llegaron` (todavía nadie la pone).
- Charlas nuevas: ratas en el gallinero (tapar el grano, recoger huevos a diario, gato y no veneno; `primera_gallina`) y la culebra en la leña apilada.
