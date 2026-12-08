# Sistema de relaciones

29 de noviembre de 2026 · Diseño de personajes

Este documento dice cómo se lleva cada aldeano con Diana y qué cambia en el juego según esa relación. Las fichas de cada personaje (historia, forma de ser, regalos, horario) van en esta misma carpeta, una por personaje. Los diálogos van en `granja-viva/data/dialogos/`.

> Si algo de aquí choca con [Historia y mundo](../historia.md), manda la historia.

## Para qué sirve

En GranjaViva los vecinos no son máquinas de corazones. Cada uno recuerda lo que Diana hace, tiene su forma de ser y reacciona distinto. Lo que se busca es que el jugador sienta que **cómo trata a la gente cambia el pueblo**: lo que le dicen, qué le piden, qué le cobran y qué historias se abren.

**Objetivos**

- Que la relación cambie el diálogo, las misiones, el tipo de favores y los precios.
- Que cada personaje reaccione a su manera, no todos igual.
- Que Diana pueda tener romance, noviazgo, ruptura y matrimonio, con Fernando como romance principal pero no obligatorio.

**No objetivos**

- No es un simulador social completo con decenas de emociones.
- Los aldeanos no tienen relaciones entre ellos que cambien solas, salvo los casos escritos a mano (por ejemplo, Fernando y Camila).

**Anti-objetivos** (aunque funcione, sería un fracaso si pasa esto)

- Que alguien quede enemigo para siempre por un error. Todo se puede arreglar.
- Que haya un villano cruel o que un vecino humille a Diana. El tono es cálido y con humor de pueblo.
- Que el jugador tenga que hacer cuentas para no ofender a nadie. El sistema se nota en lo que dicen los personajes, no en planillas.

## Enfoques considerados

| Enfoque | Cómo era | Por qué sí o no |
| --- | --- | --- |
| A. Corazones y ánimos | Una sola barra de 0 a 10 y ánimos de unos días | Simple, pero no hay rencor de fondo: todo se arregla esperando |
| **B. Cariño, confianza y ánimos** | Dos valores de fondo y ánimos pasajeros, con una forma de ser por personaje | **Elegido.** Distingue "me cae bien pero no le confío" de "le confío pero hoy estoy bravo" sin multiplicar los diálogos |
| C. Muchas emociones | Amabilidad, odio, celos, envidia, respeto… por separado | Muy rica, pero cada emoción multiplica los diálogos y es difícil de balancear para una persona |

## Los tres valores

Cada personaje guarda tres cosas sobre Diana.

| Valor | Rango | Se ve | Qué mide |
| --- | --- | --- | --- |
| **Cariño** | −30 a 100 puntos (−3 a 10 corazones) | Sí, en corazones | Cuánto la quiere |
| **Confianza** | 0 a 100 | No | Cuánto cree que Diana cumple lo que dice |
| **Ánimos** | Cada uno de 0 a 3 | Solo por cómo habla | Cómo está con ella estos días |

Cada corazón son 10 puntos de cariño. Los corazones negativos se dibujan rotos.

**Ánimos.** Son cuatro, y cada personaje puede tener uno propio (por ejemplo, la abuela tiene "preocupada").

| Ánimo | Se prende cuando | Qué hace mientras dura |
| --- | --- | --- |
| Molestia | Regalo que le disgusta, encargo abandonado, secreto contado | Saludo seco. Con 2 o más no pide ni acepta favores ese día y cobra 10 % más |
| Celos | Diana le da a otro lo que esperaba él (ver cada ficha y Romance) | Frases de celos. En romance, con 3 hay pelea |
| Gratitud | Encargo cumplido, ayuda en un problema | Frases cálidas. Al día siguiente puede regalarle algo pequeño |
| Extrañar | Lleva 7 días sin hablar con Diana y tiene 6 corazones o más | Saludo especial al reencontrarse y +3 de cariño extra ese día |

Cada noche los ánimos bajan según el **perdón** del personaje (ver abajo). El cariño no baja con el tiempo: si Diana no visita a alguien, lo que pasa es que la extraña, no que la olvida.

