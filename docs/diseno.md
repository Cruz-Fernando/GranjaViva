# GranjaViva — Documento de diseño

29 de noviembre de 2026 · Fernando Cruz

Versión original: [documento en Claude](https://claude.ai/artifact/QNaPemSDKrqWWyw19HBKra)

![Maqueta de una mañana de Veranillo en la finca](arte/maqueta-v2.png)

*Arte de concepto: una mañana de Veranillo en la finca de la abuela. Muestra la dirección visual, no es arte final.*

## Visión y gancho

GranjaViva es un simulador de granja y vida en 2D, en pixel art, donde heredas una finca en una vereda andina de Colombia y la sacas adelante cuidando animales con criterios reales de zootecnia. Es del mismo género acogedor de granjas que popularizó Stardew Valley, pero con mundo, personajes, historia y estilo propios.

**Frase de venta:** "Una granja donde los animales no son decoración: comen, enferman, heredan rasgos y viven mejor o peor según cómo los cuides."

**Pilares de diseño**

1. **Animales vivos:** salud, nutrición, genética y bienestar con reglas simples basadas en ciencia animal real.
2. **Campo colombiano:** temporadas de lluvia y sequía en lugar de cuatro estaciones, pisos térmicos, mercado campesino y trabajo comunitario.
3. **Ritmo acogedor:** nada castiga duro. Un error de manejo enseña, no arruina la partida.
4. **Alcance de estudiante:** cada sistema empieza mínimo y crece por fases.

**Qué tomamos del género:** el ciclo de días con energía, sembrar y cosechar, criar animales, un pueblo con relaciones, fabricar objetos y mejorar la finca.

**Qué es nuevo:** zootecnia con datos reales, clima bimodal colombiano, fincas en varios pisos térmicos, convites comunitarios y una cooperativa de productores.

**Público:** jugadores de juegos de granja que quieren algo más de profundidad, y estudiantes o gente del campo que reconozcan su realidad. Plataforma inicial: PC (Linux y Windows), un jugador.

## Ambientación

El juego ocurre en la vereda **Los Chorros**, cerca de Pueblo Chitaga, en una montaña andina. Diana Valentina, estudiante de zootecnia, vuelve de la ciudad para recuperar la Finca La Esperanza de su abuela Inés, abandonada hace años. La moneda es el **Durazno (Dz)**.

> La historia completa, los personajes con sus casas, los Proyectos de la Junta, las misiones, los festivales y el mapa están en [Historia y mundo](historia.md). Si algo de este documento choca con ella, manda la historia.

**El año: dos lluvias y dos veranos.** En lugar de primavera, verano, otoño e invierno, el año sigue el régimen bimodal de buena parte de los Andes colombianos. Cada temporada dura 28 días de juego.

| Temporada | Clima | Efecto en la finca |
| --- | --- | --- |
| Verano grande | Seco y soleado | Riego obligatorio, pasto escaso, estrés por calor en animales |
| Primeras lluvias | Lluvias frecuentes | Siembra fuerte, barro, más parásitos y cojeras |
| Veranillo | Seco corto | Cosecha de granos, secado de café y maíz |
| Segundas lluvias | Lluvias intensas | Derrumbes en caminos, hongos en cultivos, pasto abundante |

**Pisos térmicos.** La finca se extiende montaña arriba en zonas que se desbloquean: tierra templada (inicio), tierra caliente abajo junto al río, y tierra fría arriba. Cada piso cambia qué cultivos crecen y qué razas se adaptan. El páramo existe en el mapa como zona protegida: no se cultiva, se cuida.

**Eventos de clima.** Cada año puede caer un año de El Niño (más sequía) o de La Niña (más lluvia). La radio comunitaria lo anuncia con una temporada de anticipación para que el jugador se prepare.

**Tono visual y sonoro.** Pixel art de 16x16, paleta verde y terracota, neblina en las mañanas. Música con instrumentos andinos y de cuerda (tiple, guitarra, flauta), sin copiar canciones existentes.

## Bucle de juego y mecánicas núcleo

Un día de juego dura unos 14 minutos reales, de 6:00 a 24:00, y el jugador decide cómo gastar su tiempo y su energía.

**Bucle diario**

1. Revisar la radio: pronóstico, precios del mercado, noticias de la vereda.
2. Atender animales: agua, ración, revisión rápida de salud y ordeño o recolección.
3. Trabajar la tierra: sembrar, regar, deshierbar, cosechar.
4. Ir al pueblo: vender, comprar, hablar con vecinos, cumplir encargos.
5. Fabricar y mejorar: abono, concentrado casero, cercas, corrales.
6. Dormir: se guarda la partida y se simula la noche (crecimiento, partos, enfermedades).

**Energía y tiempo.** Cada acción gasta energía. Comer recupera; trabajar bajo lluvia fuerte cansa más. Pasar la medianoche penaliza la energía del día siguiente, sin perder objetos.

**Cultivos.** Se diseñan por piso térmico y temporada. Ejemplos iniciales:

| Cultivo | Piso | Días a cosecha | Uso |
| --- | --- | --- | --- |
| Fríjol | Templado | 10 | Venta, cocina |
| Maíz | Templado | 14 | Venta, alimento animal, ensilaje |
| Plátano | Templado y caliente | Perenne, cada 7 | Venta, cocina |
| Café | Templado | Perenne, 1 cosecha por lluvias | Producto principal, procesado |
| Papa | Frío | 12 | Venta, cocina |
| Pasto de corte | Todos | Rebrota cada 5 | Forraje para animales |

**Cómo quedó en el juego (Fase 1, primera versión).** Valores iniciales, se ajustan en `data/` desde el Inspector:

| Regla | Valor |
| --- | --- |
| Energía máxima | 100 |
| Azadón / regadera / sembrar / cosechar | 2 / 1 / 0 / 0 de energía |
| Dormir | llena la energía; si trasnocha (después de medianoche), 70 % |
| A las 2:00 a. m. | Diana se queda dormida donde esté |
| Sin energía | no puede usar herramientas, sin otro castigo |
| Crecimiento | un día por cada noche con la tierra regada; la tierra se seca cada noche |
| Fríjol / maíz / pasto de corte | 10 / 14 / 8 días; el pasto rebrota cada 5 |
| Papa / fresa | 12 / 8 días; la fresa rebrota cada 4 |
| Cosecha | 3 fríjoles / 2 mazorcas / 4 de pasto / 3 papas / 2 fresas |
| Regalo de la abuela al empezar | 15 semillas de fríjol, 10 de maíz, 10 de pasto, 5 papas de semilla y 5 plántulas de fresa |
| Zona para arar | cualquier pasto o tierra libre de la finca |
| Mochila | 36 espacios; los 12 primeros son la barra. Se apila hasta 99; las herramientas van de a una |
| Mochila llena | no se cosecha ni se recoge hasta hacer espacio |
| Cajón de envío | junto a la casa; lo que se deja se vende esa noche a `precio_venta` (las herramientas no) |
| Guardado | cada mañana al despertar, en `user://save.json` con número de versión |

**Ganar terreno y construir.**

| Acción | Herramienta | Energía | Da |
| --- | --- | --- | --- |
| Talar un árbol (los del borde no se talan) | hacha, 4 golpes | 2 por golpe | 5 leña |
| Quitar un arbusto | hacha | 2 | 1 leña, 1 fibra |
| Romper una piedra | pico, 2 golpes | 2 por golpe | 2 piedras |
| Arrancar maleza | a mano (E) o cualquier herramienta menos la regadera | 0 | 1 fibra |
| Quitar una cerca o un portón | hacha | 2 | vuelve a la mochila |
| Quitar camino de piedra / desarar tierra vacía | pico | 2 | vuelve a la mochila / pasto |

| Receta (mochila) | Ingredientes |
| --- | --- |
| 2 cercas de madera | 1 leña |
| 1 portón | 4 leña |
| 2 caminos de piedra | 1 piedra |

| Terreno por comprar | Precio |
| --- | --- |
| El Cafetal viejo (noreste) | 1.000 Dz |
| La Vega (sureste) | 2.500 Dz |

Diana empieza con 500 Dz.

**Suelo vivo.** Cada parcela tiene fertilidad y humedad. Sembrar lo mismo seguido gasta el suelo; rotar con leguminosas (fríjol) lo recupera. El estiércol de los animales se composta y vuelve al suelo, así que cultivos y animales se alimentan entre sí.

**Fabricación.** Recetas para compost, bloques nutricionales, ensilaje, cercas, comederos, beneficiadero de café, quesos y arequipe. Las recetas avanzadas se aprenden de vecinos mayores, no de una tienda.

## Sistema de zootecnia

Este es el corazón de GranjaViva: cada animal es un individuo con ficha propia, y su producción sale de cuatro factores que el jugador controla. Las cifras exactas quedan pendientes de revisar con Diana.

$$
\text{Producción del día} = \text{Potencial genético} \times \text{Nutrición} \times \text{Salud} \times \text{Bienestar}
$$

Cada factor va de 0 a 1. Un animal de buena genética mal alimentado rinde poco, y uno criollo bien cuidado rinde con constancia.

**Especies por fase**

| Especie | Fase | Producto | Detalle propio |
| --- | --- | --- | --- |
| Gallina criolla | MVP | Huevos, carne | Postura cae con calor y con poca proteína |
| Vaca de leche | MVP | Leche, crías | Ordeño, cojeras en barro, mastitis |
| Cerdo | Fase 2 | Carne, crías | Camadas grandes, sensible a la mala higiene |
| Cabra | Fase 3 | Leche, queso | Ramonea, tolera tierra seca |
| Cuy | Fase 3 | Carne | Ciclo rápido, ideal en tierra fría |
| Abejas | Fase 3 | Miel, polinización | Suben el rendimiento de cultivos cercanos |

**1. Nutrición.** La ración se arma con tres nutrientes visibles: energía, proteína y fibra, más sal mineralizada. Cada alimento aporta una mezcla (pasto, maíz, fríjol, concentrado, café en pulpa ensilada). Una barra muestra si el animal está en déficit, en su punto o en exceso. Los animales tienen **condición corporal** de 1 a 5, que sube o baja despacio según la ración.

**2. Salud.** Las enfermedades tienen causas que se pueden prevenir:

- Parásitos: suben en lluvias. Se previenen rotando potreros y desparasitando.
- Cojeras: por barro y corrales sucios.
- Mastitis: por ordeño sin higiene.
- Enfermedades vacunables: una jornada de vacunación llega a la vereda dos veces al año.

El jugador ve síntomas (decaimiento, menos apetito, fiebre al usar el termómetro), no una barra de vida. El diagnóstico es un minijuego corto: observar, medir, decidir tratamiento o llamar a la veterinaria del pueblo.

**3. Genética.** Cada animal tiene cinco rasgos con valor de 0 a 100: producción, tolerancia al calor, rusticidad (resistencia a enfermedad), fertilidad y temperamento. Una cría hereda el promedio de sus padres más una variación aleatoria. La **heredabilidad** cambia por rasgo: la producción se hereda más que la fertilidad. Cruzar parientes cercanos sube la **consanguinidad** y baja rusticidad y fertilidad, así que llevar el registro genealógico importa.

Las razas son plantillas de rasgos iniciales. Las razas criollas (por ejemplo Blanco Orejinegro o Romosinuano) rinden menos leche pero toleran mejor el clima y las enfermedades; las razas especializadas producen más pero exigen más cuidado.

**4. Bienestar.** Se mide con las cinco libertades del bienestar animal: sin hambre ni sed, sin incomodidad, sin dolor ni enfermedad, libre de expresar su comportamiento y sin miedo ni angustia. Sombra, espacio, compañía de su especie y trato tranquilo suben el bienestar. El trato brusco o el hacinamiento lo bajan y se nota en producción y en el ánimo del animal.

**Libreta de campo.** Todo animal tiene ficha: nombre, padres, peso, condición corporal, vacunas, partos y producción. La libreta muestra gráficas simples, así el jugador aprende a llevar registros como en una finca real.

**Reproducción.** Celo, monta o inseminación, gestación con duración comprimida (por ejemplo, una vaca gesta en una temporada de juego), parto con posible asistencia y crías que necesitan calostro el primer día.

## Pueblo, personajes y economía

El pueblo de la vereda tiene una plaza, la tienda, la iglesia, la escuela, el puesto de salud animal y la sede de la cooperativa. Todos los personajes son originales.

| Personaje | Rol | Qué aporta al juego |
| --- | --- | --- |
| Doña Ruperta | Vecina mayor, amiga de la abuela | Enseña recetas y remedios tradicionales |
| Dra. Camila Ortiz | Médica veterinaria y zootecnista del pueblo | Diagnósticos, vacunas, consejos de manejo |
| Don Aurelio | Tendero | Compra, venta, crédito pequeño |
| Yeison | Conductor de la chiva | Lleva productos al mercado del municipio |
| Profe Marleny | Maestra de la escuela | Encargos educativos, feria escolar |
| Mateo | Joven que quiere irse a la ciudad | Arco de historia sobre quedarse en el campo |
| Lucía | Apicultora | Abejas y polinización |
| Don Efraín | Presidente de la junta de acción comunal | Convites, cooperativa, eventos |

**Relaciones.** Amistad de 0 a 10 corazones, que sube con conversaciones, regalos y ayuda en convites. Algunos personajes adultos se pueden cortejar y casarse con ellos; la pareja ayuda en la finca. Cada nivel de amistad abre un evento con escena corta.

**Economía.** Tres canales de venta con reglas distintas:

1. **Tienda del pueblo:** precio fijo y bajo, siempre disponible.
2. **Mercado campesino de los domingos:** precio más alto, cambia con la oferta. Si todos venden tomate, el tomate baja. Permite trueque.
3. **Cooperativa:** compra leche y café con prima por calidad. La calidad depende de la salud y la nutrición del animal o del beneficio del café.

**Calidad del producto.** Leche, huevos y café salen en grados (corriente, buena, excelente). Esto conecta la zootecnia con la plata: cuidar bien paga más.

## Mecánicas nuevas

Además de la zootecnia, cinco mecánicas diferencian a GranjaViva de otros juegos del género.

| Mecánica | Cómo funciona | Fase |
| --- | --- | --- |
| Convites | Una vez por temporada la vereda se reúne a arreglar un camino, una escuela o un puente. Ayudar sube la amistad con todos y desbloquea zonas del mapa. | Fase 2 |
| Cooperativa de productores | El jugador se asocia, aporta producto y vota decisiones (comprar un tanque de frío, una despulpadora). Las mejoras compartidas suben precios para toda la vereda. | Fase 3 |
| Radio comunitaria | Cada mañana da pronóstico, precios y alertas (brote de parásitos, aviso de El Niño). Planear con ella es parte de jugar bien. | MVP |
| Restauración de la quebrada | Sembrar árboles nativos, hacer cercas vivas y proteger el nacimiento de agua. Vuelven aves y polinizadores, y sube la humedad del suelo en verano. | Fase 3 |
| Sistema silvopastoril | Mezclar pasto, arbustos forrajeros y árboles en el potrero. Da sombra (bienestar), forraje en sequía (nutrición) y madera. | Fase 2 |

**Rotación de potreros.** El potrero se divide en lotes con cerca. Si los animales se quedan mucho en un lote, el pasto se agota y suben los parásitos. Moverlos a tiempo es una decisión diaria pequeña con efecto grande, y un buen ejemplo de cómo el juego enseña manejo real.

## Arquitectura técnica en Godot 4

El juego se hace en Godot 4 con GDScript y en 2D, con la lógica de simulación separada de las escenas. Así la genética y la nutrición se prueban con tests sin abrir el juego, y la GTX 1650 sobra para este tipo de proyecto.

**La simulación vive aparte de las escenas, así se prueba sola**

```mermaid
flowchart TB
  subgraph E["Escenas: lo que el jugador ve"]
    direction LR
    E1["Mundo<br/>TileMapLayer y lotes, cambio de mapa"]
    E2["Jugador<br/>movimiento, energía, herramientas"]
    E3["Animal<br/>sprite y estados, muestra su ficha"]
    E4["Interfaz<br/>HUD, inventario, libreta de campo"]
  end
  subgraph A["Autoloads: servicios globales"]
    direction LR
    A1["TimeManager<br/>hora, día, temporada; emite day_ended"]
    A2["WeatherManager<br/>lluvia, Niño, Niña; pronóstico de radio"]
    A3["EventBus<br/>señales globales; desacopla sistemas"]
    A4["SaveManager<br/>guarda en JSON al dormir"]
  end
  subgraph S["Simulación: clases puras, con pruebas en GUT"]
    direction LR
    S1["AnimalSim<br/>nutrición, salud, bienestar diario"]
    S2["Genetics<br/>herencia de rasgos, consanguinidad"]
    S3["CropSim<br/>crecimiento, suelo, humedad, rotación"]
    S4["Market<br/>precio por oferta, calidad del producto"]
  end
  subgraph D["Datos: Resources .tres editables en Godot"]
    direction LR
    D1["BreedData<br/>rasgos base de cada raza"]
    D2["AnimalData<br/>ficha individual, padres y registros"]
    D3["CropData<br/>piso y temporada, días a cosecha"]
    D4["ItemData<br/>alimentos, nutrientes y recetas"]
  end
  E -- "escuchan señales y piden servicios" --> A
  A -- "al terminar el día, corre la simulación" --> S
  S -- "lee plantillas y fichas" --> D
```

Las escenas solo dibujan y reciben input. Cuando el jugador duerme, el reloj emite el fin del día y la capa de simulación calcula a todos los animales y cultivos de una vez, no en cada frame.

**Decisiones técnicas**

- **Resolución:** 640x360 escalada a pantalla completa con escalado entero, para que el pixel art se vea nítido.
- **Datos:** razas, cultivos y objetos como `Resource` (.tres). Diana o cualquiera puede ajustar números desde el editor sin tocar código.
- **Guardado:** un archivo JSON por partida, con versión de formato para no romper partidas viejas.
- **Pruebas:** GUT (Godot Unit Test) para la capa de simulación.
- **Control de versiones:** Git en GitHub desde el primer día, con Git LFS para imágenes y audio.

**Herramientas en CachyOS**

| Necesidad | Herramienta | Nota |
| --- | --- | --- |
| Motor | Godot 4 | Paquete `godot` en los repositorios de Arch/CachyOS |
| Pixel art | Pixelorama o Aseprite | Pixelorama es libre y hecho en Godot |
| Música | LMMS | Libre, corre bien en Linux |
| Efectos de sonido | jsfxr | Generador en el navegador |
| Assets temporales | Paquetes CC0 de 16x16 | Para no bloquearse por el arte en el MVP |

**Estructura de carpetas propuesta**

```
granja-viva/
  autoload/      TimeManager, WeatherManager, EventBus, SaveManager
  sim/           AnimalSim, Genetics, CropSim, Market
  data/          breeds/, crops/, items/ (.tres)
  scenes/        world/, player/, animals/, ui/
  assets/        sprites/, tiles/, audio/
  tests/         pruebas GUT de sim/
```

## Hoja de ruta

Con unas 10 a 12 horas por semana, el MVP jugable llega en unos 3 meses y la demo completa en poco más de un año. Son estimaciones para un estudiante que trabaja solo y ajustan al ritmo del semestre.

**El MVP llega en unos 3 meses; cada fase cierra con algo jugable**

| Fase | Duración | Contenido | Puerta para pasar a la siguiente |
| --- | --- | --- | --- |
| **0 · Preparación** | 2 semanas | Instalar Godot 4, crear el repositorio y hacer un tutorial 2D. Prototipo: caminar por la finca y entrar a la casa | El personaje se mueve y cambia de mapa |
| **1 · MVP** | unos 3 meses | 1 temporada (Primeras lluvias), ciclo de día, energía y dormir. 4 cultivos: fríjol, maíz, pasto de corte y plátano. Gallinas y 1 vaca con nutrición, salud básica y bienestar. Tienda del pueblo, radio comunitaria y 3 personajes. Guardado y libreta de campo sencilla | Se juega una temporada y el manejo cambia la producción |
| **2 · Vida en la vereda** | unos 3 meses | 4 temporadas, genética y reproducción con registro genealógico. Cerdos y mercado campesino con precios por oferta. 8 personajes con amistad, eventos y convites. Silvopastoreo y rotación de potreros | Un año completo jugable y Diana valida la zootecnia |
| **3 · Finca completa** | unos 4 meses | Tierra caliente y fría, café con beneficiadero. Cabras, cuyes y abejas; cooperativa; restaurar la quebrada. Años de El Niño y La Niña, matrimonio | Contenido para dos años de juego |
| **4 · Pulido y demo** | unos 2 meses | Arte y música propios en lugar de assets temporales. Pruebas con amigos, balance y demo pública en itch.io | — |

No se pasa a la siguiente fase sin cumplir su puerta. Si una fase se alarga, se recorta contenido de esa fase, nunca se adelanta trabajo de la siguiente.

**Primeras dos semanas, paso a paso**

- [x] Instalar Godot 4 en CachyOS y crear el repositorio `GranjaViva` en GitHub.
- [x] Hacer un tutorial corto de 2D en Godot (movimiento y TileMapLayer).
- [x] Crear el autoload `TimeManager` con reloj de día y fin del día al dormir.
- [ ] Dibujar o descargar un set CC0 de 16x16 para la finca.
- [ ] Revisar con Diana la lista de rasgos y enfermedades del MVP.

## Riesgos, preguntas abiertas y rol de Diana

El mayor riesgo es el alcance: un juego de granja completo es mucho trabajo para una sola persona, por eso todo se corta por fases.

| Riesgo | Mitigación |
| --- | --- |
| El alcance crece sin control | Nada entra al MVP si no está en la lista de la Fase 1; las ideas nuevas van a un archivo de pendientes |
| La zootecnia se vuelve tediosa | Automatizar lo repetitivo con mejoras (bebederos, comederos); el detalle se muestra solo cuando hay un problema |
| El arte toma demasiado tiempo | Empezar con assets libres CC0 de 16x16 y reemplazarlos por arte propio en la Fase 4 |
| Perder motivación a mitad del semestre | Metas cortas de 2 semanas y una versión jugable al final de cada fase |
| Perder el proyecto por un disco dañado | Repositorio en GitHub desde el día uno |

**Rol de Diana (asesora de zootecnia).** Diana puede revisar y ajustar:

- [ ] Los rasgos genéticos y sus heredabilidades aproximadas.
- [ ] Las enfermedades del MVP, sus causas, síntomas y tratamientos.
- [ ] Los nutrientes de cada alimento y la ración de cada especie.
- [ ] Qué razas criollas colombianas incluir y sus rasgos.
- [ ] Que el bienestar animal se represente con respeto y de forma realista.

**Preguntas abiertas**

- ¿Los animales pueden morir, o solo enfermar y recuperarse? Recomiendo que no mueran en el MVP para mantener el tono acogedor.
- ¿Se incluye sacrificio para carne o solo productos como huevos, leche y miel?
- ¿Juego en español con traducción al inglés más adelante?
- ¿Quieres un personaje del pueblo inspirado en Diana, por ejemplo una zootecnista joven?
