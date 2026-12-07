# Abuela Inés

| | |
| --- | --- |
| id | `ines` |
| Edad | 74 |
| Vive | `casa_ines`, la casa azul junto a la iglesia |
| Cumpleaños | Primeras lluvias 20 |
| Romance | No |
| Fase | 1 (MVP) |

## Quién es

Inés Valentina Pabón nació en la Finca La Esperanza y la trabajó cincuenta años con su esposo Ramón, que murió hace ocho. Crió allá a Gloria, la mamá de Diana, que se fue a estudiar a la ciudad y nunca volvió a vivir en el campo. Cuando las rodillas ya no le dieron para subir al potrero, Inés bajó al pueblo, a la casa azul que era de su mamá. La finca se fue enmontando y ella se lo reprocha todos los días.

Sabe de remedios, cocina como nadie y cuenta los cuentos de las Chorritas, los espíritus del agua que vio de niña en el primer chorro. Nadie le creyó nunca, y ella dejó de insistir. Escribió la carta a Diana porque Diana es la única de la familia que preguntaba por los animales.

## Cómo es con Diana: la abuela que se preocupa

- Es la única que **empieza queriéndola** (8 corazones) y **nunca baja de 4 corazones**, haga lo que haga Diana. Una abuela se enoja, pero no deja de querer.
- Tiene un ánimo propio, **preocupada**, que se prende cuando Diana trasnocha pasada la medianoche, cuando un animal lleva 2 días enfermo sin tratamiento, o cuando Diana pasa 5 días sin visitarla.
- Cuando está preocupada, al día siguiente manda con Yeison un remedio o un portacomidas, o aparece en la finca a las 9 "de pasada".
- Le enseña recetas y remedios. Algunos remedios sirven y otros no, y eso choca con la Dra. Camila (ver [tensiones](README.md#tensiones-entre-personajes)).
- Con más cariño cuenta más de la familia: el abuelo Ramón, la mamá de Diana de niña, las Chorritas.

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 8 corazones (mínimo 4, nunca baja de ahí) |
| Confianza inicial | 70 |
| Perdón | rápido |
| Chisme | 0,2: "La gente habla por no estar callada" |
| Celoso | 0,2 |
| Valora | tradición, animales, comunidad |
| Red | `ruperta`, `efrain`, `rosalba` |
| Ánimo propio | preocupada |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Café tostado de la finca*, *almojábanas*, *hierbabuena* | Huevos, *leche*, *queso campesino*, *durazno*, *panela*, maíz, fríjol, cuajada, plátano | *Gaseosa*, *paquete de galletas* ("cosas de paquete") | *Plántula de pino* |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | No aplica: empieza en 70 |
| 30 a 59 | Traerle huevos o leche de la finca, llevarle un recado a Ruperta |
| 60 a 79 | Acompañarla a misa del domingo, cuidarle la casa cuando va a la vereda, probar un remedio en un animal |
| 80 a 100 | Convencerla de operarse los ojos (ver secreto) |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 8 | — | `ines_llegada` | Prólogo: el termo de agua de panela en la plaza, las llaves y la libreta |
| — | — | `ines_encargo_corral` | Misión de la historia (Acto 1): después del prólogo le encarga arreglar los 4 tramos caídos de la cerca del corral viejo. Abre la misión `cerca_corral` |
| — | — | `ines_regala_lucero` | Con la bandera `corral_arreglado`, una sola vez: le regala a Lucero, Blanco Orejinegro preñada, que Ruperta le cuidaba (efecto `da_animal`) |
| — | — | `ines_colinos` | Después de `ines_encargo_corral`, en la casa azul: le regala 2 colinos de plátano hartón de la mata del bisabuelo (`da_objeto: colino_platano` con `cantidad: 2`). Pone `colinos_regalados`; desde ahí Aurelio vende colinos |
| — | — | `ines_parto` | Con la bandera `primer_parto` (la pone el juego el amanecer después de que nace Aurora): Inés se emociona, le pide anotar el parto en la libreta y no jalar la placenta (a las 12 horas, llamar a la doctora). Si Diana confiesa que le dio miedo, sigue `ines_parto_miedo` |
| — | — | `ines_desmayo` | Con la bandera `diana_se_desmayo`: preocupada, pregunta en vez de regañar, cuenta cuando Ramón se cayó en el potrero y le empaca comida. Sigue `ines_desmayo_cansancio` si Diana dice que fue el cansancio |
| 8 | 70 | `ines_receta_perdida` | Abre la misión "La receta perdida" (sancocho de cuatro temporadas) |
| 9 | 70 | `ines_foto_ramon` | Le muestra a Diana la foto del abuelo Ramón con la primera vaca Blanco Orejinegro. Le regala el *sombrero del abuelo* |
| 10 | 80 | `ines_ojos` | El secreto. Abre el favor de vida |
| 10 | 85 | `ines_chorritas` | Solo si Diana ya vio a las Chorritas: Inés llora de alegría porque alguien por fin le cree |

## Secreto

**Se está quedando ciega de cataratas.** Por eso le dio la libreta a Diana: ya no alcanza a leer sus propias notas. No quiere que Gloria se entere, porque la obligaría a irse a la ciudad.

- Si Diana se lo cuenta a Rosalba, el pueblo entero lo sabe y Gloria llama preocupada. Inés pasa a molestia 3, pero perdona rápido.
- Favor de vida: con confianza 80, Diana puede convencerla de operarse en la ciudad. Inés se va una temporada y vuelve viendo. Al volver dice: "Mija, usted tiene la misma cara de su abuelo. No me había fijado".

## Celos

Se pone un poco celosa (celos 1) si Diana lleva un animal enfermo directo a la Dra. Camila sin preguntarle a ella primero. Se le pasa en un día.

## Resentimiento y reconciliación

No puede quedar resentida porque su cariño nunca baja de 4. Lo más bajo que llega es la molestia 3.

**Gesto:** sentarse con ella en la banca de la plaza a las 11 y regalarle *almojábanas*. Le borra la molestia.

## Horario

| Hora | Lunes a sábado | Miércoles | Domingo | Con lluvia |
| --- | --- | --- | --- | --- |
| 6:00 | `iglesia` (misa) | `iglesia` | `casa_ines` | `iglesia` |
| 7:00 a 11:00 | `casa_ines` (cocina) | Chiva a la vereda | `mercado` | `casa_ines` |
| 9:00 a 14:00 | | `casa_ruperta` | | |
| 11:00 a 13:00 | `plaza`, banca de la ceiba | | `iglesia` (misa mayor) | `casa_ines` |
| 13:00 a 16:00 | `casa_ines` | Chiva al pueblo | `casa_ines` | `casa_ines` |
| 16:00 a 18:00 | `panaderia_mogolla` | `casa_ines` | `plaza` | `casa_ines` |
| 18:00 a 21:00 | `casa_ines` | `casa_ines` | `casa_ines` | `casa_ines` |

Se acuesta a las 21:00. Si Diana toca la puerta después, abre en bata y la regaña con cariño.

## Cómo habla

- "Mija", "mi niña", "¡Ave María!", "Dios me la bendiga".
- Refranes de campo, a veces mal citados a propósito.
- Habla despacio y con historias. Cuando está preocupada hace preguntas en vez de regañar: "¿Y usted sí comió?".
- Nunca dice "te quiero": lo dice con comida.

## En el juego

- `ines_colinos` regala los 2 colinos de plátano (`da_objeto: colino_platano`, `cantidad: 2`) y pone `colinos_regalados`.
- Líneas de charla sobre la rotación (fríjol después del maíz) y la compostera (boñiga compostada, nunca fresca; voltear cada semana). **Para validar con Diana.**
- Banderas nuevas que lee y que todavía nadie pone: `tierra_cansada` (cuando una casilla queda cansada, suelo vivo) y `compostera_hecha` (cuando Diana arma su primera compostera). Mientras no existan, esas dos líneas no salen y quedan las generales.
- `ines_parto` (bandera `primer_parto`, que pone el juego): la placenta se anota en la libreta y, si a las 12 horas no ha salido, no se jala y se llama a la doctora. Lo mismo dicen `camila_parto` (más el yodo en el ombligo) y `ruperta_calostro` (calostro el primer día, en tetero si la cría no se prende). **Para validar con Diana.** Las líneas que antes leían `lucero_parida` (nadie la ponía) ahora leen `primer_parto`.
- Después del desmayo (`diana_se_desmayo`) tiene un saludo y una charla que solo salen si además está **preocupada**; así no se repiten para siempre. Sería bueno que el juego la ponga preocupada el día que Diana se desmaya.
- Charlas nuevas: Ramón sacaba miel con humo de boñiga seca sin matar abejas (`receta_ahumador`) y la picadura (raspar el aguijón y trapo frío; veranillo).
- Notas de la libreta nuevas, con su voz: la ternera (`primer_parto`), las abejas de monte y picaduras y mordeduras (desde el prólogo).