## La forma de ser

Cada personaje tiene una forma de ser que cambia cómo le pegan las cosas. Va en su ficha.

| Rasgo | Valores | Qué cambia |
| --- | --- | --- |
| Perdón | lento, normal, rápido | Cuántos puntos de ánimo bajan por noche: 0,5 / 1 / 2 |
| Chisme | 0 a 1 | Cuánto le afecta lo que oye de Diana por el chisme |
| Celoso | 0 a 1 | Qué tan fácil se pone celoso |
| Valora | dos o tres temas | Acciones de Diana que le suben o bajan cariño aunque no estén dirigidas a él |
| Red | lista de amigos | A quién le cuenta primero lo que pasa con Diana |

**Temas que se valoran:** animales, naturaleza, palabra, trabajo, comunidad, negocio, tradición, novedad. Por ejemplo, a Lucía le importa la naturaleza: si Diana echa insecticida en el lote, ella se molesta aunque no la haya visto, porque se entera por el chisme.

## Qué mueve los valores

| Acción de Diana | Cariño | Confianza | Ánimo |
| --- | --- | --- | --- |
| Hablarle (primera vez en el día) | +2 | — | — |
| Regalo que ama | +8 | — | Gratitud 1 |
| Regalo que le gusta | +4 | — | — |
| Regalo neutro | +1 | — | — |
| Regalo que le disgusta | −4 | — | Molestia 1 |
| Regalo que odia | −8 | — | Molestia 2 |
| Mismo regalo repetido en la temporada | La mitad del efecto cada vez | — | — |
| Regalo en su cumpleaños | El doble | — | — |
| Encargo cumplido a tiempo | +5 | +8 | Gratitud 1 |
| Encargo cumplido tarde | +2 | +2 | — |
| Encargo aceptado y abandonado | −3 | −10 | Molestia 1 |
| Ayudar en un convite donde él está | +3 | +3 | — |
| Acción que toca algo que valora | ±3 | — | — |
| Contar su secreto | −10 | −40 | Molestia 3 |
| Respuesta en una escena | Lo que diga la escena | Lo que diga la escena | Lo que diga la escena |

Solo un regalo por personaje al día. El límite no es por semana: lo que cuenta es la variedad, porque el mismo regalo una y otra vez pierde gracia.

## Qué cambia en el juego

### Por cariño

| Corazones | Nivel | Cómo habla | Misiones de historia | Precio en su tienda |
| --- | --- | --- | --- | --- |
| −3 a −1 | Resentido | Seco, corto, a veces no saluda | Cerradas hasta reconciliarse | +25 % |
| 0 a 1 | Distante | Cortés y frío | Solo la primera | +10 % |
| 2 a 3 | Conocido | Normal | Se abren según la ficha | Normal |
| 4 a 5 | Amigo | Cuenta cosas de su vida | Se abren según la ficha | −5 % |
| 6 a 7 | Buen amigo | Bromea, pide opinión | Se abren según la ficha | −10 % |
| 8 a 10 | Cercano | Habla de lo que le importa de verdad | Todas | −10 % y fiado |

Los ánimos se suman al precio: una molestia de 2 o más agrega 10 %. Las tiendas son la de Don Aurelio, la panadería de Rosalba y, más adelante, los puestos del mercado.

### Por confianza: el tipo de favores

La confianza decide qué le pide cada personaje a Diana. Con poca confianza nadie le encarga nada importante.

| Confianza | Tipo de favor | Ejemplos |
| --- | --- | --- |
| 0 a 29 | Mandados | "Tráigame 3 huevos", "Pásele esto a la abuela" |
| 30 a 59 | Ayudas | "Ayúdeme a desyerbar", "Cuídeme la tienda una hora" |
| 60 a 79 | Confianza | "Préstele mi mula", "Cuídeme las vacas mientras viajo", fiado en la tienda |
| 80 a 100 | De vida | Decisiones de su arco, pedirle consejo sobre su futuro |

