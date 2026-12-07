# Rosalba

| | |
| --- | --- |
| id | `rosalba` |
| Edad | 45 |
| Vive | Cuarto de atrás de `panaderia_mogolla` |
| Trabaja | `panaderia_mogolla`; los domingos también en `mercado` |
| Cumpleaños | Primeras lluvias 2 |
| Romance | No |

## Quién es

Rosalba Peña tiene la panadería La Mogolla, que abre a las cinco de la mañana y huele a pan desde la plaza. Su esposo Hernán trabaja en los huertos de durazno y su hija Yuli, de 16, estudia en el colegio del municipio. Arriba de la panadería arrienda dos cuartos, donde se queda el Ing. Saldaña cuando viene.

Es alegre, generosa, curiosa y la mejor informada del pueblo, aunque Don Aurelio diga lo contrario. No es mala: el chisme para ella es cuidar a la gente, saber quién está enfermo, quién necesita y quién se peleó. Pero no sabe guardar nada.

## Cómo es con Diana: la versión de Rosalba

- **Es el centro del chisme** del [sistema de relaciones](relaciones.md#el-chisme). Lo que Diana haga llega a todos por ella, y lo cuenta según cómo le cae Diana.
- **Contarle cosas:** Diana puede contarle una noticia de su finca una vez al día (un parto, una cosecha buena): +2 de cariño. Contarle un secreto ajeno: +15, pero con consecuencias para el dueño.
- **Ella también le cuenta:** con 4 corazones le avisa de lo que viene ("Dicen que Altamira llega el lunes"). Con 6 corazones, cuando Diana pregunta "¿Qué se dice de mí?", le dice quién está bravo con ella y por qué. Es la forma en que el jugador se entera de las molestias y los celos sin ver números.
- **Celos:** se pone celosa si se entera de algo importante de Diana por otro (que es novia de alguien, que ganó la feria) y no por ella misma. "¡Y yo enterándome por Aurelio!".

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 2 corazones |
| Confianza inicial | 20 |
| Perdón | rápido |
| Chisme | 1,0 |
| Celoso | 0,5 |
| Valora | comunidad, novedad |
| Red | `aurelio`, `ruperta`, `marleny`, `yeison`. Las noticias le llegan a ella de todos |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| Huevos de calidad excelente, *durazno*, *arequipe* | *Leche*, maíz, *miel*, *flores silvestres*, cuajada | *Pan de Vega Caliente* | *Mineral* de la cueva ("¿Y esto se come?") |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Encargos de huevos, leche o durazno para el pan |
| 30 a 59 | Cuidarle el horno media hora, repartir pan a la casa de Inés y a la de Marleny |
| 60 a 79 | Recibir a un huésped de los cuartos, prestarle huevos un día que no le llegaron |
| 80 a 100 | Hablar con Yuli (ver secreto) |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 2 | — | `rosalba_bienvenida` | Le regala una mogolla y le cuenta, en dos minutos, la vida de medio pueblo |
| 4 | 30 | `rosalba_aviso` | Primer aviso de lo que viene. Abre la opción "¿Qué se dice de mí?" a los 6 corazones |
| 6 | 45 | `rosalba_horno` | Le enseña a hacer mogollas. Receta |
| 8 | 60 | `rosalba_yuli` | El secreto |
| 10 | 80 | `rosalba_yuli_decide` | Favor de vida |

## Secreto

Lo que nunca cuenta es que **tiene miedo de que Yuli se vaya a estudiar a la ciudad y no vuelva**, como todos. Está ahorrando para la universidad de su hija con una mano y deseando que no se vaya con la otra.

- Este secreto no se puede contar: si Diana intenta contarle a la propia Rosalba un secreto de otra persona después de saber el suyo, Rosalba le pregunta "¿Usted contaría lo mío también?" y Diana puede retractarse.
- Favor de vida: con confianza 80, Rosalba le pide a Diana que hable con Yuli. Diana le cuenta su propia historia: se fue y volvió. Yuli decide estudiar zootecnia "para volver como Diana".

## Resentimiento y reconciliación

**Gesto:** traerle una noticia fresca y una docena de huevos. Rosalba no aguanta las ganas de saber.

## Horario

| Hora | Lunes a sábado | Domingo | Con lluvia |
| --- | --- | --- | --- |
| 5:00 a 12:00 | `panaderia_mogolla` | `mercado` (puesto de pan) | `panaderia_mogolla` |
| 12:00 a 14:00 | `panaderia_mogolla` (atrás) | `iglesia` 11:00, después `mercado` | Igual |
| 14:00 a 19:00 | `panaderia_mogolla` | `plaza` | `panaderia_mogolla` |
| 19:00 a 21:00 | `plaza`, banca de la ceiba. Martes: `cancha_tejo` con Hernán | `panaderia_mogolla` (atrás) | `panaderia_mogolla` (atrás) |

## Cómo habla

- Rápido y sin pausa: "¿Supo? No, ¿cómo va a saber? Venga le cuento".
- "Mi amor", "corazón", "mamita" para todos.
- Baja la voz para el chisme aunque no haya nadie.
- Siempre ofrece algo de comer en la misma frase que una noticia.

## En el juego

Escenas escritas en `data/dialogos/rosalba.json`: `rosalba_bienvenida` (presentación, después del prólogo), `rosalba_aviso`, `rosalba_horno`, `rosalba_yuli` y `rosalba_yuli_decide`, con los corazones y la confianza de la tabla de arriba.

- Datos nuevos de su historia: la panadería y la receta de la mogolla eran de su mamá; Rosalba la volvió a abrir cuando nació Yuli, con un horno de barro y fiado. Ahorra para la universidad de Yuli en una alcancía detrás del horno desde que la niña tenía cinco años.
- `rosalba_aviso` todavía no nombra a Altamira: habla de la quebrada que baja y de "dos señores de camioneta" que preguntan por fincas, para que sirva antes del acto 2.
- `rosalba_horno` deja la bandera `receta_mogollas` (para cuando haya cocina). `rosalba_yuli_decide` abre la misión `hablar_con_yuli`.
- Banderas que ponen sus escenas: `rosalba_conocida`, `rosalba_aviso_visto`, `receta_mogollas` y `rosalba_secreto_contado`.
- Banderas de otros que lee: `prologo_visto`, `gallinas_llegaron` (todavía nadie la pone), `lucero_regalada`, `primer_parto`, `altamira_llego` y `fernando_llego`.
- Charlas nuevas: el avispero de Don Aurelio (verano grande) y el zorro de doña Fanny (`primera_gallina`).
