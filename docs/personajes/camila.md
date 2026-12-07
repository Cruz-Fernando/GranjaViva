# Dra. Camila Ortiz

| | |
| --- | --- |
| id | `camila` |
| Edad | 34 |
| Vive | Cuarto de arriba de `puesto_salud` |
| Trabaja | `puesto_salud` y ronda de fincas en la vereda |
| Cumpleaños | Segundas lluvias 14 |
| Romance | No, pero puede terminar con Fernando (ver [romance](relaciones.md#fernando-queda-libre)) |
| Fase | 1 (MVP) |

## Quién es

Camila es médica veterinaria y zootecnista de Bucaramanga. Llegó a Chitaga hace cinco años a hacer su año rural y se quedó porque nadie más quería el puesto. Atiende partos a las tres de la mañana, cobra lo que la gente puede pagar y pelea con los remedios caseros que, según ella, matan más animales que las enfermedades.

Es directa, seca y con un humor que no todos entienden. Trabaja demasiado y casi nunca se sienta a comer. En el pueblo la respetan, pero pocos son sus amigos.

## Cómo es con Diana: la mentora exigente

- Ve en Diana a una colega que todavía no se ha graduado. La **pone a prueba**: le plantea casos ("¿Qué le revisaría primero a una vaca que no come?") con tres respuestas. Si acierta, +5 de confianza; si falla, se lo corrige sin castigo.
- Se fija en los animales de Diana aunque no se lo pidan. Si un animal lleva 2 días enfermo sin tratamiento o con bienestar bajo, le da molestia 1: "Usted sabe más que eso".
- Si los animales de Diana están todos sanos al final de la temporada, +5 de cariño: es lo que más la conmueve.
- Choca con la abuela Inés por los remedios caseros. No la regaña a ella, regaña a Diana.
- Con mucho cariño y confianza le ofrece a Diana ser su **auxiliar en la vereda**: atender llamadas simples a cambio de Duraznos y medicamentos más baratos.

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 1 corazón |
| Confianza inicial | 25 |
| Perdón | normal |
| Chisme | 0,3 |
| Celoso | 0,3 |
| Valora | animales, palabra, novedad |
| Red | `fernando`, `marleny`, `ines` |
| Ánimo propio | No |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Miel* (para la garganta), *orquídea*, *café tostado de la finca* | Huevos, *queso campesino*, *durazno*, frutas, plátano | *Remedio casero* ("¿Penca de sábila para la mastitis?") | *Aguardiente* |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Llevarle huevos o leche, pasarle un frasco a un vecino |
| 30 a 59 | Ayudarle a sostener un ternero en una vacuna, tomar la temperatura de los animales de la finca dos días |
| 60 a 79 | Cuidar un animal enfermo del vecino en la finca de Diana, atender una llamada de la vereda cuando ella no puede |
| 80 a 100 | Decidir si se queda en Chitaga (ver secreto) |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 2 | 25 | `camila_primer_caso` | Le pregunta a Diana qué estudió y la pone a prueba con su primer caso |
| — | — | `camila_parto` | Con la bandera `primer_parto`: revisa calostro, ombligo con yodo y placenta (si no sale a las 12 horas, no se jala). Si Diana lo anotó todo, la felicita a su manera (`camila_parto_elogio`) |
| — | — | `camila_desmayo` | Con la bandera `diana_se_desmayo` (la pone el juego cuando Diana se desmaya): la regaña con cariño ("Usted también es un animal. Mamífero"), le explica que le cobró 50 Dz por la visita y que el agua de panela con sal de la abuela sí sirve. Si Diana pide rebaja, sigue `camila_desmayo_precio` |
| 4 | 40 | `camila_vaca_no_come` | Abre la misión "La vaca que no come" |
| 6 | 50 | `camila_almuerzo` | Diana la obliga a almorzar. Camila cuenta por qué se quedó en Chitaga |
| 8 | 60 | `camila_oferta` | El secreto |
| 10 | 80 | `camila_auxiliar` | Le ofrece a Diana ser su auxiliar. Le da el *maletín de la doctora* |

## Secreto

**Tiene una oferta de una clínica grande en Bucaramanga**, con buen sueldo y horario fijo. Está cansada y no le ha contestado a nadie.

- Si Diana se lo cuenta a Rosalba, el pueblo entero le pide que no se vaya y Camila se siente presionada: molestia 3.
- Favor de vida: con confianza 80, Camila le pregunta a Diana qué haría ella. Si el Proyecto del Puesto de salud animal ya está completo, se queda feliz. Si no, se queda "una temporada más", y la decisión final se aplaza hasta que el proyecto esté listo.

## Celos

**Celos de oficio:** si Diana compra medicamentos en la tienda de Don Aurelio en lugar del puesto, o lleva un animal al veterinario de Vega Caliente, le da celos 1. "Allá venden lo que sea sin preguntar".

## Resentimiento y reconciliación

**Gesto:** curar a un animal enfermo de la finca y llevarle el registro sanitario completo en la libreta. Camila lo lee entero, en silencio, y dice: "Bueno. Esto sí es trabajo".

## Horario

| Hora | Lunes, miércoles, jueves | Martes y viernes | Sábado | Domingo | Con lluvia |
| --- | --- | --- | --- | --- | --- |
| 6:00 a 7:00 | `puesto_salud` (arriba) | `puesto_salud` (arriba) | `puesto_salud` (arriba) | `puesto_salud` (arriba) | Igual |
| 7:00 a 12:00 | `puesto_salud` | `puesto_salud` | `puesto_salud` | `panaderia_mogolla` (desayuno largo) | Igual |
| 12:00 a 13:00 | `puesto_salud` (no almuerza) | `panaderia_mogolla` | `puesto_salud` | `plaza` | `puesto_salud` |
| 13:00 a 17:00 | `puesto_salud` | Ronda de fincas en `vereda` | `puesto_salud` | `puesto_salud` (arriba) | `puesto_salud` |
| 17:00 a 19:00 | `puesto_salud` | `vereda`, vuelve caminando | `plaza` | `plaza` | `puesto_salud` |
| 19:00 a 23:00 | `puesto_salud` (arriba) | `puesto_salud` (arriba) | `puesto_salud` (arriba) | `puesto_salud` (arriba) | Igual |

En la ronda de fincas de los martes pasa por la `finca` entre las 14:00 y las 15:00 si Diana tiene un animal enfermo.

## Cómo habla

- Frases cortas y precisas. Usa términos técnicos y después los traduce: "Tiene mastitis. La ubre inflamada, pues".
- Humor seco: "Sobrevivió. El ternero, digo. Usted no sé".
- No usa diminutivos ni "mija". Le dice "colega" a Diana cuando la respeta.
- Cuando algo la conmueve, cambia de tema rápido.

## En el juego

- `camila_parto` y `camila_desmayo` van primero en sus escenas: salen apenas Diana la visita después del parto o del desmayo. Las dos se ven una sola vez aunque la bandera quede puesta.
- El cobro de 50 Dz por el desmayo lo hace el juego (vida y enemigos); la escena solo lo explica.
- Charlas nuevas de primeros auxilios: mordedura de culebra (quieta, sin torniquete, sin chupar ni cortar, al hospital por el suero; lluvias), picadura de abeja (raspar el aguijón, frío; si se hincha la boca o cuesta respirar, al hospital; veranillo) y ratas en el gallinero (salmonela y leptospira, sin veneno al alcance; `primera_gallina`). **Para validar con Diana.**