Las misiones de historia piden un mínimo de corazones **y** un mínimo de confianza. Cada ficha dice cuánto.

### Resentimiento y reconciliación

Cuando un personaje cae a corazones negativos queda resentido. No se pierde nada: sus misiones quedan en pausa y sus diálogos cambian.

Para salir hay un **gesto de reconciliación** propio de cada personaje, escrito en su ficha. Por ejemplo, con Don Aurelio es pagarle lo que le debe y comprarle algo; con Julián es ayudarle en el río sin decir nada. Hacer el gesto abre una escena corta que devuelve el cariño a 0 corazones y borra la molestia. Después se sube como siempre.

## El chisme

El chisme es lo que hace que el pueblo se sienta vivo. Las cosas que Diana hace no se quedan con una sola persona.

**Noticias.** Algunas acciones crean una noticia: abandonar un encargo, contar un secreto, un regalo que alguien odió, una ruptura, ganar la Feria ganadera, completar un Proyecto de la Junta. Cada noticia es buena o mala y tiene un efecto base en cariño.

**Cómo corre:**

1. El mismo día, la red del personaje (sus amigos) recibe la mitad del efecto.
2. Al día siguiente la noticia llega a Rosalba, y desde la panadería va a todo el pueblo con el 30 % del efecto.
3. A cada personaje le llega multiplicado por su rasgo de chisme. A Julián casi nada; a Rosalba, todo.

**La versión de Rosalba.** Rosalba cuenta las cosas según cómo le cae Diana:

- Con 6 corazones o más, las buenas noticias valen 1,5 veces y las malas la mitad.
- Resentida, al revés.

Por eso conviene caerle bien a la panadera.

## Secretos

Los personajes con arco tienen un **secreto** que le cuentan a Diana cuando la confianza llega a 60. Por ejemplo, Mateo ya compró el pasaje para irse, o Don Aurelio está endeudado.

Rosalba siempre quiere saber. Si Diana le cuenta un secreto:

- Rosalba sube 15 de cariño.
- El dueño del secreto baja 40 de confianza y 10 de cariño, y queda con molestia 3.
- El secreto se vuelve noticia y corre por el pueblo.

No hay castigo escondido: es una decisión con consecuencias claras.

## Romance

Se puede tener romance con cuatro personajes: **Fernando**, Mateo, Lucía y Julián. **Fernando es el romance principal:** su historia está metida en la trama, porque la antena y la libreta en datos sirven para la reunión con Altamira. Además tiene más escenas que los otros tres. Pero nadie obliga a Diana a quererlo.

### Estados

```mermaid
stateDiagram-v2
  [*] --> Amigos
  Amigos --> Interes: 4 corazones
  Interes --> Saliendo: escena de la cita, Diana dice que sí
  Saliendo --> Novios: 8 corazones y escena de declaración
  Novios --> Casados: 10 corazones y la ruana tejida
  Saliendo --> Ex: ruptura
  Novios --> Ex: ruptura
  Ex --> Libre: pasa una temporada
  Libre --> Saliendo: segunda oportunidad, una sola vez
  Libre --> ConPareja: solo Fernando, ver abajo
```

| Estado | Qué pasa |
| --- | --- |
| Amigos | Relación normal |
| Interés | Aparece la opción "coquetear" una vez al día (+3 de cariño). Si él no está interesado (menos de 4 corazones), es incómodo: −2 |
| Saliendo | Diálogos de pareja, citas en festivales, celos si Diana coquetea con otro |
| Novios | Lo presenta a su familia. Escenas propias. Celos más fuertes |
| Casados | Se muda a la finca y ayuda con labores según su ficha |
| Ex | Una temporada incómoda: cariño máximo de 6 corazones, sin coqueteo y diálogos distintos |
| Libre | Vuelve a ser amigo. Si Diana vuelve a 8 corazones, hay una escena de segunda oportunidad, una sola vez |

Diana puede **salir con varios a la vez**: el juego no lo prohíbe, pero tiene consecuencias.

