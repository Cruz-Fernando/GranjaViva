# Mapas del mundo

Cómo es cada zona por dentro: qué edificios tiene, qué se puede recoger y por dónde se sale. Sale de la sección "Mundo abierto" de [Historia y mundo](historia.md); si algo choca, manda la historia.

Todo el arte es temporal y se dibuja por código (`herramientas/arte_mundo.py`), igual que el de la finca.

## Cómo se conectan

Siguen el mapa de 9 zonas de [Historia y mundo](historia.md). Todas las salidas funcionan en los dos sentidos.

```mermaid
flowchart TB
  P["Páramo de los Frailejones"] -- "borde este / oeste" --- N["Nacimiento de la quebrada"]
  N -- "borde este / oeste" --- B["Bosque de niebla"]
  N -- "sendero de la quebrada" --- V["Vereda Los Chorros"]
  B -- "puente colgante, borde sur / norte de la finca" --- F["Finca La Esperanza"]
  C["Cueva de los Guácharos"] -- "boca de la cueva" --- V
  V -- "camino de la casa, borde oeste / este de la finca" --- F
  V -- "camino real (borde sur)" --- PC["Pueblo Chitaga"]
  PC -- "río arriba (borde este)" --- R["Río Chitaga"]
```

**Las zonas altas se abren con los Proyectos de la Junta** (desde el 08/12/2026). El bosque de niebla se abre con el puente colgante (salidas `SalidaBosque` de la finca y `Salidas/HaciaBosque` del nacimiento) y el páramo con la Reserva del nacimiento (`Salidas/HaciaParamo`). Mientras tanto la puerta no deja pasar y el HUD dice por qué (`Puerta.requiere_bandera` y `aviso_cerrada`); el sendero de la vereda al nacimiento y los regresos siguen abiertos. Ver [encargos y Junta](diseno/encargos_y_junta.md). Sigue cerrado el camino al cerro de la antena, que es parte de la misión de Fernando.

## Finca La Esperanza

La finca de la abuela, donde empieza el juego. Sus mecánicas (talar, arar, construir, terrenos por comprar) están en el [documento de diseño](diseno.md). Lo que tiene para los animales y para orientarse:

- **Gallinero de la abuela** a la derecha del patio de tierra, con la rampa bajando al patio. Está vacío: un aviso en la puerta lo dice.
- **Corral viejo**: el encierro de cerca rota al sur del camino. La historia dice que Diana llega y encuentra "el corral caído". Tiene **4 tramos de cerca caídos** (`Granja/CercaCorral/Tramo1` a `Tramo4`): uno en el lado derecho, uno en el izquierdo y dos abajo; la entrada de arriba queda abierta para que Diana pueda entrar. Cada tramo se arregla con E teniendo **2 cercas de madera en la mano y 1 fibra de fique** en la mochila (las cercas salen de la leña; el fique, de la maleza que enmonta el corral por dentro). El aviso de la entrada (`Granja/AvisoCorral`) cuenta el avance: "4 tramos caídos", "2 de 4 arreglados", "Hay que contarle a la abuela" y, cuando ya llegó la vaca, "Corral de Lucero". Por dentro sigue enmontado y queda libre para el corral de Lucero (`Puntos/corral`).
- **Letrero del mapa** junto al camino de la casa, a pocos pasos de donde aparece Diana. Con E abre el mapa completo: las 9 zonas, los caminos numerados y cómo se llega a cada una, con "Usted está aquí". Los datos están en `data/mapa_mundo.json` y `tests/test_mapa_mundo.gd` avisa si se agrega una zona o una salida y no se pone en el letrero.
- La finca **no tiene generador**: se edita en Godot o con un script que la cargue, la cambie y la guarde.

## Vereda Los Chorros

Montaña verde con cercas de guadua y caminos de tierra. Es el corazón de la vecindad.

