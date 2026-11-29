# Mapas del mundo

Cómo es cada zona por dentro: qué edificios tiene, qué se puede recoger y por dónde se sale. Sale de la sección "Mundo abierto" de [Historia y mundo](historia.md); si algo choca, manda la historia.

Todo el arte es temporal y se dibuja por código (`herramientas/arte_mundo.py`), igual que el de la finca.

## Cómo se conectan

```mermaid
flowchart LR
  F["Finca La Esperanza"] -- "camino de la casa, borde este" --- V["Vereda Los Chorros"]
  V -- "camino real (borde sur)" --- PC["Pueblo Chitaga"]
  PC -- "río arriba (borde este)" --- R["Río Chitaga"]
  V -. "sendero de la quebrada (cerrado)" .- N["Nacimiento"]
  V -. "boca de la cueva (cerrada)" .- C["Cueva de los Guácharos"]
```

Las salidas cerradas se ven en el mapa (un derrumbe en el sendero, una reja en la cueva) y muestran un aviso al acercarse. Se abren cuando se hagan esos mapas.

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

## Cómo funciona

| Cosa | Funcionamiento |
| --- | --- |
| Puertas | Pisar el tapete de la puerta lleva al interior; salir por abajo vuelve afuera, frente a la puerta |
| Arbustos y árboles con fruta | Con fruta se ven cargados. Con E se cosechan, lo recogido entra al inventario y vuelven a dar a los días que diga cada planta |
| Plantas silvestres | Aparecen en el pasto, se recogen con E, desaparecen y vuelven a salir en el mismo sitio a los dos días |
| Pesca | En la orilla junto a un pozo de trucha, E lanza; cuando sale "¡Pica!" hay que oprimir E a tiempo. Por ahora no pide caña |
| Puertas cerradas y caminos tapados | Al acercarse sale un aviso que explica por qué no se puede pasar |
| Tienda | Por ahora el mostrador solo muestra un aviso; la compra y venta está pendiente |

## Entorno vivo

- Las cascadas tienen el agua en movimiento.
- Los faroles del pueblo y de la vereda se prenden a las 6:30 p. m. y se apagan a las 6:30 a. m.
- Las casas con fogón (Lucía, Efraín, Ruperta y su quesera, Mateo, Inés, Julián, la panadería y la tienda del tejo) echan humo por la chimenea.
- Hay mariposas de día en los jardines y abejas alrededor de las colmenas de Lucía.

## Puntos para los personajes

Cada mapa tiene un nodo `Puntos` con Marker2D donde se paran los personajes según su horario (ver `docs/personajes/`).

| Mapa | Puntos |
| --- | --- |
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
python3 herramientas/arte_mundo.py          # dibuja el arte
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
