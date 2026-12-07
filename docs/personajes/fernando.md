# Fernando ♥

| | |
| --- | --- |
| id | `fernando` |
| Edad | 29 |
| Vive | Cuarto de arriba de `tienda_aurelio`, arrendado a Don Aurelio |
| Trabaja | `casa_comunal` (equipos de la antena) y `cerro_antena` |
| Cumpleaños | Veranillo 14 |
| Romance | Sí: **romance principal** |
| Llega | Primeras lluvias, día 10 del año 1 |

## Quién es

Fernando es ingeniero de sistemas de Bucaramanga. Trabajó seis años en una empresa de software, haciendo aplicaciones que nunca usó nadie, hasta que un día se dio cuenta de que no se acordaba de la última vez que había visto el cielo de noche. Renunció y aceptó un contrato de seis meses de un programa del gobierno: instalar internet comunitario en veredas.

Chitaga es su primera vereda. Es chistoso, paciente para explicar y un desastre con los animales: le tienen pánico las gallinas, o él a ellas. Su defecto es que **dice que sí a todo** y después no le alcanza el tiempo. En el pueblo le dicen "el ingeniero" aunque él pide que le digan Fernando.

## Cómo es con Diana: el de afuera, como ella

- Los dos vienen de la ciudad, y es el único que entiende por qué Diana dejó el semestre. Se ríen de las mismas cosas del pueblo.
- **La libreta en datos:** le ayuda a pasar la libreta de campo a gráficas. Con 4 corazones se abre la *libreta digital*, donde Diana ve la producción de cada animal por temporada. En el acto 3 esos datos son los que convencen a la vereda en la reunión con Altamira.
- **El miedo a los animales:** es un arco corto dentro del suyo. Diana le enseña primero a acercarse a una gallina, después a ordeñar. Si lo completa y se casan, Fernando ayuda con los animales en la finca; si no, solo arregla cercas.
- **Promete de más:** a veces acepta favores de varios vecinos el mismo día y le pide ayuda a Diana. Si Diana lo ayuda, +confianza; si no, Fernando queda mal con alguien y llega el chisme.
- **No está obligado a querer a Diana ni a esperarla.** Si ella no quiere nada con él, o terminan, sigue su vida en el pueblo (ver [Fernando queda libre](relaciones.md#fernando-queda-libre)).

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 0 corazones |
| Confianza inicial | 15 |
| Perdón | normal |
| Chisme | 0,4 |
| Celoso | 0,6. Se siente inseguro con Julián, que conoce el monte, y con Mateo, que lo trata de "niño de ciudad" |
| Valora | novedad, palabra, comunidad |
| Red | `aurelio`, `camila`, `yeison` |
| Ánimo propio | No |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Café tostado de la finca* ("Esto no lo venden en Bucaramanga"), *arepa con queso*, *cuarzo* de la cueva | *Miel*, *durazno*, *almojábanas*, huevos | *Leche* sin hervir, *aguardiente* | Pasto de corte ("¿Me vio cara de vaca?") |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Mostrarle el camino a la casa comunal, prestarle una linterna, llevarle un tinto |
| 30 a 59 | Ayudarle a cargar equipos al cerro, cumplirle un favor que le prometió a otro vecino y no alcanzó |
| 60 a 79 | Probar la antena desde la finca, cuidarle los equipos una noche de tormenta |
| 80 a 100 | Qué hacer con la oferta de trabajo (ver secreto) |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 0 | — | `fernando_llegada` | Se baja de la chiva con dos cajas y un cable enredado. Pregunta por "la casa comunal" y una gallina lo persigue |
| 2 | 20 | `fernando_gallina` | Diana le enseña a cargar una gallina. Empieza el arco del miedo |
| 3 | 30 | `fernando_senal` | Abre la misión "Señal para la vereda": escoger con él dónde poner la antena |
| 4 | 35 | `fernando_libreta` | Le pasa la libreta a datos. Abre la *libreta digital*. Primera opción de coqueteo |
| 5 | 40 | `fernando_ordeno` | Ordeña su primera vaca con Diana. Se cae del banquito |
| 6 | 45 | `fernando_cita` | Romance: lo invita a ver las luces de la vereda desde el `cerro_antena`. Si Diana dice que sí, pasan a Saliendo |
| 7 | 60 | `fernando_oferta` | El secreto |
| 8 | 60 | `fernando_declaracion` | Romance (si están saliendo): en la Noche de los Chorros le dice que se quiere quedar por ella. Pasan a Novios |
| 9 | 70 | `fernando_familia` | Si son novios: su mamá viene de Bucaramanga y Diana la lleva a la finca |
| 10 | 80 | `fernando_propuesta` | Con la *ruana tejida* y siendo novios, Diana le propone matrimonio |

Si Diana no quiere romance, las escenas 6, 8, 9 y 10 se cambian por escenas de amistad: `fernando_amigos_cerro`, `fernando_amigos_noche`, `fernando_amigos_mama` y `fernando_amigos_brindis`. En la última le dice que es su mejor amiga en el pueblo.

## Romance

**Celos.** Mientras salen o son novios, Fernando se pone celoso si Diana:

- coquetea con Julián o con Mateo, o les da un regalo que aman
- va a un festival con otro
- pasa más de tres días sin hablarle y sí habla con Julián o Mateo

**Escenas de romance propias:**

| Escena | Cuándo | Qué pasa |
| --- | --- | --- |
| `fernando_pelea` | Celos 3 | No grita: se pone formal y la trata de "Diana Valentina". Diana puede explicarle, pedirle perdón con un regalo que le guste o no decir nada |
| `fernando_ruptura_diana` | Diana elige "Tenemos que hablar" | La escucha, le dice que gracias por ser honesta y pide un tiempo. Pasa a Ex |
| `fernando_ruptura_el` | Celos sin arreglar en 3 días, o menos de 5 corazones siendo novios | Le dice que la quiere pero que así no puede. Pasa a Ex |
| `fernando_ex` | Durante la temporada como Ex | Diálogos cortos y amables, se ve que le duele. Evita el `cerro_antena` |
| `fernando_segunda` | Libre y 8 corazones otra vez | En el cerro, le pregunta si quieren intentarlo de nuevo. Solo una vez |
| `fernando_camila_pistas` | Libre una temporada completa, o Diana casada con otro | Empieza a ir al `puesto_salud` con excusas. Diana lo ve reírse con Camila |
| `fernando_camila` | Siguiente festival después de las pistas | Llegan juntos al festival. Le cuenta a Diana antes que a nadie, porque es su amiga. Pasa a Con pareja |

**Casado con Diana:** se muda a la finca e instala internet en la casa. Cada mañana deja la libreta digital al día. Si completó el arco del miedo, también da la ración a las gallinas. Si no, solo arregla cercas y "supervisa".

**Con pareja (Camila):** sigue siendo amigo de Diana. Sus diálogos hablan de Camila y de los planes de los dos. Si Diana tenía 8 corazones o más con él, el día de la escena le pide que sea la madrina del matrimonio.

## Secreto

**Su antigua empresa le ofreció volver** como jefe de equipo, con el triple de sueldo. Tiene hasta el final del Veranillo para contestar y no le ha contado a nadie.

- Si Diana se lo cuenta a Rosalba, el pueblo entero le pregunta si se va y Don Aurelio le cobra el arriendo por adelantado "por si acaso". Fernando queda con molestia 3.
- Favor de vida: con confianza 80 le pregunta a Diana qué haría ella. **Se queda siempre** porque ya quiere al pueblo, pero la respuesta cambia cómo:
  - Si Diana le dice que se quede, trabaja para la cooperativa y se queda en la vereda.
  - Si le dice que haga lo que lo haga feliz, trabaja a distancia desde Chitaga y le dice: "Eso es lo que me hace feliz".
  - Si le dice que se vaya, igual se queda, pero con −5 de cariño: "¿Tan mal lo hago?".

## Resentimiento y reconciliación

**Gesto:** subir con él al `cerro_antena` a cargar equipos y llevarle un tinto. Arriba le dice: "Desde aquí todo se ve más pequeño. Hasta las peleas".

## Horario

| Hora | Lunes a viernes | Sábado | Domingo | Con lluvia |
| --- | --- | --- | --- | --- |
| 6:00 a 8:00 | `tienda_aurelio` (arriba) | Igual | Igual | Igual |
| 8:00 a 9:00 | `panaderia_mogolla` (desayuno) | `panaderia_mogolla` | `tienda_aurelio` (arriba) | `panaderia_mogolla` |
| 9:00 a 12:00 | `casa_comunal` | `cerro_antena` | `mercado` | `casa_comunal` |
| 12:00 a 13:00 | `vereda` (camino) | `cerro_antena` | `mercado` | `casa_comunal` |
| 13:00 a 17:00 | `cerro_antena` | `cerro_antena` | `plaza` | `casa_comunal` |
| 17:00 a 19:00 | `plaza` (busca señal bajo la ceiba) | `plaza` | `plaza` | `tienda_aurelio` (arriba) |
| 19:00 a 22:00 | `tienda_aurelio` (arriba) | `cancha_tejo` | `tienda_aurelio` (arriba) | `tienda_aurelio` (arriba) |

Antes de que llegue (Primeras lluvias día 10, año 1) no aparece. Si son novios, el sábado de 17:00 a 19:00 está en la `finca`.

## Cómo habla

- Mezcla palabras de computador con palabras de pueblo y se corrige: "Eso hay que reiniciarlo… digo, dejarlo descansar".
- Se ríe de sí mismo antes que de los demás.
- Cuando está nervioso habla de más; cuando está celoso habla de menos.
- Le dice "Diana" y, cuando hay confianza, "vecina". En pareja, "mi vida", pero solo cuando nadie lo oye.

## En el juego

- Charlas nuevas (07/12/2026): la abeja en la camisa (verano grande), el zorro que confundió con un sensor (`primera_gallina`), las culebras del rastrojo (primeras lluvias), el GPS para vacas (`lucero_regalada`), la mazamorra de Inés (2 corazones) y el ahumador (`receta_ahumador`).