- **Las tres cascadas** al norte, cayendo de una peña a un pozo. De ahí sale la quebrada que cruza la vereda.
- **Casa comunal** con el **Tablero de la Junta** afuera. Se puede entrar: sillas, mesa de reuniones, el tablero de los convites, la cabina de la **radio comunitaria** y los equipos de la antena de Fernando.
- **Parada de la chiva** junto a la casa comunal, con banca, letrero y farol.
- **Potrero de Don Efraín** en la loma, detrás de su casa, con cerca de guadua.
- **Apiario de Lucía**: su casa (se entra) y colmenas en fila junto a un jardín de flores.
- Casas de Don Efraín, Doña Ruperta (con su **quesera** al lado) y Mateo, por ahora solo por fuera.
- Junto a la casa de Mateo, un **lote cercado vacío** reservado para la porqueriza del final de su arco.
- Boca de la cueva (cerrada con reja), sendero de la quebrada (tapado por un derrumbe) y camino al **cerro de la antena** (cerrado).
- **Se recoge:** mora de Castilla y uchuva en arbustos junto a las cercas; guayabas y tomate de árbol; guascas y hierbabuena silvestres en el pasto.

## Pueblo Chitaga

En una ladera, con calles empedradas que bajan a la plaza.

- **Plaza** con la ceiba vieja en el centro, bancas y faroles.
- **Iglesia blanca** a un lado (se entra: bancas, altar y la Virgen). Junto a ella, la **casa azul de la abuela Inés** (se entra).
- Frente a la iglesia: **tienda de Don Aurelio** y **panadería La Mogolla** (se entra a las dos; la tienda compra y vende).
- **Escuela** con la **casa de la profe Marleny** al lado y **cooperativa**, por fuera por ahora. **Puesto de salud animal** (se entra: camilla, estante de remedios y escritorio; la Dra. Camila vive en el segundo piso).
- Casas con balcones de madera de colores. La tienda y la panadería tienen segundo piso con cuartos (ahí viven Fernando y el Ing. Saldaña).
- La **chiva de Yeison** en su parada, con la **casa de Yeison** al lado, y los toldos del mercado en la plaza.
- **Cancha de tejo** de arcilla con su tiendita, al occidente del pueblo.
- **Huertos de durazno** en las lomas: duraznos para recoger.
- **El río Chitaga** baja por el borde este, con el **puente de piedra** a la entrada del pueblo. Río arriba se va al mapa del río.

## Río Chitaga

El río baja frío y rápido desde el páramo, de norte a sur.

- **Casa de Julián** (se entra), con una canoa y redes secando.
- **Pozos de trucha**: puntos de pesca marcados con piedras y burbujas.
- **Piedras grandes de lavar**, donde las señoras lavan los domingos.
- **Se recoge:** berros en la orilla y moras silvestres.

## Nacimiento de la quebrada

Arriba del sendero de la quebrada. El agua de Los Chorros brota de un **ojo de agua** entre piedras con musgo y baja hacia la vereda; se cruza por un vado de piedras.

- **Vivero de árboles nativos** de la Junta, para la historia de recuperar el agua.
- Un claro donde talaron el monte, con un aviso de por qué se está secando el nacimiento.
- Helechos, árboles de niebla y berros en la orilla.
- Sale al oeste hacia el páramo y al este hacia el bosque de niebla.

## Páramo de los Frailejones

Pajonal amarillo, frailejones por todas partes, niebla que va y viene y la **laguna del páramo**. Un sendero lleva hasta la orilla. Es zona protegida: no se cultiva.

## Bosque de niebla

Árboles con musgo colgando y orquídeas, helechos y niebla. Una quebrada honda lo cruza de norte a sur y se pasa por el **puente colgante**. Por el sur baja a la finca (borde norte, por el camino del claro) y por el oeste llega al nacimiento.

## Cueva de los Guácharos

Se entra por la boca de la cueva en la vereda (la reja ya está abierta). Piso de piedra, paredes de roca, estalagmitas y guácharos volando. Un aviso dice que más adentro hay minerales: queda para cuando haya luz y herramientas mejores.

## Cómo funciona