### Celos

Mientras Diana está saliendo o de novia con alguien, coquetear con otro de los cuatro, darle un regalo amado o ir con otro a un festival le da **celos +1** a su pareja. Le pasa si lo ve, o al día siguiente si le llega el chisme.

- **Celos 1 y 2:** frases de celos y saludo más frío.
- **Celos 3:** escena de pelea. Diana puede pedir perdón con un regalo que le guste y la respuesta correcta, o no hacer nada.
- Si no lo arregla en 3 días, **él termina**.

### Ruptura

- **La termina Diana:** en saliendo o novios aparece la opción "Tenemos que hablar". Baja 20 de cariño, él queda con molestia 3 y pasa a Ex.
- **La termina él:** por celos sin arreglar, o si su cariño baja de 5 corazones siendo novios.
- **Segunda ruptura:** si terminan otra vez después de la segunda oportunidad, ese romance se cierra para siempre y quedan como amigos. La amistad sí sigue.

### Fernando queda libre

Fernando no espera para siempre. Si está libre una temporada completa sin que Diana vuelva con él, o si Diana se casa con otro, empieza a acercarse a la **Dra. Camila**:

1. Primero hay pistas en sus diálogos: llega al puesto de salud con excusas y Camila se ríe más.
2. En el siguiente festival se ven juntos, y es la escena "Fernando y Camila".
3. Fernando pasa a **Con pareja**: ya no hay romance con él, pero la amistad sigue y sus diálogos hablan de Camila.

Si Diana está casada con otro, Fernando pasa primero una temporada triste (celos 1 fijo) y después sigue su camino.

## Diálogos

### Formato

Cada personaje tiene un archivo `granja-viva/data/dialogos/<id>.json`. Cada línea tiene condiciones y el juego elige la que mejor encaja con el momento.

```json
{
  "personaje": "ines",
  "lineas": [
    {
      "id": "ines_saludo_lluvia",
      "tipo": "saludo",
      "texto": "Mija, entre que se moja. Ese aguacero no perdona.",
      "cond": { "clima": "lluvia" }
    },
    {
      "id": "ines_saludo_preocupada",
      "tipo": "saludo",
      "texto": "¿Otra vez trasnochando? Usted salió igualita a su mamá.",
      "cond": { "animo": "preocupada" },
      "peso": 2
    }
  ],
  "escenas": []
}
```

**Tipos de línea:** `saludo`, `reencuentro` (el saludo cuando ya se vieron hoy: "¿Otra vez por aquí?"), `charla` (lo que dice al hablarle), `regalo_ama`, `regalo_gusta`, `regalo_neutro`, `regalo_disgusta`, `regalo_odia`, `cumpleanos`, `favor_pide`, `favor_gracias`, `favor_vencido`, `tienda`, `coqueteo`, `celos`, `extrana`, `resentido`, `reaccion_amable`, `replica` (lo que contesta a una respuesta de Diana, ver abajo), `despedida` y `cierre`.

**Tema de la línea.** Cada línea que Diana puede contestar (saludo, charla, regalos, cumpleaños…) lleva `tema`, que dice de qué va: `saludo`, `pregunta`, `consejo`, `queja`, `chisme`, `broma`, `noticia`, `triste`, `recuerdo`, `opinion`, `agradece`, `rechazo`, `molesto`, `celos`, `pedido`, `coqueteo` o `carino`. Si falta, se usa el del tipo (`saludo` para los saludos, `agradece` para los regalos que gustan, `rechazo` para los que no) o el general.

**Respuestas propias.** Una línea que pregunta algo o pide opinión trae sus propias respuestas de Diana (de 1 a 3, con tonos distintos: `amable`, `curiosa`, `chistosa` o `seria`). Cada una puede traer la `replica` del vecino (un texto o una lista para variar), `efectos` (los mismos de las escenas), `sigue` (una escena del mismo archivo que continúa la charla) y `cond`:

