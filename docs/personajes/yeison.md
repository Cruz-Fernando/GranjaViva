# Yeison

| | |
| --- | --- |
| id | `yeison` |
| Edad | 27 |
| Vive | `casa_yeison`, junto a `parada_chiva` |
| Trabaja | La chiva, entre `parada_chiva` y la `vereda` |
| Cumpleaños | Verano grande 27 |
| Romance | No |

## Quién es

Yeison Arenas maneja la chiva "La Consentida", pintada de amarillo, rojo y azul, que era de su tío. Sube a la vereda en la mañana, baja al pueblo al mediodía y los jueves va hasta Vega Caliente. Lleva bultos, gallinas, encargos y noticias.

Es simpático, hablador, siempre llega tarde y siempre tiene una canción puesta. Conoce a todo el mundo en tres pueblos. Dejó el colegio en quinto para ayudar al tío, y eso lo acompleja más de lo que deja ver.

Su tío, Don Chepe Arenas, manejó La Consentida treinta años. Ahora es la voz de **Radio Los Chorros**, la radio comunitaria que sale desde la cabina de la `casa_comunal`: cada mañana da el pronóstico, los precios y las noticias que Yeison le trae en la chiva (`data/radio/radio.json`). Los sábados le presta la cabina a Doña Golondrina y nunca ha dicho quién es.

## Cómo es con Diana: el mensajero

- **Lleva los productos de Diana** al mercado. Cobra menos por el flete cuanto más cariño le tiene: desde 20 Dz el bulto (resentido) hasta gratis (cercano).
- **Trae cosas de afuera:** con 4 corazones le trae semillas que no se venden en Chitaga; con 6, encargos especiales de Vega Caliente.
- **Es otro camino del chisme:** lo que Diana hace bien llega a Vega Caliente, y los compradores de allá le pagan más. Con 6 corazones, cuando Diana gana la Feria ganadera, sus productos valen 5 % más una temporada.
- Si está resentido, "no hay puesto en la chiva" y Diana tiene que ir caminando.

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 2 corazones |
| Confianza inicial | 30 |
| Perdón | rápido |
| Chisme | 0,5 |
| Celoso | 0,1 |
| Valora | trabajo, comunidad, novedad |
| Red | `aurelio`, `mateo`, `rosalba` |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Tamal*, *arepa con queso*, *trucha frita* | Casi cualquier comida, *durazno*, *café tostado de la finca*, cuajada, plátano | *Flores silvestres* | *Leche* ("A mí la leche me cae como una patada") |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Ayudarle a subir un bulto, entregarle un paquete a Aurelio |
| 30 a 59 | Cuidarle la chiva mientras almuerza, recibir un encargo en la finca |
| 60 a 79 | Leerle una carta "porque se le quedaron las gafas" (ver secreto) |
| 80 a 100 | Convencerlo de ir a las clases nocturnas |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 2 | — | `yeison_chiva` | Prólogo: trae a Diana al pueblo. Le pone una canción "de bienvenida" |
| 4 | 35 | `yeison_semillas` | Le trae su primer encargo de afuera |
| 6 | 50 | `yeison_tio` | Cuenta del tío y de la chiva |
| 7 | 60 | `yeison_carta` | El secreto |
| 9 | 80 | `yeison_clases` | Favor de vida: ir a clases con Marleny |

## Secreto

**Yeison casi no sabe leer.** Lee despacio, adivina los letreros por los colores y se aprende las listas de memoria. Pide que le lean las cartas inventando excusas.

- Si Diana se lo cuenta a Rosalba, Yeison deja de llevar encargos con lista una semana y queda con molestia 3. Es el chisme que más le duele.
- Favor de vida: con confianza 80, Diana lo convence de ir a las clases nocturnas de la profe Marleny. Al final de la temporada le lee a Diana, despacio, el letrero de la chiva: "La Consentida". Si Diana guardó el secreto, Marleny recibe +2 de cariño cuando él empieza.

## Celos

Casi nunca. Celos 1 si Diana empieza a llevar sus productos en la mula y no en la chiva.

## Resentimiento y reconciliación

**Gesto:** invitarlo a un tinto en la panadería y ayudarle a cargar la chiva.

## Horario

| Hora | Lunes a sábado | Jueves | Domingo | Con lluvia fuerte |
| --- | --- | --- | --- | --- |
| 5:30 a 7:00 | `casa_yeison` | Igual | Igual | Igual |
| 7:00 a 9:00 | Chiva a la `vereda` | Chiva a Vega Caliente (no aparece) | `parada_chiva` | Llega una hora tarde |
| 9:00 a 12:00 | `parada_vereda`, junto a `casa_comunal` | No aparece | `mercado` (descarga) | Igual |
| 12:00 a 14:00 | Chiva a `parada_chiva` | No aparece | `panaderia_mogolla` | Igual |
| 14:00 a 18:00 | `parada_chiva` | Vuelve a las 17:00 | `plaza` | Igual |
| 18:00 a 22:00 | `cancha_tejo` | `cancha_tejo` | `casa_yeison` | `casa_yeison` |

En Segundas lluvias, si hay derrumbe en el camino, no sube a la vereda ese día.

## Cómo habla

- Alegre, con apodos para todos: "Doña Diana", "la doctora", "el ingeniero", "el profe" (aunque sea profe Marleny).
- Exagera todo: "Ese bulto pesaba como trescientos kilos".
- Menciona canciones inventadas de la radio de la chiva.
- Cuando algo es de leer, cambia el tema con un chiste.

## En el juego

Escenas escritas en `data/dialogos/yeison.json`: `yeison_chiva` (presentación, después del prólogo), `yeison_semillas`, `yeison_tio`, `yeison_carta` y `yeison_clases`, con los corazones y la confianza de la tabla de arriba.

- Dato nuevo: el primer encargo de afuera (`yeison_semillas`) son **estacas de botón de oro** de Vega Caliente, forraje proteico para sembrar en la orilla del potrero (se siembra por estaca, no por semilla). **Para validar con Diana.** El efecto `da_objeto: estacas_boton_oro` deja la bandera `tiene_estacas_boton_oro` hasta que exista el objeto.
- Su tío lo sacó del colegio en quinto porque se enfermó y no había nadie más que le ayudara con la chiva.
- El +2 de cariño a Marleny cuando empieza las clases no se puede poner desde su archivo: queda para el código (bandera `yeison_va_a_clases`).
- Banderas que ponen sus escenas: `yeison_conocido`, `yeison_trae_encargos` (abre los encargos de afuera), `yeison_tio_visto`, `yeison_secreto_contado` y `yeison_va_a_clases`.
- Banderas de otros que lee: `prologo_visto`, `gallinas_llegaron` (todavía nadie la pone), `lucero_regalada` y `primer_parto`.
- Charlas nuevas: el enjambre en el techo de la chiva (verano grande) y el zorro en la curva del Alto (`primera_gallina`).
