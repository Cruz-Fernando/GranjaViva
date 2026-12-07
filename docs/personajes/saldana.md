# Ing. Rodrigo Saldaña

| | |
| --- | --- |
| id | `saldana` |
| Edad | 48 |
| Vive | En la ciudad. Cuando visita, en un cuarto de arriba de `panaderia_mogolla` |
| Trabaja | Inversiones Altamira. En el pueblo: `cooperativa`, `casa_comunal`, `plaza` |
| Cumpleaños | Verano grande 3 |
| Romance | No |
| Aparece | Desde el acto 2 (Veranillo del año 1), dos o tres días por temporada |

## Quién es

Rodrigo Saldaña es ingeniero forestal y representante de Inversiones Altamira, una empresa que compra fincas para sembrar pinos y vender la madera. Es educado, ordenado, habla con cifras y carga una tableta a todas partes. Tiene dos hijas en Bogotá y de verdad cree que los pinos son progreso para regiones que "no producen".

No es malo: es un hombre que dejó de mirar lo que no cabe en una hoja de cálculo. Le da miedo el barro y le da más miedo la gente que no le cree.

## Cómo es con Diana: el adversario que cambia

- **Empieza distante:** 0 corazones y 5 de confianza. En la historia principal siempre termina cambiando su informe a favor de la vereda. Lo que cambia según Diana es **cómo termina con ella**.
- **Diana puede ser dura o curiosa.** Las respuestas duras ("Váyase de aquí") le bajan cariño, pero le suben 2 a Efraín y a Julián. Las curiosas ("¿Por qué pinos?") le suben confianza.
- **Los datos lo convencen:** mostrarle la libreta digital con los registros de leche y agua le sube +10 de confianza. Es la única persona del juego a la que lo que más le llega son los números.
- **Al final:** si tiene 6 corazones o más, después de la historia vuelve cada temporada con sus hijas a comprarle a Diana. Si tiene menos, se va y no vuelve, aunque cambie el informe.

## Forma de ser

| Rasgo | Valor |
| --- | --- |
| Cariño inicial | 0 corazones |
| Confianza inicial | 5 |
| Perdón | normal |
| Chisme | 0,5 |
| Celoso | 0,0 |
| Valora | negocio, novedad, palabra |
| Red | `aurelio`, `rosalba` |

## Regalos

| Ama | Le gusta | Le disgusta | Odia |
| --- | --- | --- | --- |
| *Café tostado de la finca* de calidad excelente, *queso campesino* de calidad excelente, *mermelada de durazno* | Frutas, *miel*, *almojábanas* | Comida cruda (huevos crudos, maíz sin cocinar) | *Abono* o *compost* ("¡Mis zapatos!") |

## Qué le pide a Diana

| Confianza | Favores |
| --- | --- |
| 0 a 29 | Indicaciones para llegar a una finca, recomendarle dónde almorzar |
| 30 a 59 | Mostrarle la finca de Diana, explicarle cómo funciona la cooperativa |
| 60 a 79 | Darle los registros de la libreta para su informe |
| 80 a 100 | Llevarlo a los nacimientos del páramo |

## Historias por corazones

| Corazones | Confianza | Escena | Qué pasa |
| --- | --- | --- | --- |
| 0 | — | `saldana_llegada` | Acto 2: llega en camioneta y se le hunde una llanta en el barro de la vereda |
| 2 | 20 | `saldana_cifras` | Le explica a Diana por qué los pinos "dan más" |
| 4 | 40 | `saldana_finca` | Visita la finca de Diana. Pisa el compost |
| 6 | 60 | `saldana_vereda_natal` | El secreto |
| 7 | 70 | `saldana_perdido` | Abre la misión "El ingeniero perdido" |

## Secreto

**Saldaña nació en una vereda de Boyacá que se vendió entera para pinos** cuando él tenía diez años. El agua se secó en cinco años y su mamá lloró el día que se fueron. Nunca se lo ha contado a nadie, ni a sus hijas.

- Si Diana se lo cuenta a Rosalba, el pueblo lo mira con otros ojos: unos con lástima y otros con rabia. Saldaña queda con molestia 3 y no vuelve en una temporada.
- Si Diana se lo guarda, en la reunión de la plaza del acto 3 él mismo lo cuenta frente a la vereda. Es el momento en que la vereda decide quedarse.

## Resentimiento y reconciliación

**Gesto:** invitarlo a la finca y mostrarle la libreta. Diana le pasa unas botas de caucho antes de que él lo pida.

## Horario

Solo aparece los días de visita: tres días en Veranillo y Segundas lluvias del año 1, y dos días por temporada en el año 2. Rosalba avisa el día antes.

| Hora | Días de visita | Con lluvia |
| --- | --- | --- |
| 7:00 a 8:00 | `panaderia_mogolla` (desayuno) | Igual |
| 8:00 a 12:00 | `cooperativa` | Igual |
| 12:00 a 13:00 | `plaza` | `panaderia_mogolla` |
| 13:00 a 17:00 | `vereda`, visita fincas, pasa por `casa_efrain` | `casa_comunal` |
| 17:00 a 19:00 | `plaza`, hablando por teléfono bajo la ceiba | `panaderia_mogolla` |
| 19:00 | `panaderia_mogolla` (arriba) | Igual |

## Cómo habla

- Formal y con datos: "Con todo respeto, los números no mienten".
- "Señorita Diana" hasta los 4 corazones; "Diana" después.
- Cuando está incómodo, mira la tableta.
- Al cambiar, empieza a usar palabras del pueblo y se ríe de sí mismo: "Ya digo 'ahoritica', qué peligro".

## En el juego

Escenas escritas en `data/dialogos/saldana.json`: `saldana_llegada` (presentación, con la bandera `altamira_llego`), `saldana_cifras`, `saldana_finca`, `saldana_vereda_natal` y `saldana_perdido`, con los corazones y la confianza de la tabla de arriba.

- Dato nuevo: su mamá le decía "sumercé" y le enseñó que "el monte no se pregunta, se camina". Lleva casi cuarenta años sin caminar un monte.
- La respuesta dura de `saldana_llegada` le baja 3 de cariño a él, pero el +2 a Efraín y a Julián no se puede poner desde su archivo (los efectos de una escena solo tocan al que habla). Queda para el código o para sus archivos.
- `saldana_perdido` abre la misión `ingeniero_perdido`: sube solo al nacimiento a medir el caudal.
- Sus charlas de pinos ("los números no mienten", "progreso") solo salen hasta los 3 corazones; después habla de dudas, de su hija que quiere ser veterinaria y de la libreta de Diana.
- Banderas que ponen sus escenas: `saldana_conocido`, `saldana_cifras_vista`, `saldana_finca_vista` y `saldana_secreto_contado`.
- Banderas de otros que lee: `altamira_llego` (la pone el acto 2), `gallinas_llegaron` (todavía nadie la pone), `lucero_regalada` y `primer_parto`.
- Charlas nuevas: la abeja que le picó la mano de la tableta y, desde 4 corazones, que debajo de un pinar no florece nada para las abejas (lo aprendió de Lucía).