```json
{
  "id": "ines_saludo_manana",
  "tipo": "saludo",
  "tema": "pregunta",
  "texto": "Buenos días, mija. ¿Ya desayunó? Mire que con el estómago vacío no se trabaja.",
  "cond": { "hora": [6, 12] },
  "respuestas": [
    { "texto": "Sí, abuela: arepa y chocolate.", "tono": "amable", "replica": "Así me gusta. Barriga llena, corazón contento." },
    { "texto": "Todavía no… ¿me invita a algo?", "tono": "chistosa", "replica": "Siéntese, que hay caldo. Pa' eso es la abuela." }
  ]
}
```

Una línea puede traer también `replica` sola (sin respuestas): es lo que contesta el vecino a cualquier respuesta de Diana que salga del banco.

**Responder en una charla.** Después de un saludo, una charla o un regalo, Diana tiene 3 respuestas (y una cuarta, "Quiero comprar y vender", si el vecino atiende su tienda):

1. **Amable**: suma cariño (+1, una vez al día).
2. **De otro tono**: curiosa, chistosa o seria.
3. **Despedirse**, con la frase que va con el momento (de noche "Que descanse", con lluvia "No se moje").

Las dos primeras salen de las `respuestas` de la línea; si no trae, del banco de Diana (`diana.json`) según el `tema`. Diana no repite una frase que ya le dijo hoy a ese vecino mientras haya otra. El vecino contesta con la réplica que traiga la respuesta; si no trae, con una línea suya de tipo `replica` para ese tono y tema; si no, con la réplica general del tema (`diana.json`), con su `reaccion_amable` (si Diana fue amable) o con la réplica general del tono. Después sigue con otra `charla`. A la tercera respuesta cierra la conversación con `cierre`; si Diana se despide, contesta con `despedida`. Si ya se vieron hoy, la conversación empieza con un `reencuentro` y una `charla`, no con el saludo.

**Según el momento.** Los saludos, reencuentros y despedidas tienen en cuenta la hora, el clima, si ya se vieron hoy (entonces es `reencuentro`), si Diana viene cansada (`energia_max`) o herida (`vida_max`) y si el vecino cumple años (`cumpleanos`). Hay líneas comunes para todo esto en `diana.json`, e Inés, Aurelio, Camila, Ruperta y Efraín tienen las suyas. Diana también cambia lo que dice: si está cansada contesta "Rendida, {trato}…" y se despide "Me voy a descansar…", y el día del cumpleaños felicita. En el banco de Diana, las frases con `cumpleanos`, `energia_max` o `vida_max` se prefieren a las demás cuando se cumplen.

**Réplicas propias de un vecino.** Una línea de tipo `replica` dice en qué caso se usa con `tono` y `tema` en `cond` (por lo menos uno de los dos): `{"tipo": "replica", "texto": "¡Ja! Usted sí es la nieta de Ramón.", "cond": {"tono": "chistosa"}}`. Gana la más específica, como siempre.

**Condiciones** (todas opcionales; sin tilde ni eñe en las claves):

| Clave | Ejemplo | Significa |
| --- | --- | --- |
| `corazones_min`, `corazones_max` | `4`, `7` | Rango de cariño en corazones |
| `confianza_min`, `confianza_max` | `60` | Rango de confianza |
| `animo` | `"molestia"` | Ese ánimo en 1 o más |
| `romance` | `"novios"` | Estado del romance con este personaje |
| `temporada` | `"verano_grande"` | `verano_grande`, `primeras_lluvias`, `veranillo` o `segundas_lluvias` |
| `clima` | `"lluvia"` | `sol`, `nublado`, `lluvia` o `tormenta` |
| `hora` | `[6, 12]` | Desde y hasta qué hora |
| `lugar` | `"panaderia_mogolla"` | Dónde está (ids de [mapas](../mapas.md)) |
| `dia_semana` | `"domingo"` | Día de la semana, en minúscula y sin tilde: `lunes` … `miercoles` … `sabado`, `domingo` |
| `bandera`, `sin_bandera` | `"primer_parto"` | Si pasó o no pasó algo en la historia |
| `tiene_objeto` (con `cantidad` al lado) | `"leche_buena"`, `3` | Diana lleva en la mochila al menos esa cantidad de ese objeto (sin `cantidad`, uno). Lo usa `ruperta_cuajada` |
| `tono`, `tema` | `"chistosa"`, `"consejo"` | Solo en las líneas `replica`: el tono de lo que respondió Diana y el tema de la línea a la que respondió |
| `energia_max` | `0.25` | Diana está cansada: le queda esa fracción de energía o menos (de 0 a 1) |
| `vida_max` | `0.5` | Diana está herida: le queda esa fracción de corazones de vida o menos (de 0 a 1) |
| `cumpleanos` | `true` | Hoy cumple años el vecino que habla (según `personajes.json`) |

