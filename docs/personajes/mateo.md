# Mateo ♥

| | |
| --- | --- |
| id | `mateo` |
| Edad | 22 |
| Vive | `casa_mateo`, en la vereda, con su mamá Gilma |
| Trabaja | Ayuda en la parcela de su casa; arregla motos de los vecinos |
| Cumpleaños | Primeras lluvias 25 |
| Romance | Sí |

## Quién es

Mateo Duarte nació en Los Chorros. Su papá murió cuando él tenía doce, y desde entonces le ayuda a su mamá con una parcela pequeña de papa y unas gallinas. Es el ahijado de Don Efraín. Arregla motos con lo que encuentra y es el mejor jugador de tejo de la vereda.

Quiere irse a la ciudad "a ser alguien". Es orgulloso, impaciente, chistoso y un poco creído. Mira pasar la chiva de Yeison como quien mira un barco. Que Diana haya hecho el camino al revés lo desconcierta y lo provoca.

## Cómo es con Diana: el espejo

- **La desafía:** "¿Usted dejó la ciudad por esto?". Sus diálogos cambian según cómo le va a la finca de Diana: cuántos animales sanos tiene y cuánta plata hizo en la temporada. Si a la finca le va bien, Mateo empieza a dudar de irse.
- **Su futuro depende de Diana:** la misión "¿Me quedo o me voy?" decide si se queda (ver secreto).
- **Rivalidad con Fernando:** lo trata de "niño de ciudad". Con celoso 0,9, si Diana tiene interés en él, cualquier tiempo con Fernando le da celos.
- **El tejo:** Diana lo puede retar en la `cancha_tejo` los viernes. Ganarle le baja 2 de cariño pero le sube 5 de confianza: "Usted no se deja".

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 1 corazón |
| Confianza inicial | 15 |
| Perdón | lento (orgulloso) |
| Chisme | 0,5 |
| Celoso | 0,9 |
| Valora | trabajo, novedad, negocio |
| Red | `efrain`, `yeison`, `lucia` |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Tamal*, *mineral de hierro* (para las motos), *arepa con huevo* | Maíz, huevos, *durazno*, *café tostado de la finca*, plátano | *Flores silvestres*, *miel* ("Muy dulce") | Pasto de corte |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Traerle un repuesto de la tienda, prestarle el azadón |
| 30 a 59 | Ayudarle a cosechar la papa de su mamá, enseñarle a cuidar una gallina enferma |
| 60 a 79 | Guardarle plata que está ahorrando, cuidar a su mamá un día |
| 80 a 100 | Decidir si se va |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 1 | — | `mateo_reto` | La ve limpiando el lote y se burla. Diana puede contestarle o ignorarlo |
| 3 | 25 | `mateo_moto` | Le arregla algo de la finca sin que se lo pidan. "No es por usted, es que me aburro" |
| 4 | 35 | `mateo_cerdos` | Abre la misión "¿Me quedo o me voy?": Diana le enseña a manejar cerdos |
| 6 | 45 | `mateo_cita` | Romance: lo invita a ver las cascadas de noche. Si Diana dice que sí, pasan a Saliendo |
| 7 | 60 | `mateo_pasaje` | El secreto |
| 8 | 60 | `mateo_declaracion` | Romance: en el Festival de cometas le dice que se queda, pero no por ella. "Bueno, también por usted" |
| 10 | 80 | `mateo_propuesta` | Con la *ruana tejida* y siendo novios |

## Secreto

**Ya compró el pasaje** para irse a Bogotá al final del Veranillo del año 2, y no le ha dicho ni a su mamá.

- Si Diana se lo cuenta a Rosalba, Gilma se entera por el chisme y llora en la plaza. Mateo queda con molestia 3 y −15 de confianza.
- **Si completa "¿Me quedo o me voy?"** (la porqueriza funcionando), Mateo rompe el pasaje y abre la porqueriza al lado de su casa.
- **Si no la completa** antes de esa fecha, o si está resentido, Mateo se va en la chiva. Le manda cartas a Diana con Yeison, y vuelve después del final de la historia, con la idea de abrir la porqueriza "ahora sí".

## Celos

Muy celoso (0,9). Mientras salen o son novios, le dan celos el tiempo con Fernando, los regalos a Julián y verla con otro en un festival. En la pelea (`mateo_pelea`) se va a la cancha de tejo y hay que ir a buscarlo allá.

## Resentimiento y reconciliación

**Gesto:** jugar tejo con él en la cancha y dejarlo ganar. Se da cuenta, se ríe y dice: "Juega tan mal a propósito como de verdad".

## Horario

| Hora | Lunes a sábado | Viernes | Domingo | Con lluvia |
| --- | --- | --- | --- | --- |
| 6:00 a 11:00 | Parcela de `casa_mateo` | Igual | `casa_mateo` | `casa_mateo` (arregla motos) |
| 11:00 a 12:00 | `parada_vereda` (mira la chiva) | Igual | Chiva al pueblo | `casa_mateo` |
| 12:00 a 16:00 | `casa_mateo` | `casa_mateo` | `plaza` | `casa_mateo` |
| 16:00 a 18:00 | `cascadas` | `cascadas` | `mercado` | `casa_mateo` |
| 18:00 a 22:00 | `casa_mateo` | `cancha_tejo` | Chiva a la vereda | `casa_mateo` |

## Cómo habla

- Provocador y rápido: "Uy, la doctora de la ciudad ensuciándose las botas".
- Le dice "la de la ciudad" al principio, "Diana" después y "mona" en pareja.
- Palabras de mecánica: "Eso está fundido", "hay que cuadrarle el motor".
- Cuando se pone serio de verdad, se queda callado y mira las cascadas.

## En el juego

Escenas escritas en `data/dialogos/mateo.json`: `mateo_reto` (presentación, después del prólogo), `mateo_moto`, `mateo_cerdos`, `mateo_cita` y `mateo_pasaje`, con los corazones y la confianza de la tabla de arriba.

- `mateo_cita` no pide el estado `interes`, porque el juego todavía no lo pone solo a los 4 corazones. Si Diana dice que sí, pasa directo a `saliendo`; si no, queda la bandera `mateo_solo_amigos`.
- `mateo_cerdos` abre la misión `me_quedo_o_me_voy` (bandera `mision_me_quedo_o_me_voy_abierta`).
- Banderas que ponen sus escenas: `mateo_conocido`, `mateo_moto_vista`, `mateo_cita_vista`, `mateo_solo_amigos` y `mateo_secreto_contado` (ya le contó lo del pasaje).
- Banderas de otros que lee: `prologo_visto`, `lucero_regalada`, `primer_parto`, `fernando_llego` y `gallinas_llegaron` (todavía nadie la pone: debería ponerse cuando llega la primera gallina a la finca).
- Charlas nuevas: la vez que le tiró piedra a un panal y el zorro que le saca gallinas a su mamá (`primera_gallina`).