| Cosa | Funcionamiento |
| --- | --- |
| Puertas | Pisar el tapete de la puerta lleva al interior; salir por abajo vuelve afuera, frente a la puerta |
| Arbustos y árboles con fruta | Con fruta se ven cargados. Con E se cosechan, lo recogido entra al inventario y vuelven a dar a los días que diga cada planta |
| Plantas silvestres | Aparecen en el pasto, se recogen con E, desaparecen y vuelven a salir en el mismo sitio a los dos días |
| Pesca | En la orilla junto a un pozo de trucha, E lanza; cuando sale "¡Pica!" hay que oprimir E a tiempo. Por ahora no pide caña |
| Puertas cerradas y caminos tapados | Al acercarse sale un aviso que explica por qué no se puede pasar |
| Tienda | Hablarle a Don Aurelio mientras atiende (7:00 a 12:00 y 13:00 a 19:00) trae la respuesta "Quiero comprar y vender", que abre la tienda. Precios según el cariño (`sim/tienda_sim.gd`) |
| Letreros con mapa | Con E abren el mapa del mundo (`scenes/ui/mapa_mundo.gd`). Por ahora hay uno, en la finca |

## Entorno vivo

- Las cascadas tienen el agua en movimiento.
- Los faroles del pueblo y de la vereda se prenden a las 6:30 p. m. y se apagan a las 6:30 a. m.
- Las casas con fogón (Lucía, Efraín, Ruperta y su quesera, Mateo, Inés, Julián, la panadería y la tienda del tejo) echan humo por la chimenea.
- Hay mariposas de día en los jardines y abejas alrededor de las colmenas de Lucía.

## Puntos para los personajes

Cada mapa tiene un nodo `Puntos` con Marker2D donde se paran los personajes según su horario (ver `docs/personajes/`).

| Mapa | Puntos |
| --- | --- |
| Finca | corral, gallinero_puerta |
| Vereda | parada_vereda, tablero_junta, cascadas_pozo, colmenas, loma_efrain, cerro_antena, casa_mateo_puerta |
| Pueblo | plaza_banca_ceiba, plaza_ceiba, mercado_pan, mercado_miel, mercado_trucha, tienda_aurelio_puerta_atras, parada_chiva, cancha_tejo_lanzamiento |
| Río | pozos_trucha_orilla, piedras_lavar, casa_julian_puerta |
| Interiores | tienda_aurelio_mostrador, panaderia_mogolla_mostrador, panaderia_mogolla_mesa, casa_comunal_radio, casa_comunal_equipos, iglesia_banca, puesto_salud_mesa |

Las puertas de los edificios y las llegadas (`Llegadas/Salida...`) también sirven como puntos de las rutas.

## Qué se recoge

| Objeto | Dónde | Vuelve a dar |
| --- | --- | --- |
| Mora de Castilla | Arbustos en la vereda, el pueblo y el río | 3 días |
| Uchuva | Arbustos junto al apiario y en los huertos | 3 días |
| Guayaba | Guayabos en la vereda, solo en lluvias | 4 días |
| Tomate de árbol | Cerca de la casa de Ruperta | 4 días |
| Durazno | Huertos del pueblo, solo en Verano grande y Veranillo | 5 días |
| Guascas | Silvestres en la vereda; brotan desde las primeras lluvias hasta el fin del año | 2 días |
| Hierbabuena | Silvestre en el pasto de la vereda | 2 días |
| Berros | Silvestres en la orilla del río | 2 días |
| Trucha y capitán | Pozos de trucha del río | Siempre |

## Cómo se rehacen

```
python3 herramientas/arte_mundo.py          # dibuja el arte (también el de las zonas altas)
cd granja-viva
godot --headless --import
godot --headless -s ../herramientas/importar_arte_mundo.gd   # arma el TileSet
cd ..
python3 herramientas/generar_mapas.py /tmp/vistas   # escenas y vistas previas en PNG
```

`generar_mapas.py` sirve para crear los mapas la primera vez. Si después se editan en Godot, volver a correrlo borra esos cambios.

## Pendiente

- Tienda de Don Aurelio: el mapa ya tiene el mostrador; la compra y venta la hace el trabajo de la Fase 1, no el de mapas.
- [ ] Caña de pesca como premio de la misión de Julián (`requiere_cana` en PuntoPesca).
- [ ] Revisar con Diana las temporadas de cada fruta (ahora son una aproximación).
- [ ] Interiores de la escuela y la quesera.