**Cómo se elige una línea:**

1. Se descartan las que no cumplen todas sus condiciones.
2. En las charlas (y los regalos, favores…) primero se rota: se quedan las que ese vecino no ha dicho, o que dijo hace 14 días o más. Si ya dijo todas, la que hace más tiempo no dice. Así no repite una charla hasta haber dicho las demás que cumplen. Lo que dijo cada vecino y qué día (`lineas_dichas`) se guarda con la partida.
3. De las que quedan, ganan las más específicas, las que tienen más condiciones. `cumpleanos` cuenta por tres (ese día gana a cualquier otro saludo) y `energia_max` o `vida_max` por dos (se nota antes que la hora o el clima). En los tipos "del momento" (`saludo`, `reencuentro`, `despedida`, `cierre`, `replica`, `reaccion_amable`) esto va primero y la rotación después, para que con lluvia gane el saludo de lluvia.
4. Entre empatadas se elige al azar según `peso` (1 si no lo dice).
5. En una misma conversación no se repiten las 3 últimas que dijo.

**Líneas comunes.** Las `comunes` de `diana.json` las puede decir cualquier vecino: se usan cuando su archivo no trae nada de ese tipo para el momento, y las que tienen condiciones compiten con las suyas si son igual de específicas o más. Son frases neutras (sin "mija"), para que le queden bien a cualquiera.

### El archivo de Diana (`diana.json`)

Está en la misma carpeta, pero no es un vecino:

| Clave | Qué trae |
| --- | --- |
| `tratos` | Cómo le dice Diana a cada vecino: `"ines": "abuela"`, `"aurelio": "don Aurelio"`. En sus frases va `{trato}`; si no hay, se quita con su coma |
| `respuestas` | Tema → tono → frases de Diana. El tema `_` sirve para todo. Cada tema necesita `amable` y por lo menos otro tono |
| `despedidas` | Frases de Diana para irse. Con `cond` (hora, clima…) gana la más específica |
| `replicas` | Tema → tono → lo que contesta cualquier vecino a una respuesta de ese tema y tono |
| `comunes` | Líneas que puede decir cualquier vecino (ids `comun_…`) |

Cada frase es un texto o un objeto `{"texto", "cond", "peso", "replica"}`. Una respuesta curiosa del banco que pregunta algo concreto trae su propia `replica` (la general no le contestaría bien): `{"texto": "¿Y eso quién se lo enseñó?", "replica": "La vida, {diana}. Uno aprende mirando y equivocándose."}`.

En el texto, `{diana}` se cambia por el nombre de la protagonista, `{regalo}` por el objeto y, en las frases de Diana, `{trato}` por cómo le dice a ese vecino.

### Escenas

Las escenas son conversaciones de varios pasos con opciones. Se usan para eventos de corazones, misiones, peleas y reconciliaciones.

```json
{
  "id": "fernando_cita",
  "cond": { "corazones_min": 6, "romance": "interes" },
  "pasos": [
    { "habla": "fernando", "texto": "Desde el cerro se ve toda la vereda. ¿Quiere subir esta noche a ver las luces?" },
    { "opciones": [
      { "texto": "Claro que sí.", "efectos": { "carino": 5, "romance": "saliendo" } },
      { "texto": "Mejor como amigos, ¿listo?", "efectos": { "bandera": "fernando_solo_amigos" } }
    ] }
  ]
}
```

