# Don Efraín

| | |
| --- | --- |
| id | `efrain` |
| Edad | 62 |
| Vive | `casa_efrain`, en la vereda |
| Trabaja | `casa_comunal` y `tablero_junta` |
| Cumpleaños | Veranillo 3 |
| Romance | No |

## Quién es

Efraín Rincón es presidente de la Junta de Acción Comunal de Los Chorros desde hace veinte años, porque nadie más se le mide. Tiene ganado de carne en la loma y una perra vieja que se llama Tarzana. Su esposa, Amparo, se fue a Bucaramanga a cuidar a los nietos, y él se quedó "mientras tanto" hace tres años.

Su hijo Wilmer se fue a la ciudad a los dieciocho y casi no llama. Desde entonces Efraín desconfía de los jóvenes que llegan de afuera: "Vienen, se toman la foto y se van". Es terco y orgulloso, pero cumple todo lo que promete y no deja tirada a ninguna familia de la vereda. Es el padrino de Mateo.

## Cómo es con Diana: la prueba

- Empieza desconfiando: **confianza 10**. Hablarle le da solo +1 de cariño en lugar de +2: "Hablar no cuesta nada".
- Lo que lo convence son los hechos: cada **aporte al Tablero de la Junta** le da +5 de confianza, y cada convite +6 (el doble de lo normal).
- Cuando la confianza pasa de 60, le entrega a Diana una copia de la llave de la casa comunal y le pide ser secretaria de la Junta.
- Con 80 de confianza le pide que **sea ella la que hable** en la reunión con Altamira del acto 3.

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 1 corazón |
| Confianza inicial | 10 |
| Perdón | lento |
| Chisme | 0,6 |
| Celoso | 0,4 |
| Valora | palabra, comunidad, trabajo |
| Red | `ines`, `ruperta`, `mateo` |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Café tostado de la finca*, *tamal*, *cuerda de fique* | Maíz, *panela*, *leche*, *queso campesino*, cuajada, plátano | *Flores silvestres* ("¿Y yo qué hago con eso?"), *miel* | *Plántula de pino* |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Llevar la razón de una reunión a un vecino, traerle sal mineralizada |
| 30 a 59 | Ayudarle a arreglar la cerca de la casa comunal, contar el ganado con él |
| 60 a 79 | Llevar el acta de la Junta, cuidarle el ganado mientras va a Bucaramanga |
| 80 a 100 | Hablar por la vereda frente a Altamira |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 1 | — | `efrain_junta` | Acto 1: Diana se presenta a la Junta. Le muestra el Tablero "a ver cuánto le dura" |
| 1 | — | `efrain_ahumador` | Después de `efrain_junta`: le pide como presidente no quemar los panales de monte (quedó en el acta) y le enseña el **ahumador**: lata con huecos, asa de alambre, fique o boñiga seca con pasto verde encima, humo blanco y frío. Pone la bandera `receta_ahumador`. Si Diana pregunta si él saca miel, se acuerda de Amparo (`efrain_ahumador_miel`) |
| 2 | 20 | `efrain_conteo` | Cuentan juntos el ganado de la loma. Diana ve una novilla que cojea; él cuenta que en la loma quedan cuatro familias de nueve |
| 3 | 25 | `efrain_nacimiento` | Acto 2: suben juntos al nacimiento de la quebrada y encuentran el monte talado |
| 5 | 45 | `efrain_wilmer` | Cuenta de su hijo. Por primera vez dice "usted no es como los otros" |
| 6 | 60 | `efrain_llave` | Le da la copia de la llave de la casa comunal (`da_objeto: llave_casa_comunal`) y le pide ser secretaria de la Junta. Pone la bandera `diana_secretaria_junta` |
| 7 | 60 | `efrain_oferta` | El secreto |
| 8 | 60 | `efrain_padrino` | Le pide que hable con Mateo, su ahijado, para que no se vaya "como Wilmer" |
| 9 | 80 | `efrain_palabra` | Le pide que hable en la reunión con Altamira |

## Secreto

**Altamira le ofreció comprarle la finca** y estuvo a punto de firmar: está cansado y quiere irse con Amparo. El papel sigue en su cajón.

- Si Diana se lo cuenta a Rosalba, la vereda se siente traicionada por su presidente. Efraín queda con molestia 3 y no sale de su casa durante tres días.
- Si Diana se lo guarda y completa el Proyecto del Acueducto, Efraín rompe el papel frente a ella.

## Celos

Si Diana habla con Saldaña **tres días seguidos**, le da celos 1: "¿Y ahora usted es de los de Altamira?".

## Resentimiento y reconciliación

**Gesto:** entregar un aporte al Tablero de la Junta y llegar a la siguiente reunión antes que él. Le dice: "Bueno. Por lo menos madruga".

## Horario

| Hora | Lunes a sábado | Domingo | Con lluvia |
| --- | --- | --- | --- |
| 5:00 a 8:00 | `loma_efrain` (ganado) | Igual | Igual |
| 8:00 a 12:00 | `casa_comunal` | Chiva al pueblo | `casa_comunal` |
| 12:00 a 14:00 | `casa_efrain` | `plaza` y `mercado` | `casa_efrain` |
| 14:00 a 17:00 | `vereda` (visita fincas, pasa por la `finca` los jueves) | `iglesia` 15:00, después `plaza` | `casa_efrain` |
| 17:00 a 19:00 | `tablero_junta` | Chiva a la vereda | `casa_comunal` |
| 19:00 a 22:00 | `casa_efrain`. Viernes: `cancha_tejo` | `casa_efrain` | `casa_efrain` |

## Cómo habla

- Lento, con autoridad de reunión: "Como presidente de la Junta le digo…".
- "Mija" solo cuando ya la quiere. Antes, "señorita".
- Frases de campo y de trabajo: "Eso no se arregla hablando, se arregla con pala".
- Cuando lo conmueven, carraspea y cambia de tema hacia el ganado.

## En el juego

- `efrain_ahumador` pone `receta_ahumador`: el código la usa para dar la receta del ahumador. Lo que dice del humo (blanco y frío, nunca llama), de dejar la cría y de correr a la quebrada si las abejas persiguen es **para validar con Diana**.
- Charlas nuevas: culebras en el rastrojo (las dos temporadas de lluvias), el zorro que escarba bajo la malla (`primera_gallina`), el avispero (verano grande) y el ahumador (`receta_ahumador`).