**Reglas de las escenas:**

- Cada paso tiene `habla` (el id de quien habla; `diana` para ella) y `texto`, y puede traer `efectos` que se aplican al mostrarlo.
- Una escena sin `cond` no se abre sola: solo se llega a ella desde un `sigue`.
- Las opciones van siempre en el último paso. Cada opción puede llevar `efectos` y `sigue`, el id de otra escena del mismo archivo que continúa la conversación.
- Los estados de romance se escriben `amigos`, `interes`, `saliendo`, `novios`, `casados`, `ex`, `libre` y `con_pareja`.

**Efectos posibles:** `carino` (en puntos, no en corazones), `confianza`, `animo` (por ejemplo `{"molestia": 1}`; en una escena el ánimo queda fijo en ese número, así `{"molestia": 0}` la borra), `romance`, `bandera`, `abre_mision`, `da_objeto` (con `cantidad` al lado para dar varios: `{"da_objeto": "colino_platano", "cantidad": 2}`; sin ella da uno), `quita_objeto` (igual, pero se lo quita de la mochila: `{"quita_objeto": "leche_buena", "cantidad": 3}`; va en un paso distinto de `da_objeto` porque comparten `cantidad`), `carino_a` (cariño para otros vecinos, en puntos: `{"rosalba": 3}`), `da_animal` (por ejemplo `{"especie": "vaca", "raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7}`: el animal llega a la finca) y `reconcilia` (con `true`: deja el cariño en 0 corazones si estaba en negativo y borra la molestia; es el final de cada gesto de reconciliación).

**Revisar los archivos:** `python3 herramientas/revisar_dialogos.py` comprueba todas estas reglas y el largo de cada texto antes de probar en el juego: temas y tonos conocidos, de 1 a 3 respuestas con tonos distintos, `sigue` que apunte a una escena que existe, réplicas con texto, el archivo de Diana completo. Las líneas a las que Diana contesta (saludos, charlas, regalos, cumpleaños) tienen que traer `tema`, y si el tema es `pregunta` también sus respuestas propias (el banco no sabría qué contestar). Al final cuenta las charlas de cada vecino.

### Cómo hablan

- Español de los Santanderes, en versión de juego: **usted** casi siempre (también entre amigos y en pareja), "mija" y "mijo", "¡qué pena con usted!", "berraco", "juepucha", "pues sí".
- Frases cortas que quepan en una caja de diálogo de 640x360: unas **120 letras** por caja como máximo.
- Nada de groserías fuertes. El humor sale de la gente, no de burlarse de nadie.

## Quién hace qué

| Parte | Quién | Dónde |
| --- | --- | --- |
| Este diseño y las fichas | Chat de personajes | `docs/personajes/` |
| Archivos de diálogo | Chat de personajes | `granja-viva/data/dialogos/` |
| Lugares, casas y puntos de ruta | Chat de mapas | `docs/mapas.md` |
| Código que guarda los valores y elige diálogos | Tú | Sugerido: `sim/relaciones.gd` y `sim/dialogos.gd`, con pruebas GUT, como el resto de la simulación |
| Caja de diálogo en pantalla | Tú | `scenes/ui/` |

## Decisiones que tomé yo

Revísalas, cualquiera se puede cambiar:

- Los números de cariño, confianza y precios de las tablas. Son un punto de partida para probar y balancear.
- Un regalo al día por personaje en lugar de un límite por semana. El mismo regalo repetido pierde fuerza.
- El cariño no baja con el tiempo. Lo que aparece es el ánimo "extrañar".
- Diana puede salir con varios a la vez, con consecuencias, en lugar de prohibirlo.
- Fernando se empareja con la Dra. Camila si queda libre.
- La segunda ruptura cierra el romance para siempre.
- Diálogos en JSON y no en `.tres`, porque son muchas líneas y es más fácil escribirlas y revisarlas como texto.
