# API de los sistemas

Señales y funciones públicas de los servicios globales (autoloads) de GranjaViva, para que los mapas, los personajes y la interfaz se conecten sin depender del código interno.

**Regla general:** conéctate a las señales y llama las funciones de esta página. No cambies variables a mano (por ejemplo `Partida.dinero += 10`), porque así nadie se entera del cambio y el HUD queda desactualizado.

**Quién toca qué:** `project.godot`, los autoloads (`autoload/`) y el Input Map los cambia solo el chat de sistemas. Si necesitas una señal, una tecla o una función nueva, anótala en [PENDIENTES.md](PENDIENTES.md) en vez de editarlos.

Los nombres van en español, como el resto del proyecto. Si vienes de un encargo con nombres en inglés, esta es la equivalencia:

| Encargo | En el juego |
| --- | --- |
| `hour_changed`, `day_changed`, `season_changed` | `TimeManager.hora_cambiada`, `dia_empezado` (y `dia_terminado`), `temporada_cambiada` |
| `Wallet.add/spend`, `money_changed` | `Partida.ganar_dinero/gastar_dinero`, `Partida.dinero_cambiado` |
| `Inventory`, `inventory_changed` | `Partida.inventario`, señales `cambio` y `espacio_cambiado` |
| `move_up/down/left/right`, `interact`, `use_tool`, `inventory` | `mover_arriba/abajo/izquierda/derecha`, `interactuar`, `usar_herramienta`, `inventario` |
| `data/items/` | igual: `data/items/` (objetos) y `data/crops/` (cultivos) |

## Orden de carga

`EventBus` → `TimeManager` → `Partida` → `Gente` → `Clima` → `Metas` → `SaveManager`. Cada uno puede usar a los anteriores en su `_ready()`. `Clima` y `Metas` van antes de `SaveManager` a propósito: los tres escuchan `dia_empezado` y el guardado de la mañana tiene que llevar el clima nuevo, los encargos vencidos y el pedido nuevo del día. Un autoload nuevo que no guarde nada puede ir al final.

## TimeManager: el reloj

Un día va de 6:00 a. m. a medianoche en unos 14 minutos reales. El reloj avanza de 10 en 10 minutos. Se puede seguir despierto hasta las 2:00 a. m.; a esa hora Diana se queda dormida donde esté. Hay 4 temporadas de 28 días (el clima bimodal de los Andes): Verano grande, Primeras lluvias, Veranillo y Segundas lluvias.

| Señal | Cuándo |
| --- | --- |
| `hora_cambiada(minuto_del_dia: int)` | cada 10 minutos de juego. Si necesitas solo las horas en punto: `minuto_del_dia % 60 == 0` |
| `dia_terminado(fecha: Fecha)` | al dormir o a las 2:00 a. m., con la fecha del día que termina. Aquí se simula la noche (cultivos, vecinos, venta del cajón) |
| `dia_empezado(fecha: Fecha)` | al despertar, con la fecha nueva. Aquí se guarda la partida |
| `temporada_cambiada(temporada: Calendario.Temporada)` | el día 1 de cada temporada, antes de `dia_empezado` |

| Miembro | Para qué |
| --- | --- |
| `fecha: Fecha` | `dia` (1 a 28), `temporada`, `año`, `texto()`, `dia_de_la_semana()`, `dia_total()` |
| `minuto_del_dia: int` | minutos desde las 0:00; después de medianoche sigue subiendo (1:00 a. m. = 1500) |
| `corriendo: bool` | ponlo en `false` mientras haya un menú o una escena para que el reloj no avance |
| `dormir()` | termina el día (la cama lo llama) |
| `hora_texto() -> String` | "9:10 a. m." |

`Calendario` (en `sim/calendario.gd`) tiene las constantes: `DIAS_POR_TEMPORADA`, `MINUTO_DESPERTAR`, `MINUTO_LIMITE`, `nombre_temporada()` ("Primeras lluvias") e `id_temporada()` ("primeras_lluvias", el id de los datos).

## EventBus: avisos entre sistemas

| Señal | Para qué |
| --- | --- |
| `cambio_de_mapa_pedido(ruta, llegada)` | una puerta pide llevar a Diana a otro mapa, al `Marker2D` `Llegadas/<llegada>`. Una `Puerta` con `requiere_bandera` no lo pide sin esa bandera: dice su `aviso_cerrada` (las del bosque y el páramo, que abren los proyectos de la Junta) |
| `accion_en_celda(celda: Vector2i, accion: StringName)` | Diana usa la herramienta (`&"usar"`) o interactúa (`&"interactuar"`) con la casilla de enfrente |
| `mensaje(texto: String)` | texto corto en el HUD, como "+3 Fríjol". Van en fila: los que llegan juntos se ven uno tras otro (ver abajo) |
| `mensaje_importante(texto: String)` | igual, pero no se descarta aunque la fila esté llena y dura completo. Lo usan el parto, el desmayo y los animales que amanecen enfermos |
| `conversacion_pedida(personaje, regalo: ItemData)` | Diana le habla a un vecino (con un regalo en la mano o `null`) |
| `cajon_envio_abierto` | Diana abrió el cajón de envío; la mochila se abre en modo cajón |
| `animal_llega(especie: StringName, datos: Dictionary)` | llega un animal a la finca, comprado o regalado. `especie` es `&"gallina"` o `&"vaca"`; `datos` puede traer `"raza"` (id de `data/breeds/`), `"nombre"`, `"edad_dias"` y `"dias_prenez"`. Partida lo mete en su instalación (ver [Animales](#animales)). Lucero llega así (ver abajo) |
| `clima_cambiado(hoy: String, manana: String)` | al amanecer y al cargar la partida. Cada uno es `"sol"`, `"nublado"` o `"lluvia"` (ver [Clima](#clima-sol-nublado-o-lluvia)) |
| `radio_pedida` | Diana prende una radio; se abre la ventana con la emisión del día (ver [Radio](#radio-comunitaria)) |
| `cria_nacida(especie, madre: String, cria: String)` | al amanecer, si anoche nació una cría en la finca (el parto de Lucero: Aurora). Gente pone la bandera `primer_parto` |
| `mapa_cargado(ruta: String)` | `main` ya armó el mapa nuevo (`ruta` es su escena). Para lo que depende de dónde está Diana, como la lluvia |
| `vida_cambio(actual: int, maximo: int)` | cambiaron los corazones de Diana (golpe, cura o día nuevo). Lo emite Partida; el HUD dibuja los corazones (ver [Vida](#vida-los-corazones-de-diana)) |
| `diana_golpeada(origen: Vector2, fuente: StringName)` | un bicho le quitó un corazón (no se emite en la invulnerabilidad ni con el golpe que la desmaya). `origen` es dónde estaba quien la golpeó (el retroceso va al revés) y `fuente` qué fue (`&"abeja"`, `&"rata"`...) |
| `diana_desmayada` | se quedó sin corazones. Enseguida pasa a la mañana siguiente en la cama de la abuela. Los bichos se van |
| `arbol_golpeado(arbol: Node2D, talado: bool)` | Diana le dio un hachazo a un `Arbol`; `talado` si con ese cayó. Lo escuchan los panales |
| `tablero_pedido(tipo: StringName)` | Diana lee un tablero con E: `&"encargos"` (tienda de Aurelio) o `&"junta"` (casa comunal). Abre `VentanaTablero` (ver [Metas](#metas-encargos-junta-y-objetivos)) |

**La fila de avisos del HUD** (`ColaMensajes`, `sim/cola_mensajes.gd`; la usa `hud.gd`). Antes el último aviso borraba a los demás y al amanecer se perdía, por ejemplo, "Nació Aurora" si esa noche también se vendió el cajón o entraron ratas. Ahora:

- Cada aviso dura `DURACION` (2,5 s), un poco más si es largo (`duracion_de(texto)`: 0,03 s por letra después de 50, hasta 6 s). Solo el último de la fila se desvanece al final.
- Si hay otros esperando, uno normal se acorta a `DURACION_CON_COLA` (1,3 s); uno importante dura completo.
- En la fila esperan hasta `MAXIMO_EN_COLA` (4) normales: si llega otro, se descarta el normal más viejo. Los importantes nunca se descartan.
- El mismo texto dos veces seguidas no se repite. El nombre de lo que Diana tiene en la mano (al cambiar de ranura) es "de paso": lo reemplaza el siguiente aviso y no hace fila.
- `HUD.mostrar_mensaje(texto, importante = false, de_paso = false)`. Para las pruebas: `HUD.ultimo_mensaje()` (el último que llegó) y `HUD.textos_en_fila()` (el de ahora y los que esperan); no lean el `Label` directamente, porque puede estar mostrando uno anterior.
- Al amanecer Partida avisa con `mensaje_importante` el parto, el desmayo y los animales que enfermaron anoche (`Partida.texto_enfermos(enfermos, sin_calostro)`: "Pinta amaneció enferma...", "Amanecieron enfermas: Pinta y Rosita...", la mastitis o la cría que no tomó calostro).

## Partida: dinero, mochila, tierra, finca y cajón

### Dinero (Duraznos, Dz)

| Miembro | Para qué |
| --- | --- |
| `dinero: int` | saldo actual (solo leer) |
| `ganar_dinero(cantidad)` | suma |
| `gastar_dinero(cantidad) -> bool` | cobra si alcanza; devuelve `false` y no cobra si no alcanza |
| señal `dinero_cambiado(dinero: int)` | cada vez que cambia el saldo |
| `Partida.formatear_dinero(1500)` | "1.500 Dz" |

### Objetos

| Miembro | Para qué |
| --- | --- |
| `item(id) -> ItemData` | la ficha de un objeto (o `null`). Se cargan solas de `data/items/` |
| `cultivo(id) -> CultivoData` | la ficha de un cultivo. Se cargan solas de `data/crops/` |
| `items() -> Array` | todas las fichas |
| `se_vende(id) -> bool` | tiene precio y no es herramienta ni animal |
| `es_animal(id) -> bool` | la ficha es de tipo `ANIMAL` |
| `precio_de(id) -> int` | `precio_venta` de la ficha |

Para agregar un objeto o un cultivo basta con crear su `.tres`; no hay que tocar código. Las semillas apuntan a su cultivo y el cultivo dice qué producto da.

**Alimentos.** Un objeto con `energia`, `proteina` o `fibra` mayores que 0 sirve para el comedero (`item.es_alimento()`). Hoy: maíz (la mazorca), maíz desgranado y concentrado de postura. La receta `desgranar_maiz` vuelve 1 mazorca en 3 de maíz desgranado (venta 12, los mismos nutrientes), para que alimentar con maíz propio salga más barato que el concentrado.

**Machete (`machete`, `ItemData.Herramienta.MACHETE`).** Aurelio lo vende desde el día 1 a 250 Dz (`precio_compra` en `data/items/machete.tres`; ícono en (7, 4) de `iconos.png`). Gasta 1 de energía por golpe (el hacha 2). En la finca (`MapaFinca`): corta la maleza de la casilla de enfrente y de las dos de los lados, de través a donde mira Diana (`MapaFinca.celdas_machete(celda, frente)`), sin gastar energía y con una fibra por cada una; corta los arbustos como el hacha. Tumba el plátano de un golpe (`CultivoData.golpes_machete`; `CultivoData.golpes_para_tumbar(herramienta)` da los de cada herramienta: 2 con el hacha). Espanta a la culebra (está en `herramientas_que_ahuyentan` de `culebra.tres`). No tala árboles. Diana usa la animación del hacha y suena `machete` (`Jugador.SONIDO_HERRAMIENTA`).

**Animales (`ItemData.Tipo.ANIMAL`).** Se compran en la tienda (tienen `precio_compra` y `raza`) pero **nunca entran a la mochila**: `Partida.comprar(id, cantidad, precio)` cobra y emite `EventBus.animal_llega` por cada uno; devuelve `false` y no cobra si no hay sitio en su instalación (`Partida.cabe_animal(ficha, cuantos)`). `Partida.dar()` con un animal tampoco lo mete a la mochila: lo manda a su instalación. No se venden ni se envían en el cajón. Hoy: `gallina` (gallina criolla). La vaca **no** se vende: Lucero solo llega como regalo de la abuela.

### Mochila y barra

La mochila (`Partida.inventario`, clase `Inventario` en `sim/inventario.gd`) tiene **36 espacios**; los **5 primeros son la barra** de abajo (`Inventario.ESPACIOS_BARRA`, teclas 1 a 5). Lo igual se apila hasta 99 en un espacio y las herramientas van de a una. Al recibir algo, primero se completan las pilas que ya hay y después se usa el primer espacio libre (`agregar(id, cuantos, desde)` puede empezar a buscar hueco desde otro espacio).

**Al empezar** (`Partida.llenar_mochila_inicial()`): azadón, regadera, hacha y pico en las ranuras 1 a 4; la 5 queda libre para lo primero que Diana recoja o saque de la mochila. El regalo de la abuela (las semillas) va a la mochila, desde el espacio 6.

**La barra en pantalla** (`scenes/ui/barra.gd`, un `Control` cuyos hijos son solo las 5 ranuras, en orden): ranuras de 30x30 con el número de tecla arriba a la izquierda, la cantidad abajo a la derecha y la barrita de agua de las regaderas; la elegida lleva la tela de ruana, el número en amarillo y sube 3 px. Un clic en una ranura la elige; el botón de la bolsa a la derecha (`mochila_pedida`) abre la mochila. Al cambiar de ranura, el nombre de lo elegido sale encima como aviso "de paso".

| Miembro | Para qué |
| --- | --- |
| `Partida.dar(id, cuantos) -> int` | **la forma de darle algo a Diana.** Lo que no cabe cae al suelo junto a ella (ver abajo) y avisa "La mochila está llena: lo dejé en el suelo". Devuelve cuántos no cupieron en la mochila |
| `Partida.cabe_o_cae(id, cuantos) -> bool` | cabe en la mochila o hay suelo donde dejarlo (Diana está en un mapa). Para lo que se perdería si no se toma ya (huevos, leche, cosecha, miel, compost, frutas) |
| `inventario.cabe(id, cuantos) -> bool` | si cabe en la mochila. La boñiga lo usa: ya está en el suelo, así que con la mochila llena se queda donde está |
| `inventario.cantidad(id) -> int` | total de un objeto sumando todos sus espacios |
| `inventario.quitar(id, cuantos) -> bool` | gasta si alcanza (empieza por el espacio de más a la izquierda) |
| `inventario.id_en(i)`, `cantidad_en(i)`, `esta_vacio(i)`, `buscar(id)` | leer espacio por espacio |
| `inventario.mover(desde, hasta)` | mueve, junta o intercambia (lo usa la mochila) |
| señal `inventario.cambio(id, cantidad)` | cambió el total de un objeto |
| señal `inventario.espacio_cambiado(indice)` | cambió un espacio (para redibujar) |
| `item_en_mano() -> ItemData` | lo que Diana tiene en la mano: lo sacado de la mochila o el de la ranura elegida. Puede ser `null` si la ranura está vacía |
| `ranura: int`, `elegir_ranura(i)`, `mover_ranura(paso)` | ranura elegida de la barra (0 a 4). La rueda da la vuelta. Una partida guardada con la barra vieja de 12 y la ranura en 5 o más carga en la 0 |
| `elegir_objeto(id) -> bool` | pone ese objeto en la mano: si está en la barra elige su ranura; si está en la mochila lo pasa al primer hueco de la barra (o a la ranura 5, y lo de ahí va a la mochila). Las pruebas lo usan en vez de `elegir_ranura(buscar(id))` |
| señal `ranura_cambiada(indice)` | cambió lo que hay en la mano (`-1` si se sacó algo de la mochila) |
| `sostener(id)`, `sostenido` | sacar un objeto de la mochila para llevarlo en la mano (para regalar) |
| `puede_fabricar(receta)`, `fabricar(receta) -> bool` | recetas de `data/recetas/` |

### Tienda

`Gente` emite `EventBus.tienda_pedida(tendero)` cuando Diana elige "Quiero comprar y vender." y la ventana `HUD/Tienda` (`scenes/ui/tienda.gd`) se abre y pausa el juego. Desde el 08/12/2026:

- **Pestañas Comprar y Vender** (Q y E, o clic). Comprar lista lo que tiene `precio_compra` y está disponible con las banderas; Vender, lo que Diana lleva y el tendero recibe (`Gente.le_compra`). Cada fila: ícono, nombre, "tiene N" y el precio por unidad (en rojo si no le alcanza para una).
- **Detalle** de lo elegido: ícono grande, nombre, descripción (`DescripcionItem.de(item)`, `sim/descripcion_item.gd`: usa `ItemData.descripcion` o la arma con la ficha), precio unitario, selector de cantidad (−/+, que se pueden dejar pulsados; "Todo" o T), total y la plata que queda (o la que tendrá al vender), y el botón grande "Comprar 5 por 165 Dz".
- Si no se puede, el botón se apaga y dice por qué (`motivo()`): "No le alcanza: le faltan 8 Dz.", "No hay sitio en el gallinero.", "No cabe en la mochila." (solo fuera de un mapa). Si la compra no cabe entera en la mochila se puede igual: `advertencia()` avisa "En la mochila caben 3; los otros 2 quedan en el suelo." y `Partida.comprar` deja lo que sobra en el suelo junto a Diana (`soltar_al_suelo`).
- **El trato** arriba: `TiendaSim.texto_trato(nombre, corazones, f)` ("Aurelio la trata como distante (1 corazón): le cobra el 110 % y le paga el 90 % de lo normal."), con `porcentaje_compra(f)` y `porcentaje_venta(f)`.
- **Teclado:** ↑/↓ (o W/S) eligen, ←/→ (o A/D) cambian la cantidad, T pone todo, Q/E cambian de pestaña, Enter compra o vende, Esc o I salen.
- Para las pruebas: `pestana`, `cantidad`, `cambiar_pestana(p)`, `elegir_item(id)`, `ids_en_lista()`, `poner_cantidad(n)`, `todo()`, `maximo()`, `puede_aceptar()`, `motivo()`, `aceptar() -> bool`.

| Miembro | Para qué |
| --- | --- |
| `Partida.comprar(id, cantidad, precio) -> bool` | cobra y entrega; lo que no cabe en la mochila cae al suelo (si Diana está en un mapa). `false` sin cobrar si no alcanza la plata o no cabe en ningún lado |
| `inventario.cuantos_caben(id) -> int` | cuántos más caben en la mochila (pilas a medias y espacios libres) |
| `TiendaSim.cuantos_alcanzan(precio, dinero) -> int` | cuántos se pueden pagar |

### Lo que no cabe cae al suelo

Cuando `Partida.dar()` no puede meter todo en la mochila (un regalo `da_objeto` de una escena, la leña al talar, las piedras al picar, la miel, la compostera o el portón al desarmarlos, una cosecha, los huevos, la leche...), lo que sobra cae como un montoncito en el suelo junto a Diana, en el mapa donde está, y el HUD avisa `Partida.MENSAJE_AL_SUELO`. Antes se perdía.

- **La lógica:** `Partida.caidos` (clase `CaidosSim`, `sim/caidos_sim.gd`). Cada montoncito es `{"uid", "mapa", "x", "y", "item", "cantidad"}`. `soltar(mapa, junto_a, item, cantidad) -> uid` lo pone en el primer sitio libre de `ALREDEDOR` (a unos 12 px de los pies de Diana, sin encimarse a otro: `SEPARACION`); si ya hay uno del mismo objeto a menos de `RADIO_JUNTAR` (26 px), se suma a ese. `recoger(uid, cuantos) -> int`, `buscar(uid)`, `en_mapa(mapa)`, `todos()`, `cantidad(item)`. Señales `cambio(uid)`, `recogido(uid)` y `recargado` (al cargar).
- **Partida:** `mapa_actual` (lo pone `EventBus.mapa_cargado`), `soltar_al_suelo(id, cuantos) -> bool`, `recoger_del_suelo(uid) -> int` (mete lo que quepa; el resto se queda) y `cabe_o_cae(id, cuantos)`. Fuera de un mapa (pruebas de lógica sin Diana) no hay suelo: lo que no cabe se pierde como antes y `cabe_o_cae` es `cabe`.
- **En el mapa:** `main` agrega a cada mapa un nodo `Caidos` (`CaidosEnMapa`, `scenes/world/objetos/caidos_en_mapa.gd`), como `Gente` y `Enemigos`, que dibuja un `ObjetoCaido` (`objeto_caido.gd`, armado en código, sin escena) por montoncito: el ícono del objeto (`Partida.icono_de`), una sombrita, un brillito que destella cada 1,6 s, la cantidad si es más de 1 y "E: recoger ..." al acercarse. Se recoge **al pasar por encima** si cabe algo, o **con E** (si no cabe nada: "La mochila está llena."). Lo que acaba de caer junto a Diana no se recoge solo hasta que ella se aleje (`ObjetoCaido.armado`).
- **No desaparecen:** ni al dormir ni al cambiar de mapa; se quedan hasta que Diana los recoja. Se guardan en `"partida"` → `"caidos"` (lista con `mapa`, `x`, `y`, `item`, `cantidad`), sin cambiar la versión: una partida vieja carga con el suelo limpio.

### Tierra y cultivos

`Partida.cultivos` (clase `CultivosSim`) guarda las casillas aradas de la finca. El nodo `Campo` las dibuja.

| Miembro | Para qué |
| --- | --- |
| `arar(celda)`, `desarar(celda)`, `regar(celda)`, `sembrar(celda, cultivo)` | devuelven `true` si hicieron algo |
| `falta_espacio(celda, cultivo) -> bool` | hay otra mata del mismo cultivo a menos de `CultivoData.separacion` casillas (el plátano: las 8 vecinas). `sembrar()` devuelve `false` y el `Campo` avisa "El plátano necesita su espacio" |
| `tumbar(celda) -> CultivoData` | quita la mata (la casilla queda arada). El `Campo` lo hace con el hacha o el machete cuando el cultivo tiene golpes para esa herramienta (`golpes_hacha`, `golpes_machete`): cuenta los golpes en `Partida.finca` (clave `"mata:x,y"`), gasta la energía del hacha en cada uno y da `al_tumbar` (el colino) |
| `esta_lista(celda)`, `cosechar(celda) -> CultivoData` | los que rebrotan (pasto, fresa) se quedan sembrados |
| `nuevo_dia(llovio)` | lo llama Partida al terminar el día: crece lo regado, la tierra se seca y la vacía descansa |
| `fertilidad(celda) -> int`, `banda(celda) -> SueloData.Banda` | el suelo vivo (ver abajo). Sirve para casillas aradas, desaradas y nunca aradas (65) |
| `cantidad_de_cosecha(celda, azar = null) -> int` | cuánto da la cosecha lista según la fertilidad. Llamarla **antes** de `cosechar()`, que es la que cambia la fertilidad |
| `abonar(celda, cuanto) -> bool` | echa abono (el compost) en una casilla arada, hasta 100. `false` si no está arada o ya está en 100 |
| señal `tierra_cansada(celda)` | una casilla bajó de normal a cansada o agotada. Partida pone la bandera `tierra_cansada` en `Gente.relaciones.banderas` (para los diálogos de la abuela) |
| señal `cambio(celda)` | para redibujar la casilla |

**Dónde se puede arar:** el `MapaFinca` revisa el custom data `arable` del tile en la capa `Suelo` (`es_suelo_firme(celda)`) y que no haya objetos, pisos ni cuerpos encima (`casilla_libre(celda)`). Un mapa nuevo con cultivos necesita ese custom data en su TileSet.

Cultivos de ahora: fríjol, maíz, pasto de corte, papa, fresa y **plátano** (perenne: 14 días al primer racimo de 4 y después cada 7; se siembra con `colino_platano`, que Aurelio vende a 60 Dz).

**Suelo vivo.** Cada casilla tiene `fertilidad` de 0 a 100 y `ultimo_cultivo` (en `CultivosSim.Parcela`). Empieza en 65 al ararla por primera vez; cada cosecha suma `CultivoData.efecto_suelo` (maíz y papa −15, fríjol +10, pasto −4, fresa −3, plátano −4); sembrar lo mismo que se cosechó la última vez resta 10 (no en los que rebrotan); la tierra arada vacía o desarada sube 1 por noche hasta 65; el compost (`ItemData.abono = 25`) la sube hasta 100 sin gastar energía. La cosecha se multiplica por la banda: agotada (0 a 19) × 0,5, cansada (20 a 44) × 0,75, normal (45 a 74) × 1 y rica (75 a 100) × 1,25; lo que sobra de la parte entera es probabilidad y nunca da menos de 1. El tiempo de crecimiento no cambia. La fertilidad se recuerda aunque la casilla se desare. Los números están en `data/suelo/suelo.tres` (clase `SueloData`, para validar con Diana). Con E sobre una casilla arada vacía Diana dice cómo está la tierra (`SueloData.texto(banda)`). **Se ve en el campo:** `Campo.tile_de(banda, mojada)` elige el tile de la capa `Labranza`: rica `Vector2i(4, 6)` (mojada `(5, 6)`), normal la tierra arada de siempre `(5, 0)`/`(6, 0)` y cansada o agotada `(6, 6)` (mojada `(7, 6)`). La casilla se redibuja con `cultivos.cambio`, que sale en cada cosecha, siembra, abono y noche.

**Matas de otro tamaño.** `CultivoData.tamano_cuadro` (16x32 por defecto) dice el tamaño de cada cuadro de la hoja de etapas; el `Campo` pone el pie de la mata centrado abajo de su casilla, así una de 32x48 (`assets/sprites/temporal/platano.png`, 5 cuadros en una fila) se sale 8 px a cada lado y se ordena por y con Diana. Las matas no tienen colisión.

### Regadera: el agua en cargas

Cada regadera lleva agua contada en **cargas** (`ItemData.capacidad_agua`: 12 la de lata de la abuela, 24 la de zinc que vende Aurelio por 500 Dz; 0 = nunca se acaba). Regar una casilla gasta 1 carga y 1 de energía; llenar un bebedero gasta lo que le falte (una carga es una unidad de agua del bebedero) y 1 de energía. Con la regadera vacía no se moja nada, no se cobra energía y sale `Partida.MENSAJE_SIN_AGUA`. Se llena gratis y hasta el tope usándola de frente al agua: los tiles con el custom data **`agua`** del TileSet (la quebrada de la finca, `MapaFinca.es_agua(celda)`) o un nodo con el método `da_agua()`: la **pila de la abuela** (`scenes/world/objetos/pila.tscn`, clase `Pila`), puesta en la finca en `Granja/Pila`, junto al camino del patio (casillas 25 y 26, filas 11 y 12; choca en la de abajo). La pila también llena con E teniendo la regadera en la mano y su agua no se acaba en la Fase 1. Se mueve sola: el brillo (`pila.png`) cambia cada 0,8 s y cada 2 s cae una gota de la llave (nodo `Gota`, `pila_gota.png`, 3 cuadros de 0,12 s; `Pila.cuadro_brillo(t)` y `Pila.cuadro_gota(t)`). El bebedero **no** llena la regadera.

| Miembro | Para qué |
| --- | --- |
| `Partida.regaderas` (clase `RegaderasSim`, `sim/regaderas_sim.gd`) | el agua de cada regadera, por id. Una que nunca se ha usado está llena |
| `regaderas.cargas(ficha)`, `disponibles(ficha)` (-1 si no se acaba), `alcanza(ficha, n)`, `esta_vacia()`, `esta_llena()` | leer |
| `regaderas.gastar(ficha, n) -> bool`, `llenar(ficha) -> int` | cambiar (sin avisos) |
| señal `regaderas.cambio(id, cargas, capacidad)` | la escucha la barra de abajo (`scenes/ui/barra.gd`) para la barrita de agua |
| `Partida.icono_de(ficha) -> Texture2D` | el ícono que se ve: la regadera sin agua muestra `ItemData.icono_vacia` (la barra y la mochila lo usan) |
| `Partida.llenar_regadera(ficha) -> bool` | llena y avisa en el HUD ("ya está llena" o cuántas cargas tiene); suena `llenar_regadera` |
| `Partida.gastar_agua(ficha, n) -> bool` | gasta; si no alcanza avisa que está vacía (suena `regadera_vacia`) y no gasta |

**En la barra de abajo:** cada ranura con una regadera lleva debajo del ícono una barrita de 12x2 (`TextureProgressBar` en `Capa/Agua`, con `barra_agua_fondo.png` y `barra_agua.png`). Con menos de 3 cargas el relleno parpadea con `barra_agua_poca.png` cada 0,25 s. Se redibuja con `regaderas.cambio`, al cambiar la mochila o la ranura y al cargar la partida. Vacía, la regadera muestra su ícono sin agua (`icono_vacia` en `regadera.tres` y `regadera_zinc.tres`: columnas 2 y 4 de la fila 3 de `iconos.png`).

Un mapa nuevo con agua donde se pueda llenar necesita el custom data `agua` en su TileSet (el de la finca lo tiene en las filas 2 y 3 del atlas; lo pone `herramientas/importar_arte_temporal.gd`) y que su script atienda la regadera como `MapaFinca`.

### Compostera, compost y boñiga

La compostera se fabrica en la mochila (`data/recetas/compostera.tres`: 8 leña + 2 piedras) cuando la abuela la enseña: la receta pide la bandera `receta_compostera` (`ComposterasSim.BANDERA_RECETA`), que pone `Partida.anotar_receta_compostera()` la primera vez que la tierra se cansa o al recoger la tercera boñiga (`CorralSim.bonigas_recogidas`, se guarda con el corral), con el aviso "La abuela le enseñó a hacer una compostera". Al cargar, una partida vieja con `tierra_cansada` o `compostera_hecha` la recibe sin aviso (`ComposterasSim.receta_aprendida(banderas, recogidas)`). La compostera y se pone como el portón, pero ocupa **2 casillas** de ancho (`ItemData.ancho = 2`: `MapaFinca` pide todas libres hacia la derecha y centra la escena en ellas). Escena `scenes/world/objetos/compostera.tscn` (clase `Compostera`): E con fibra, pasto de corte o boñiga en la mano echa uno (`ItemData.cargas_compost`: 1, 1 y 2); E cuando está lista saca el compost; el azadón de frente la voltea (energía del azadón, una vez al día); el hacha la desarma si está vacía.

| Miembro | Para qué |
| --- | --- |
| `Partida.composteras` (clase `ComposterasSim`) | una `CompostaSim` por casilla (la de la izquierda). `en(celda)`, `construir(celda)` (la crea si no hay), `quitar(celda)`, `celdas()`, `avisar(celda)` |
| señales `composteras.cambio(celda)`, `construida(celda)` | redibujar; la primera vez Partida pone la bandera `compostera_hecha` |
| `CompostaSim` | `cargas`, `tapada`, `puntos`, `ultimo_volteo`; `acepta(item)`, `echar(item)`, `puede_voltear(dia)`, `voltear(dia)`, `nuevo_dia(dia)`, `esta_lista()`, `compost_que_da()`, `sacar() -> int`, `estado()` (`VACIA`, `CON_MATERIAL`, `LISTA`: el cuadro del sprite) |

**Cómo se ve:** el cuadro de `compostera.png` es `CompostaSim.estado()` (vacía, con material, lista). Con el lote tapado haciéndose, antes de las 10:00 sale vapor encima (nodo `Vapor`, `compostera_vapor.png`, 2 cuadros de 1 s; `Compostera.hay_vapor(composta, minuto_del_dia)`).

Lote cerrado: la primera noche con algo adentro se tapa y ya no recibe más. Cada noche suma 1 punto, o 2 si se volteó en los últimos 3 días; con 14 está lista (14 noches sin voltear, 7 volteando cada 3 días) y da 1 compost por cada 2 cargas. Números en `data/compost/compostera.tres` (clase `CompostaData`), para validar con Diana. Partida les pasa la noche con el día de `Fecha.dia_total()`.

**Boñiga.** `CorralSim.bonigas`: una por noche que la vaca comió, hasta `InstalacionData.max_bonigas` (3 en el corral). `recoger_boniga() -> bool`. El nodo `Bonigas` del corral (`scenes/animals/bonigas.gd`, dentro de `corral_animales.tscn`) las dibuja en 3 puntos fijos y con E van a la mochila (`boniga`, precio 0: no se vende).

**Compost.** `compost` (`ItemData.abono = 25`, venta 6 Dz): ver suelo vivo.

### Cajón de envío

Está en la finca, junto a la casa (`scenes/world/objetos/cajon_envio.tscn`). Lo de adentro lo guarda `Partida.cajon` (clase `CajonEnvio`). Cada noche la chiva de Yeison se lo lleva y paga **el 80 % de `precio_venta`** (`Partida.precio_cajon(id)`); el dinero se suma antes de guardar. Ese 80 % está en `data/economia/economia.tres` (`EconomiaData.pago_cajon`); con el camino real arreglado (proyecto de la Junta) sube al 90 %: `Partida.bono_cajon` (no se guarda, lo pone `Metas`) y `Partida.parte_cajon()` = `pago_cajon + bono_cajon`. La tienda de Aurelio paga entre el 90 y el 110 % según el cariño (`TiendaSim.PAGO_MINIMO` y `PAGO_MAXIMO`): siempre más que el cajón.

| Miembro | Para qué |
| --- | --- |
| `enviar_espacio(indice) -> bool` | pasa al cajón la pila de un espacio (no herramientas) |
| `sacar_del_cajon(id) -> bool` | la devuelve a la mochila si cabe |
| `vender_cajon() -> Dictionary` | `{"total": Dz, "vendido": {id: cantidad}}`. La llama el fin del día |
| `precio_cajon(id) -> int` | lo que paga el cajón por una unidad (el 80 % de `precio_de(id)`, redondeado) |
| `texto_pago_cajon() -> String` | "La chiva de Yeison paga el 80 %" (la ventana del cajón lo muestra) |
| `cajon.contenido()`, `cajon.total(Partida.precio_cajon)` | lo que hay y cuánto daría |
| señal `envio_vendido(total, vendido)` | en la noche, si se vendió algo |

Para poner otro cajón en otro mapa basta con instanciar la escena: todos comparten el mismo contenido.

### Animales

`Partida.animales` (clase `AnimalesSim`) guarda todos los animales de la finca: el gallinero (`animales.gallinero`, clase `GallineroSim`) y el corral de Lucero (`animales.corral`, clase `CorralSim`). Los dos heredan de `InstalacionSim` (animales, comedero, bebedero y la comida de la noche). Cada noche Partida llama `animales.nuevo_dia()` junto a los cultivos.

| Miembro | Para qué |
| --- | --- |
| señal `cambio` | cambió un animal, un comedero, un bebedero, los huevos o la leche: redibujar |
| `recibir(especie, datos) -> AnimalSim` | mete un animal en su instalación (lo usa Partida al oír `animal_llega`). `null` si no hay sitio |
| `cabe(especie, cuantos) -> bool` | hay sitio (`&"gallina"`: gallinero; `&"vaca"`: corral, cabe 1) |
| `instalacion(id) -> InstalacionSim` | `&"gallinero"` o `&"corral"` (lo usan el comedero y el bebedero de cada sitio) |
| `raza(id) -> RazaData`, `raza_de_especie(especie)` | las razas se cargan solas de `data/breeds/` |
| `ultimo: AnimalSim` | el último que llegó (la tienda dice su nombre) |
| `guardar() -> Dictionary`, `cargar(datos)` | solo tipos de JSON (incluye el corral). El SaveManager los guarda dentro de `"partida"` → `"animales"` |

| Comedero y bebedero (`InstalacionSim`, común a los dos) | Para qué |
| --- | --- |
| `animales: Array[AnimalSim]`, `buscar(id)`, `esta_vacio()`, `espacio_libre()` | los animales del sitio |
| `echar_alimento(item, cuantos) -> int`, `alimento`, `energia`, `proteina`, `fibra`, `dias_de_alimento()` | el comedero: mezcla lo que se le eche |
| `llenar_bebedero(cargas := -1) -> int`, `agua_que_falta() -> int`, `agua`, `bebedero_lleno()` | el bebedero: echa hasta `cargas` de la regadera sin pasarse del borde y devuelve cuántas usó (0 si estaba lleno; -1 lo llena todo) |
| `instalacion: InstalacionData` | capacidades (`data/instalaciones/gallinero.tres`, `corral.tres`) y `alimento_sugerido` para el aviso |
| `mejoras: Array[StringName]`, `tiene(id)`, `acepta_mejora(ficha)`, `poner_mejora(ficha) -> bool` | las mejoras puestas (una de cada una; no se quitan en la Fase 1) |
| `capacidad_comedero()`, `bebedero_automatico()`, `noches_huevos()`, `bienestar_extra()` | los efectos sumados de las mejoras. Usa `capacidad_comedero()` en vez de `instalacion.capacidad_comedero` |

**Mejoras de animales** (`MejoraData`, `data/mejora_data.gd`; un `.tres` por mejora en `data/mejoras/`, con el nombre del id; `MejoraData.por_id(id)`). Cada una viene en un objeto con `ItemData.mejora` que va a la mochila y se pone con E en el comedero o el bebedero (`MejoraData.se_pone_en`: `&"comedero"`, `&"bebedero"` o vacío para cualquiera de los dos); se gasta al ponerla. Lo hace `Comedero.poner_mejora_en_mano(lugar, donde)`, que usa también el bebedero. Todo para validar con Diana:

| Mejora (id) | Dónde | Cómo se consigue | Efecto |
| --- | --- | --- | --- |
| Nidal (`nidal`) | gallinero | receta: 3 leña + 4 fibra, desde `primera_gallina` | los huevos aguantan 2 noches; +0,02 de bienestar cada noche bien cuidada; E en un huevo recoge todos los que quepan |
| Comedero de tolva (`comedero_tolva`) | gallinero, en el comedero | Aurelio, 300 Dz, desde `primera_gallina` | el comedero pasa de 5 a 20 |
| Kit de flotador (`kit_flotador`) | gallinero o corral, en el bebedero | Aurelio, 400 Dz | cada noche el bebedero se llena antes de que beban |

**Cómo se ven** (arte del artista en `assets/sprites/temporal/`):

- **Tolva:** el comedero del gallinero cambia a `comedero_tolva.png` (`hframes = 3`, `offset = Vector2(0, -16)`): cuadro 0 vacío, 1 con menos de la mitad y 2 con la mitad o más (`Comedero.cuadro_tolva(alimento, capacidad)`). Sin tolva vuelve al dibujo de la escena.
- **Flotador:** los bebederos (`bebedero.tscn`, gallinero y corral) cambian a `bebedero_flotador.png`: cuadro 1 con la mitad o más del agua y 0 con menos.
- **Nidal:** el nodo `Gallinas` crea un `Sprite2D` `Nidal` (`nidal.png`, 2 cuadros: vacío y con huevos) en `posicion_nidal` (centro de la base, `Vector2(4, 13)` desde el nodo, encima de los nidos). Con el nidal los huevos no se dibujan sueltos, pero siguen ahí para recogerlos con E.
- **Manguera:** el nodo `Manguera` de la finca (`scenes/world/objetos/manguera.gd`, clase `Manguera`, antes de `Granja` para quedar debajo) dibuja una `Line2D` de 1 px del color `CONTORNO` desde debajo de la pila (`pila`) hasta cada bebedero de `bebederos` que tenga el kit de flotador (`Manguera.con_flotador`); llega por la izquierda, donde `bebedero_flotador.png` ya trae su trozo. Se comba 3 px (`Manguera.puntos(desde, hasta, comba)`, en centros de píxel) y se redibuja con `Partida.animales.cambio`. Solo se ve.

Se guardan con la instalación (`"mejoras"`); el gallinero guarda además `"huevos_por_noche"` (los de anoche primero). Una partida vieja carga sin mejoras y con todos los huevos de anoche. `GallineroSim.recoger_huevos(cuantos) -> int` recoge varios de una vez, primero los más viejos.

**Lo que pide una bandera.** `RecetaData.requiere_bandera` y `ItemData.requiere_bandera` (texto; vacío: siempre). La mochila solo muestra la receta y la tienda solo vende el objeto si la bandera está en `Gente.relaciones.banderas` (`receta.disponible(banderas)`, `item.disponible(banderas)`). Tampoco se lo compra a Diana: `Gente.le_compra(tendero, item)` mira `item.disponible(banderas)` (Aurelio no recibe miel sin `receta_ahumador`).

**Cuajada** (`docs/diseno/objetos/cuajada.md`): se aprende con la escena `ruperta_cuajada`, que pone la bandera `receta_cuajada`. Desde ahí la mochila muestra tres recetas (`data/recetas/cuajada_leche_*.tres`: 3 leche buena, 4 corriente o 3 excelente, cada una con 1 cuajo → 1 cuajada) y Aurelio vende el cuajo (`cuajo`, compra 5, venta 1). La cuajada (`cuajada`) se vende a 95.

| `animales.gallinero` | Para qué |
| --- | --- |
| `gallinas` | las mismas de `animales` |
| `huevos`, `recoger_huevo() -> bool`, `huevos_perdidos` | huevos por recoger. Los que no se recogen se pierden la noche siguiente |
| `puerta_cerrada`, `abrir_puerta(de_dia)`, `cerrar_puerta()`, `cambiar_puerta(de_dia) -> bool` | la puerta (empieza abierta). `de_dia` es si es antes de la noche: abrirla así cuenta como que salieron hoy |
| `abierta_de_dia`, `pasaron_el_dia_encerradas()`, `encerradas_anoche` | si la puerta no se abrió en todo el día, esa noche cada gallina pierde `InstalacionData.bienestar_baja_encerradas` (0,05 en `gallinero.tres`, para validar con Diana) y al amanecer Partida avisa (`Partida.MENSAJE_ENCERRADAS`) |

| `animales.corral` | Para qué |
| --- | --- |
| `vaca() -> AnimalSim` | Lucero, o `null` si todavía no ha llegado |
| `leche: int`, `hay_leche()`, `calidad` | litros listos para ordeñar (los produjo anoche) y su calidad: `&"corriente"`, `&"buena"` o `&"excelente"` |
| `ordenar() -> int` | ordeñar (sin eñe en el código): devuelve los litros y deja el corral sin leche hasta mañana. Una vez al día (`ordenada_hoy`). Quien llama mira `inventario.cabe(objeto_leche(), litros)` antes y da la leche con `Partida.dar` |
| `objeto_leche() -> StringName` | el objeto que va a la mochila: `leche_corriente`, `leche_buena` o `leche_excelente` |
| `leche_perdida`, `noches_sin_ordenar`, `mastitis_anoche` | para avisar lo que pasó anoche por no ordeñar |

Cada animal es un `AnimalSim` (`id`, `nombre`, `especie`, `raza`, `edad_dias`, `salud`, `bienestar`, `nutricion` de 0 a 1, `enfermo`, `enfermedad` (`&""` o `&"mastitis"`), `comio_hoy`, `bebio_hoy`, `dias_prenez`, `registro`, `por_temporada`). `descripcion(raza)` dice cómo se ve en palabras (y cuánto le falta para el parto): "se ve sana y contenta" solo si salud, bienestar y nutrición están desde `AnimalSim.ALTO` (0,8); entre `MEDIO` (0,5) y `ALTO` dice "algo decaída" o "un poco intranquila" (`AnimalSim.palabra_salud(valor)`, `palabra_bienestar(valor)`), y por debajo de `MEDIO` salen los síntomas "se ve débil" o "anda inquieta". Con nutrición bajo 0,8 agrega "con mejor ración rendiría más" (a una cría que lacta: "si a su madre le alcanzara la comida, crecería mejor"). A la cría que lacta no le da "hambre" ni "sed": "le faltó leche". Los animales no mueren: enferman y se curan con unos días de cuidado. La producción sigue el diseño: Potencial × Nutrición × Salud × Bienestar, con los números de la raza (`RazaData`, en `data/breeds/`), todos marcados "para validar con Diana".

**La leche de Lucero.** Cada noche come del pesebre (pasto de corte: energía, proteína y fibra) y bebe; la leche que da queda para ordeñar al día siguiente. La calidad sale de nutrición × salud × bienestar con los umbrales de `blanco_orejinegro.tres`. Si no se ordeña, en la noche se pierde, la salud baja un poco y hay riesgo de mastitis (20 % por cada noche seguida sin ordeñar, para validar con Diana). Con mastitis no da leche y se cura con cuidado.

**Registro por noche (libreta de campo).** Cada noche, después de `animales.nuevo_dia()`, Partida llama `animales.anotar_noche(fecha.dia_total())` y cada animal guarda en `registro` una entrada `{"dia", "produjo", "calidad", "comio", "bebio", "enfermo"}` (`calidad` es la de la leche de Lucero; vacía en las gallinas). Se guardan las últimas **28 noches** (`AnimalSim.NOCHES_REGISTRO`); lo más viejo se borra. Aparte, `por_temporada` suma lo producido en cada temporada desde el inicio (clave: índice de la temporada en texto, `"0"` es la primera), para la reunión del Acto 3. Las dos cosas entran en `guardar()`/`cargar()`; un animal de una partida vieja carga con el registro vacío.

| Miembro | Para qué |
| --- | --- |
| `animal.anotar_noche(dia, calidad = "")` | anota la noche (lo usa `AnimalesSim.anotar_noche`) |
| `animal.ultimas_noches(n) -> Array[Dictionary]` | las `n` más nuevas |
| `animal.condicion_corporal() -> float` | de 1 a 5 en pasos de 0,25. **Provisional:** `1 + 2,5 × nutrición` hasta que Diana dé el modelo |
| `animales.todos() -> Array[AnimalSim]` | Lucero primero y después las gallinas |
| `animales.instalacion_del_animal(animal)` | su gallinero o su corral |

**Preñez y parto.** `dias_prenez` es -1 si no está preñada. Sube cada noche hasta `RazaData.dias_gestacion` (28 para la vaca: una temporada, como dice el diseño); esa noche pare (`AnimalesSim.parir`, señal `AnimalesSim.nacio(cria, madre)`) y vuelve a -1. Nace la ternera **Aurora** (el primer nombre de `RazaData.nombres_crias`) con 0 días, `madre` = id de Lucero y `tomo_calostro = false`. Al amanecer Partida avisa en el HUD y emite `EventBus.cria_nacida`.

- **El corral tiene sitio para las dos:** las crías nacidas en la finca (`AnimalSim.madre` no vacío) no ocupan el puesto de una adulta (`InstalacionSim.espacio_libre()`), así que sigue sin caber otra vaca. `corral.vaca()` es la adulta y `corral.crias()` las crías.
- **Calostro el primer día:** la leche del día siguiente al parto es calostro (`corral.calostro`, `hay_calostro()`). `ordenar()` no lo da a la mochila; E en Lucero llama `corral.dar_calostro()` y Aurora lo toma (cuenta como el ordeño del día). Si nadie se lo da, esa noche Aurora amanece débil (`RazaData.salud_baja_sin_calostro` 0,75 y `bienestar_baja_sin_calostro` 0,3: enferma y se cura con cuidado) y `cria_sin_calostro_anoche` queda en `true` para avisar.
- **Lactancia:** durante `RazaData.dias_lactancia` (56) la cría no come del pesebre ni bebe del bebedero (`InstalacionSim.come_del_comedero()`): le va bien si a la madre le alcanzó la comida. Se toma `leche_para_cria` (1 litro) de lo que da Lucero cada noche. No da leche hasta `edad_produccion_dias`.
- Todos esos números están en `blanco_orejinegro.tres`, **para validar con Diana**. Se guardan `madre` y `tomo_calostro` en cada animal y `calostro` en el corral; las partidas viejas cargan sin crías, y una Lucero que se había quedado en el tope pare la noche siguiente.
- `AnimalSim.es_cria(ficha)`: nació en la finca y todavía no tiene `edad_produccion_dias`. `dias_de_lactancia(ficha)`: los días que le quedan tomando leche (0 si ya no lacta).
- En el mapa, `corral_animales.gd` dibuja a Aurora con la escena de la vaca a escala (`escala_cria`), al lado de la madre, hasta que el artista haga la ternera. Con E dice cómo está.

**Puerta del gallinero.** En la finca, `Granja/Gallinero/Puerta` (`scenes/world/objetos/puerta_gallinero.tscn`, clase `PuertaGallinero`; `puerta_gallinero.png`, 2 cuadros de 20x13: abierta y cerrada, de `arte_objetos.py`). Con E mirándola de frente (hacia arriba) llama `Partida.cambiar_puerta_gallinero() -> bool` (devuelve si quedó cerrada), suena `puerta` y avisa en el HUD. Partida deja la bandera `gallinero_cerrado` (`EnemigosData.bandera_gallinero_cerrado`) puesta mientras esté cerrada y la quita al abrirla (`Partida.anotar_puerta_gallinero()`, que también llama el SaveManager al cargar). Con la puerta cerrada el nodo `Gallinas` no dibuja las gallinas (están adentro); al abrirla salen por la rampa a picotear en su corralito del frente. El aviso del gallinero dice si la puerta está abierta o cerrada. Se guarda con el gallinero (`"puerta_cerrada"`, `"abierta_de_dia"`); una partida vieja carga con la puerta abierta.

**Contrato para que llegue Lucero** (lo emite la escena de la abuela, no los sistemas):

```gdscript
EventBus.animal_llega.emit(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 10})
```

Lo que falte sale de la raza: sin `"raza"`, la primera de la especie; sin `"nombre"`, el primero libre de la lista de la raza (Lucero); sin `"dias_prenez"` (o con -1) llega sin preñez. `dias_prenez` se recorta a la duración de la gestación. Si el corral ya tiene vaca, no entra (`cabe(&"vaca")` es `false`).

En la finca, el nodo `Granja/Gallinas` dibuja las gallinas y los huevos; `Granja/Comedero` y `Granja/Bebedero` están al lado del gallinero. El corral es una escena aparte, `scenes/animals/corral_animales.tscn` (la vaca, el pesebre y el bebedero; la vaca solo aparece si está en el corral). Su origen es la esquina de arriba a la izquierda del corral por fuera de la cerca y ocupa 240 × 176 px (15 × 11 casillas). Los nodos `Comedero` y `Bebedero` tienen `instalacion` (`&"gallinero"` o `&"corral"`) para saber de quién son; el pesebre (`scenes/world/objetos/pesebre.tscn`) es el comedero del corral.

### Pesca

En el río hay 3 pozos (`scenes/world/objetos/punto_pesca.tscn`, en `rio.tscn` → `Pesca`). Cada lance gasta **2 de energía** (`EconomiaData.energia_por_lance`) y cada pozo da **2 peces al día** (`EconomiaData.peces_por_pozo`), que vuelven en la noche. La trucha vale 40 y el capitán 55. Los dos números están en `data/economia/economia.tres`, para validar con Diana.

| Miembro | Para qué |
| --- | --- |
| `Partida.pozos` (clase `PozosSim`) | peces sacados hoy de cada pozo; la clave es "ruta del mapa:ruta del nodo", como en los recolectables |
| `pozos.quedan(clave, limite) -> int`, `pozos.sacar(clave)` | cuántos da todavía y anotar uno |
| `pozos.nuevo_dia()` | lo llama Partida al terminar el día |
| `Partida.economia: EconomiaData` | `pago_cajon`, `energia_por_lance`, `peces_por_pozo`, `precio_minimo_radio` |

Se guarda en `"partida"` → `"pozos"`; una partida vieja carga con los pozos llenos.

### Energía y finca

- `Partida.energia`: `actual`, `maximo`, `gastar(n) -> bool`, señal `cambio(actual, maximo)`.
- `Partida.finca` (clase `FincaSim`): lo talado, quitado, construido y desbloqueado en la finca.

### Sonidos y efectos de la granja

Lo que suena y salta en el mundo (los sonidos en `res://assets/audio/`, los efectos de `Efectos`):

| Cuándo | Sonido | Efecto |
| --- | --- | --- |
| Llenar la regadera en la quebrada (`MapaFinca`) o en la pila | `llenar_regadera` (lo pone `Partida.llenar_regadera`) | `&"llenar"`, en la casilla de agua o sobre la pila |
| Echar compost en una casilla | `echar_compost` | `&"compost"` |
| Echar alimento en el comedero del gallinero (con o sin tolva) | `grano` (`Sonido.tocar_en`) | |
| Recoger los huevos del nidal | `recoger_huevos` (en vez de `cosechar`) | `&"brillo"` |
| En la mañana (antes de las 10), con el nidal y huevos, al cargar la finca o al amanecer | `cacareo_huevo`, una vez al día, donde está una gallina (`gallinas.gd`, `toca_cacareo()`) | |
| En la mañana, con el flotador, al acercarse Diana al bebedero | `chorrito`, una vez al día por bebedero | |
| Fabricar la cuajada | `chapoteo`: `RecetaData.sonido` (vacío en las demás recetas) | |

## Vida: los corazones de Diana

Diana tiene **5 corazones** (`Partida.vida`, clase `VidaSim` en `sim/vida_sim.gd`). Cada golpe de un bicho quita 1 y deja 0,8 s de invulnerabilidad (Diana parpadea). Se curan solos: el primero a los **15 s** sin golpes y después **uno cada 1,3 s**; un golpe reinicia la cuenta. Al dormir amanece con todos. Los números están en `data/vida/vida.tres` (clase `VidaData`). Ficha: [diseno/vida_y_enemigos.md](diseno/vida_y_enemigos.md).

| Miembro | Para qué |
| --- | --- |
| `Partida.golpear_a_diana(origen, danio = 1, fuente = &"") -> bool` | **la forma de hacerle daño.** `false` si no le hizo nada (invulnerable o desmayada). Emite `EventBus.diana_golpeada` |
| `Partida.vida.actual`, `maximo`, `desmayo`, `es_invulnerable()`, `esta_llena()`, `curandose()`, `falta_para_curar()` | leer |
| `vida.recibir_golpe(danio)`, `avanzar(delta)`, `llenar()` | los usa Partida (`_process` llama `avanzar`; no corre con el juego en pausa) |
| señales `vida.cambio`, `golpeada`, `desmayada` | Partida las pasa a `EventBus.vida_cambio` y `diana_desmayada` |
| `Partida.cobro_por_desmayo() -> int`, `Partida.texto_desmayo(cobro)` | lo que cobra la Dra. Camila y el aviso |

**El desmayo.** Con 0 corazones Diana se queda en el suelo `segundos_desmayo` (1,2 s), Partida pide el mapa `casa_abuela.tscn` en `Llegadas/Cama` y llama `TimeManager.dormir()`. Al amanecer: media energía (`fraccion_energia_desmayo`), paga `cobro_desmayo` (50 Dz) o lo que tenga, sin quedar en negativo; no pierde nada; pone la bandera `diana_se_desmayo` (`Partida.BANDERA_DESMAYO`) y deja a Inés con el ánimo `preocupada` (`animo_ines_desmayo`); el HUD lo explica después del fundido.

**En pantalla.** `HUD/Corazones` (`scenes/ui/corazones.gd`, clase `CorazonesHud`; lo agrega `hud.gd`) dibuja los 5 corazones arriba a la izquierda. Si existe `res://assets/sprites/ui/corazones.png` (cuadros de 16x16 en fila: lleno, vacío, curándose, golpe) usa esa hoja; si no, unos temporales en código. Al recibir un golpe, el jugador (`jugador.gd`) retrocede `retroceso` px, parpadea y suena `golpe_diana`; desmayada no se mueve ni usa nada (`Jugador.desmayada`). Las animaciones `herida` y `desmayo` de `diana_frames` se usan solo si existen (`herida_<lado>` o `herida`); sin `desmayo` se acuesta de lado.

## Enemigos: bichos y plagas

Ninguno muere. Los insectos (abejas, avispas) no se dejan pegar: se esquivan, se van si Diana se aleja o llega a la orilla del agua, y el humo los calma. A las plagas (ratas, zorro) y a la culebra se les pega con una herramienta y huyen; vuelven otro día. Cada picadura o mordisco quita 1 corazón. Ficha con los números: [diseno/vida_y_enemigos.md](diseno/vida_y_enemigos.md).

**Apagados en las pruebas.** Solo aparecen con `Partida.enemigos_activos`, que `main.gd` prende (`Partida.activar_enemigos()`) cuando es la escena principal, después de cargar el guardado. Las pruebas que juegan solas instancian main dentro de otra escena y no se topan con nada; las que prueban bichos llaman `Partida.activar_enemigos()` antes de instanciar main.

| Pieza | Qué es |
| --- | --- |
| `EnemigoData` (`data/enemigo_data.gd`, uno por bicho en `data/enemigos/`) | velocidades, `radio_alerta`, `radio_abandono`, `segundos_persecucion`, `al_perderla` (`HUIR` o `CALMARSE`), `se_va_con_agua`, `danio`, `radio_mordisco`, `muerde_al_tocarla`, `herramientas_que_ahuyentan` (`ItemData.Herramienta`), `golpes_para_ahuyentar`, `se_espanta_con_humo`, `sprite` (del artista) y `sprite_temporal`, `cuadros`, `cuantos` (un enjambre son varias abejas), `sonido` y `sonido_mordisco` |
| `EnemigoSim` (`sim/enemigo_sim.gd`) | las decisiones: estados `QUIETO`, `PERSIGUE`, `HUYE`, `SE_FUE`. `actualizar(delta, distancia, en_agua, de_frente, desmayada)`, `perseguir()`, `huir()`, `puede_morder(distancia)`, `morder()`, `recibir_golpe(herramienta) -> bool`, `humo() -> bool` |
| `Enemigo` (`scenes/enemigos/enemigo.tscn`, `CharacterBody2D`) | `Enemigo.crear(datos, posicion)`; lo mueve según el estado, le pega a Diana con `Partida.golpear_a_diana`, `golpear(item) -> bool`, `humo()`, `refugio` (a dónde huye), señal `se_fue(ahuyentado)`. Grupo `enemigos`. Los que vuelan no chocan; los demás chocan con el mapa pero no con Diana |
| `EnemigosEnMapa` (`scenes/enemigos/enemigos_en_mapa.gd`) | `main` agrega uno a cada mapa (nodo `Enemigos`, como `Gente`). Cuelga los panales, pone las culebras del día y las ratas y el zorro de la noche, y atiende `accion_en_celda(&"usar")`: con una herramienta le pega al bicho a menos de 14 px de la casilla de enfrente; con el ahumador echa humo. `agregar(datos, posicion)`, `enemigos()`, `panales()`, `EnemigosEnMapa.hay_agua_cerca(nodo, posicion)` (la casilla de los pies o una vecina tiene el custom data `agua` en alguna capa del mapa), `EnemigosEnMapa.ahora()` |
| `Panal` (`scenes/enemigos/panal.gd`) | panal o avispero colgado de un árbol o del alero de una casa. `colgado` (desde el pie de su nodo: `Panal.COLGADO` en un árbol), `alborotar()`, `humo(hasta)`, `esta_calmado()`, `punto()` |
| `EnemigosData` (`data/enemigos/enemigos.tres`) | dónde y cuándo: `panales_iniciales`, `avisperos_iniciales`, `avisperos_aleros` (ruta -> {nodo de la casa: `Vector2` donde cuelga desde su pie}; `colgado_en(ruta, nodo, defecto)`), `arboles_monte` (ruta del mapa -> nodos `Arboles/...`), cercanía que alborota, ahumador, miel, `zonas_culebra` (ruta -> lista de `Rect2`), la noche del gallinero (`minuto_noche`, probabilidades, cuánto comen las ratas, cuánto asusta el zorro) |
| `Partida.enemigos` (`EnemigosSim`, `sim/enemigos_sim.gd`) | lo que se recuerda: `panales` (clave `"ruta|nodo"` -> tipo y `calmado_hasta` en minutos totales), `espantados_hoy` (culebras), `ratas_esta_noche`, `zorro_esta_noche`, `ratas_ahuyentadas`, `zorro_ahuyentado`. `en_mapa(ruta)`, `calmar()`, `esta_calmado()`, `quitar()`, `nuevo_dia()`, `sortear_noche()`, `pasar_noche()`, `guardar()`/`cargar()` |
| `Partida.datos_enemigos` | el `EnemigosData` cargado |

**Panales y avisperos.** El enjambre sale si Diana golpea o tala el árbol (`EventBus.arbol_golpeado`) o se queda cerca `segundos_cerca_*`. Con el humo del ahumador (`ahumador`, herramienta sin `Herramienta` propia: se reconoce por `EnemigosData.id_ahumador`; receta `data/recetas/ahumador.tres` con la bandera `receta_ahumador`) el panal queda calmado `minutos_calmado` y talar el árbol da `miel_por_panal` de `miel`. **Sin talar:** E con el ahumador en la mano a menos de `radio_humo` + 8 px de un panal calmado da `miel_sin_talar` (1) frasco, una vez cada `dias_entre_miel` (3) días por panal (`EnemigosSim.dias_para_miel(clave, dia, datos)`, `sacar_miel(clave, dia, datos) -> int`; el día queda en `"ultima_miel"` del panal y se guarda). El avispero no da miel. Los hachazos que no tumban un árbol a veces sueltan hojas de la copa (`Arbol.PROBABILIDAD_HOJAS`, solo adorno). Cada amanecer puede llegar un enjambre nuevo a un árbol de `arboles_monte`. Solo la finca recuerda lo talado (`Partida.arbol_talado(clave)`); los árboles de los demás mapas no se talan.

**Eventos de la noche.** A `minuto_noche` (6:00 p. m.) Partida sortea ratas (más fácil si el comedero del gallinero tiene comida) y zorro (más fácil si no está la bandera `gallinero_cerrado`, que pone la puerta del gallinero cerrada; ver [Animales](#animales)). Si Diana está en la finca, aparecen junto al comedero y la puerta del gallinero; al ahuyentarlos no vuelven esa noche. En `dia_terminado`, antes de que coman las gallinas, `pasar_noche(datos, gallinero, cerrado)` hace que las ratas sin ahuyentar se coman `comida_que_comen_ratas` del comedero y que el zorro baje `bienestar_que_quita_zorro` a cada gallina (no mueren). Si la puerta quedó cerrada antes de dormir (`cerrado`), el zorro ronda pero no les hace nada. Al amanecer un aviso lo cuenta y los bichos se van.

**Sonidos que se piden** (si no existen no pasa nada): `golpe_diana`, `desmayo`, `zumbido`, `picadura`, `culebra`, `rata`, `zorro`, `humo`.

## Clima: sol, nublado o lluvia

El autoload `Clima` (`autoload/clima.gd`, lógica en `ClimaSim`, `sim/clima_sim.gd`) dice el clima de hoy y el de mañana. Cada amanecer el pronóstico de ayer se cumple (`hoy = manana`) y se sortea uno nuevo para mañana con las probabilidades de la temporada de mañana. Así la radio nunca falla el pronóstico. La partida nueva empieza con sol.

| Miembro | Para qué |
| --- | --- |
| `hoy: String`, `manana: String` | `"sol"`, `"nublado"` o `"lluvia"` (constantes `ClimaSim.SOL`, `NUBLADO`, `LLUVIA`) |
| `llueve() -> bool`, `llueve_manana() -> bool` | atajos |
| `poner(hoy, manana = "")` | pone un clima a mano (pruebas, escenas de la historia). Avisa `clima_cambiado` |
| `guardar()`, `cargar(datos)` | los usa el SaveManager |
| `ClimaSim.palabra(clima)` | "soleado", "nublado", "lluvioso" para armar frases |
| señal `EventBus.clima_cambiado(hoy, manana)` | al amanecer y al cargar |

**Probabilidades:** `data/clima/clima.tres` (clase `ClimaData`, `data/clima_data.gd`). Por temporada (`verano_grande`, `primeras_lluvias`, `veranillo`, `segundas_lluvias`), un peso para cada clima; cuentan en proporción. Hoy: verano grande 70/20/10 (sol/nublado/lluvia), primeras lluvias 25/30/45, veranillo 55/30/15, segundas lluvias 20/25/55. **Todos para validar con Diana** (están en `notas`, en el Inspector). Falta El Niño y La Niña.

**La lluvia riega sola.** Al terminar el día Partida llama `cultivos.nuevo_dia(Clima.llueve_manana())`: si el día que amanece es de lluvia, lo sembrado crece esa noche aunque no se haya regado y la tierra amanece mojada.

**Los diálogos** reciben `"clima"` (el de hoy) y `"clima_manana"` en el contexto (`Gente.contexto(id)` y `Gente.contexto_general()`), y `Dialogos.cumple()` entiende la condición `"clima_manana"`. Ojo: `revisar_dialogos.py` acepta también `"tormenta"`, pero ese clima todavía no existe en el juego, así que esas líneas no salen.

**En el HUD:** un ícono de 9x9 junto a la fecha (`HUD/Reloj/Lineas/FilaFecha/IconoClima`, `scenes/ui/icono_clima.gd`) dibuja el clima de hoy: sol, nublado o lluvia. Se entera por `clima_cambiado`. El dibujo es temporal en código; si existe `res://assets/sprites/ui/clima_<sol|nublado|lluvia>.png`, usa esa imagen.

**Lo que se ve:** `scenes/world/lluvia.tscn` (va en `main.tscn`, antes del HUD) pone gotas (`CPUParticles2D`) y una luz más gris con lluvia, y un poco más apagada con nublado. Solo al aire libre: no llueve en `casa_abuela.tscn`, `cueva.tscn` ni en `scenes/world/interiores/` (`Lluvia.es_al_aire_libre(ruta)`). Es temporal y está aislada para que el artista la cambie sin tocar nada más; se entera del clima por `clima_cambiado` y del mapa por `mapa_cargado`. Una escena nueva en `scenes/world/` que no sea un mapa (como esta) hay que agregarla a las listas `NO_SON_*` de `tests/test_conexiones.gd`, `tests/test_mapa_mundo.gd` y `prueba_puertas.gd`.

## Radio comunitaria

Hay una radio en la mesa de la casa de la finca (`casa_abuela.tscn`, `Muebles/Radio`) y otra en la cabina de la casa comunal (`interiores/casa_comunal.tscn`, `Muebles/Radio`, con `mostrar_sprite = false` porque la cabina ya se ve). La escena es `scenes/world/objetos/radio.tscn` (sprite temporal `assets/sprites/temporal/radio.png`, 16x16): con E emite `EventBus.radio_pedida` y la ventana `HUD/Radio` (`scenes/ui/radio.gd`) transmite línea por línea, letra por letra y con una pausa entre líneas. E adelanta; al final E o Esc la apagan. Mientras suena el juego está en pausa. La emisión es la misma todo el día y cambia de un día a otro sin repetir siempre las mismas líneas (ver abajo).

La emisión (`RadioSim`, `sim/radio_sim.gd`) va en este orden: saludo, pronóstico de mañana, 2 o 3 precios (o una línea de relleno si no hay ninguno que anunciar), una noticia de la vereda y el cierre.

**Contrato de `data/radio/radio.json`** (lo escribe el chat de personajes):

```json
{"lineas": [{"id": "...", "tipo": "saludo|pronostico|precios|sin_precios|noticia|cierre", "texto": "...", "cond": {...}, "peso": 1}]}
```

- **Rotación:** se descartan las que no cumplen `cond` y, de las que quedan, se toma la que hace más tiempo no suena (las que nunca han sonado van primero); solo entre esas gana la más específica y después decide `peso`. Así una noticia nueva, que se abre con su `bandera`, sale el primer día y después todas van rotando: no se repite una línea hasta que hayan sonado las demás que cumplen. `RadioSim.escuchadas` (id → `dia_total` en que sonó) se guarda con los vecinos: la radio vive en `Gente.radio` y `Gente.guardar()` la lleva en `"radio"`; una partida vieja empieza sin nada escuchado.
- La emisión de un día se arma una sola vez (`Gente.radio.emision_del_dia(dia_total, ...)`) y se repite igual el resto del día, aunque cambie una bandera. Las condiciones son las de `Dialogos.cumple()` más `"clima_manana": "sol|nublado|lluvia"` (para el pronóstico). El contexto es `Gente.contexto_general()`: `temporada`, `clima`, `clima_manana`, `hora`, `dia_semana`, `banderas` (no hay `corazones` ni `lugar`).
- Marcas en los textos: `{producto}` y `{precio}` (en las de precios), `{dia}` (número del día) y `{temporada}` ("Primeras lluvias").
- Precios: `RadioSim.elegir_precios(items, azar, conocidos, minimo)` toma de 2 a 3 productos (`ItemData.Tipo.PRODUCTO`) con su `precio_venta`, lo que paga el mercado, **solo de los que Diana conoce** (`Partida.conocidos`) y que valen al menos `EconomiaData.precio_minimo_radio` (5 Dz en `economia.tres`: la fibra, el cuajo o la piedra no son noticia). El precio llega solo con el número ("15", "1.500"), porque las líneas dicen "{precio} Duraznos". Cada precio usa una línea de tipo `precios` sin repetir la frase si hay varias. No se usa `precio_compra` porque la frase no sabe si es para comprar o para vender.
- Si no hay ningún precio que anunciar (al principio de la partida), en su lugar va una línea de tipo `sin_precios` (`RadioSim.SIN_PRECIOS`; en `radio.json` hay dos, y si faltan, la de respaldo).
- **Lo que Diana conoce:** `Partida.conocidos` (id en texto → `true`). `Partida.conocer(id)` lo anota; lo llaman `dar()` (cosechas, producción, regalos, lo que se recoge), `vender()`, `vender_cajon()` (lo que se llevó la chiva) y `fabricar()`. Se guarda en `"partida"` → `"conocidos"` (lista de ids); una partida vieja que no lo trae toma lo que hay en la mochila al cargar (`Partida.cargar_conocidos(datos)`).
- Si el archivo no existe, está mal escrito o le falta un tipo, ese tipo dice una frase de respaldo (`RadioSim.RESPALDO`, y para el pronóstico `RESPALDO_PRONOSTICO` según el clima de mañana). Nunca falla.
- Las pruebas cargan el JSON desde texto: `RadioSim.new().cargar_texto(texto)`.

## Libreta de campo

Pantalla `HUD/Libreta` (`scenes/ui/libreta.gd`): se abre con **L** (acción `libreta`) si no hay otra ventana abierta y pausa el árbol, como la tienda. Pestañas Animales, Cultivos, Vecinos y Notas de la abuela; Q/E o ←/→ cambian de pestaña, ↑/↓ eligen, L o Esc la cierran. Con la libreta abierta ninguna otra ventana recibe teclas.

**Arte** (del artista, [entregas](arte/ENTREGAS_RONDA2.md#libreta-de-campo)): el libro es `libreta_abierta.png` en (104, 36); las pestañas, `libreta_pestanas.png` (fila 1 la elegida); los íconos de estado, los corazones, la gota y la espiga, `libreta_iconos.png` (enum `Icono` de `libreta.gd`, en el orden de la hoja); la ayuda de las teclas va en un papelito con `libreta.png` en 9 partes (`NinePatchRect`, márgenes 12). Los retratos de 16x16 (`retratos/<nombre>.png`) salen en las listas de animales y vecinos y a escala 2 en las fichas: `LibretaSim.retrato_animal(animal)` da el pelaje de la gallina (el mismo color que en el mapa) o `lucero` para la vaca y su cría, y `LibretaSim.ruta_retrato(nombre)` la ruta o "" si no existe (un vecino sin retrato usa su cara de la hoja de caminar). Las barras y la gráfica se pintan en código con los colores de la ficha.

**Animaciones y sonidos:** abrir pasa los 3 cuadros de `libreta_abrir.png` (60 ms cada uno) con `abrir_libreta`; cerrar, los mismos al revés: el juego sigue de una vez y la libreta se esconde al terminar (L durante el cierre la abre otra vez). Cambiar de pestaña pasa los 4 cuadros de `libreta_pagina.png` (40 ms) con `pasar_pagina`. La primera vez que se lee una nota de la abuela suena `lapiz` y queda la bandera `nota_leida_<id>` (`LibretaSim.leer(nota, banderas)`, `es_nueva()`); las que faltan por leer dicen "(nueva)" en la lista.

Las cuentas y los textos están en `LibretaSim` (`sim/libreta_sim.gd`, estático, con pruebas): `estado(animal, raza)` (`"bien"`, `"atencion"`, `"enferma"`), `atencion(animales, buscar_raza)`, `nivel_racion(hay, requerida)` y `texto_racion(instalacion, raza)` ("falta" por debajo del 90 % de lo que pide la raza, "sobra" por encima del 125 %, **para validar con Diana**), `texto_produccion`, `resumen(registro)`, `por_noche(animales, hoy, noches)` (huevos del gallinero por noche), `sembrado(cultivos)`, `vecinos_conocidos(relaciones, ids)` (le han hablado, tuvo una escena o recibió un regalo) y `decimal(valor)` ("2,6").

**Ficha de una cría** (`AnimalSim.es_cria`, como Aurora): debajo del retrato (`aurora.png`) salen `LibretaSim.lineas_cria(cria, raza, nombre_madre)` ("Hija de Lucero · 3 días de vida", "Tomó el calostro" en tinta o "No tomó el calostro" en rojo, "Toma leche de Lucero: le quedan 53 días" o "Ya no toma leche: come del pesebre", "Dará leche en unos 2 años"), las barras de nutrición, salud y bienestar, `LibretaSim.texto_salud_bienestar(animal)` ("Salud: sana · Bienestar: un poco intranquila"), si está enferma, "Anoche: tomó leche" (o "le faltó leche") y su descripción. **No** lleva potencial, producción, ración del pesebre, condición corporal ni la gráfica de leche. En la lista, `LibretaSim.estado` y `atencion` no la ponen en atención por no beber mientras lacta ("a Aurora le faltó leche" si la madre no comió); un animal con salud bajo 0,5 sale en atención.

**Regalos descubiertos:** cada regalo aceptado queda en `Relacion.descubiertos` (id del objeto → categoría) y no se borra con la temporada, a diferencia de `regalos_temporada`. `Gente.relaciones.descubiertos(id)` los devuelve agrupados: `{"ama": [&"hierbabuena"], "gusta": [], "neutro": [], "disgusta": [], "odia": []}` (siempre las cinco, en orden de id). Se guardan con los vecinos; una partida vieja carga sin ninguno.

**Notas de la abuela:** `data/libreta/notas_abuela.json`, lo escriben los guionistas. Si no existe, la pestaña dice que las páginas están en blanco.

```json
{"notas": [{"id": "chorrita", "titulo": "La Chorrita", "texto": "...", "requiere_bandera": "chorritas_vistas"}]}
```

Sin `requiere_bandera` (o vacía) la nota se ve desde el principio. Salen en el orden del archivo.

**Mapa de la huerta:** cada casilla es un cuadrito del color de su fertilidad (verde rica, café buena, claro cansada, blanco agotada) con un punto en el medio por lo de hoy (amarillo lista, azul regada, oscuro sembrada). Debajo, el conteo por banda: `LibretaSim.fertilidad_huerta(cultivos)` (`[agotada, cansada, normal, rica]`) y `texto_fertilidad(cuantas)` ("Tierra: 3 rica · 5 buena").

**Falta:** el día en que llegó cada animal; los favores abiertos de cada vecino.

## Metas: encargos, Junta y objetivos

El autoload `Metas` (`autoload/metas.gd`) es lo que le da a Diana algo que hacer cada día. Junta la lógica de `sim/` con la mochila, el dinero y los vecinos, y se guarda en `"metas"` (sin cambiar la versión: una partida vieja empieza sin encargos). El diseño y los números están en [encargos y Junta](diseno/encargos_y_junta.md).

### Encargos de los vecinos

`Metas.encargos` (`EncargosSim`, `sim/encargos_sim.gd`) con `datos` (`EncargosData`, `data/encargos/encargos.tres`) y el catálogo (`EncargoData`, uno por `.tres` en `data/encargos/pedidos/`, se cargan solos). Los días son `Fecha.dia_total()` (`Metas.hoy()`).

| Miembro | Para qué |
| --- | --- |
| `encargos.ofrecidos`, `encargos.activos` | publicados (`[{"id", "hasta"}]`) y aceptados (`[{"id", "dia_limite"}]`) |
| `encargos.encargo(id)`, `activo_de(vecino)`, `ofrecido_de(vecino)`, `cabe_otro()`, `faltan(id, totales)`, `dias_que_quedan(id, dia)`, `total_cumplidos()` | leer |
| `encargos.publicar(id, dia)` | publica uno a mano (pruebas, escenas) |
| `Metas.aceptar_encargo(id) -> bool` | Diana dice que sí (avisa si ya tiene 3) |
| `Metas.entregar_encargo(id) -> bool` | quita lo pedido, paga, cariño +5, confianza +8, gratitud, regalo, banderas `encargo_<id>_cumplido` y `primer_encargo_cumplido` |
| `Metas.escena_entrega(vecino)`, `escena_reclamo(vecino)`, `escena_pide(vecino)` | las escenas que se arman aquí (ids `encargo_entrega`, `encargo_reclamo`, `encargo_pide`) |
| `Metas.lineas_encargos()` | "Rosalba: Huevo 4/12 · quedan 2 días", una por aceptado |
| `Metas.avisos_radio()` | lo que dice la radio de los pedidos publicados |
| `Metas.nuevo_dia()` | la mañana (la llama `dia_empezado`): vencen los pasados de plazo (−3 cariño, −10 confianza, molestia) y a veces llega un pedido |
| señal `Metas.cambio` | cambió algo que muestra el panel |

**En la charla:** `Gente.escena_disponible(id)` elige, en orden: entregar el encargo (si Diana lleva todo), reclamar uno vencido, las escenas de la historia (`data/dialogos/`) y, al final, pedir el encargo publicado de ese vecino (si a Diana le cabe otro). Entregar no gasta la escena del día. `Gente.aplicar_efectos` le pasa a `Metas.aplicar_efectos` los efectos `abre_encargo` (lo pueden usar los JSON de diálogos; el revisor comprueba que el encargo exista), `rechaza_encargo`, `entrega_encargo` y `olvida_reclamo`.

**En la radio:** `RadioSim.transmision(..., avisos)` y `emision_del_dia(..., avisos)` reciben frases ya armadas que van después de la noticia; `radio.gd` le pasa `Metas.avisos_radio()`.

**Tablero de encargos:** en la tienda de Aurelio (`interiores/tienda_aurelio.tscn`, `Muebles/Tablero`, lo pone `generar_mapas.py`). La escena es `scenes/world/objetos/tablero.tscn` (`TableroAnuncios`, con `tipo` `&"encargos"` o `&"junta"` y `mostrar_sprite`): con E emite `EventBus.tablero_pedido(tipo)` y la ventana `HUD/Tablero` (`VentanaTablero`, `scenes/ui/ventana_tablero.gd`) muestra los pedidos (E los acepta) y los aceptados con lo que falta. ↑/↓ eligen, Esc o I cierran, pausa el juego. `MetasHud.agregar_a(hud)` (`scenes/ui/metas_hud.gd`) pone la ventana en el HUD; `hud.gd` lo llama con una línea.

### Tablero de la Junta

`Metas.junta` (`JuntaSim`, `sim/junta_sim.gd`, pruebas en `tests/test_junta_sim.gd`) con un `ProyectoData` por `.tres` en `data/junta/` (`id`, `nombre`, `descripcion`, `orden`, `aportes` {objeto: cuántos}, `dinero`, `requiere_bandera`, `bandera` (vacía: `proyecto_<id>_hecho`, `bandera_hecho()`), `aviso`, y de recompensa `carino_todos`, `carino_efrain`, `regalo`, `regalo_cantidad`, `bono_cajon`).

| Miembro | Para qué |
| --- | --- |
| `junta.disponibles(banderas)`, `bloqueados(banderas)`, `terminados()` | los proyectos según las banderas, en orden |
| `junta.falta(id, objeto)`, `falta_dinero(id)`, `progreso(id)` (0 a 1), `completo(id)`, `esta_hecho(id)`, `bono_cajon()` | leer |
| `junta.aportar(id, objeto, n)`, `aportar_dinero(id, n)` | reciben hasta lo que falta y devuelven cuánto recibieron (no tocan la mochila) |
| `Metas.tablero_junta_abierto()` | Efraín ya le explicó el tablero (bandera `tablero_junta_abierto` de su escena `efrain_junta`) |
| `Metas.aportar_objeto(id, objeto) -> int` | aporta todo lo que Diana lleva de ese objeto, hasta lo que falta |
| `Metas.aportar_dinero(id, n := 50) -> int` | aporta Duraznos (0 si no le alcanza) |
| `Metas.terminar_proyecto(id)` | lo llama solo el último aporte: bandera del proyecto, cariño a los vecinos conocidos y a Efraín, regalo, bono del cajón y "¡La Junta terminó el puente colgante! ..." |
| `Metas.lineas_junta()` | "El puente colgante: 45 %" de los que tienen algo aportado (para el panel) |

El primer aporte deja la bandera `junta_primer_aporte`. La ventana es la misma `VentanaTablero` en modo `&"junta"`: muestra 2 proyectos a la vez con una fila por aporte ("Leña: 12/30 · lleva 5", E aporta) y otra para los Duraznos (de a 50), y abajo los que esperan y los terminados. El tablero está en `interiores/casa_comunal.tscn` (`Muebles/Tablero`, sin dibujo, sobre el corcho). Se guarda en `"metas"` → `"junta"` (aportes, Duraznos y terminados; una partida vieja empieza en cero).

**Las zonas altas:** `Puerta.requiere_bandera` y `Puerta.aviso_cerrada`. La salida del bosque de la finca y la del nacimiento piden `proyecto_puente_colgante_hecho`; la del páramo, `proyecto_reserva_nacimiento_hecho`. Las de regreso están siempre abiertas. `generar_mapas.py` las pone (`CERRADA_BOSQUE`, `CERRADA_PARAMO`); la de la finca está a mano en `finca.tscn`.

### Feria de fin de temporada

El último día de cada temporada (`Metas.es_dia_de_feria()`): `Metas.texto_feria()` (para el panel; "" si no hay o ya ganó), `producto_para_feria()` (el producto de `EncargosData.feria_productos` que más vale con al menos `feria_cantidad`), `premio_feria(producto)` y `ganar_feria(producto)`. La escena `feria_premio` la arma `Metas.escena_feria(&"efrain")` (sale antes que las de la historia, como la entrega de un encargo; efecto `premio_feria`). Queda la bandera `Metas.bandera_feria()` (`feria_<año>_<temporada>_ganada`) y `feria_ganada`. `nuevo_dia()` lo avisa en la mañana y `avisos_radio()` lo suma.

### Objetivos y panel

**Objetivos de la historia:** `data/objetivos/historia.json` (`{"objetivos": [{"id", "texto", "aviso", "cuando", "hecho"}]}`, en el orden en que se muestran). `cuando` dice desde cuándo se muestra y `hecho` cuándo se cumplió, con `bandera`, `sin_bandera` (un id o una lista) y `conoce_alguno` (objetos de `Partida.conocidos`). `{tramos}` en el texto son los tramos de la cerca arreglados. No se guardan: salen de las banderas. Lógica en `ObjetivosSim` (`sim/objetivos_sim.gd`, pruebas en `tests/test_objetivos.gd`).

| Miembro | Para qué |
| --- | --- |
| `Metas.textos_objetivos()` | los primeros 3 pendientes que ya se abrieron |
| `Metas.quienes_piden()` | nombres de los vecinos con un pedido publicado |
| `Metas.encargo_completo(i)` | el aceptado número `i` ya se puede entregar |
| `Metas.pedir_revision()` | revisa los objetivos al final del cuadro (lo llaman las banderas, la mochila, los animales, las misiones, los partos y la hora) |
| `Metas.revisar_objetivos(avisar)` | si se cumplió uno de los que estaban a la vista: `mensaje_importante` "¡Objetivo cumplido! <aviso>." y suena `lapiz`. Al cargar no avisa |

**Panel:** `HUD/Objetivos` (`PanelObjetivos`, `scenes/ui/panel_objetivos.gd`, lo pone `MetasHud`), en la zona libre que deja el HUD arriba a la derecha (`PanelObjetivos.ZONA`: x de 502 a 636, y de 66 a 176, la vigila `test_interfaz`), por debajo de las ventanas. Si no cabe, corta las últimas líneas y deja "…". Muestra "Encargos" (las líneas de `lineas_encargos()`, en verde las que ya se pueden entregar), "Piden: ..." y "Historia". Con **O** (acción `objetivos`) se pliega al título "Objetivos: n (O)". `textos()` da lo que se ve, para las pruebas.

## SaveManager: guardado

Guarda solo, cada mañana (en `dia_empezado`), en `user://save.json`. Al abrir el juego, `main.gd` llama `SaveManager.empezar()`, que carga la partida si existe. El archivo lleva `"version"` para poder convertir partidas viejas: `SaveManager.migrar(guardado)` lo lleva paso a paso a la versión de hoy antes de cargarlo.

| Versión | Qué cambió | Cómo se migra |
| --- | --- | --- |
| 1 | la primera | |
| 2 | los animales, en `"partida"` → `"animales"` | queda sin gallinas; si la bandera `lucero_regalada` está puesta, Lucero vuelve al corral como la regala la abuela (`SaveManager.LUCERO_REGALADA`), porque esa escena no se repite |
| 3 | el clima, en `"clima"` (`hoy` y `manana`) | ese día hace sol y el de mañana se sortea |

| Miembro | Para qué |
| --- | --- |
| `guardar() -> bool`, `cargar() -> bool`, `existe()`, `borrar()` | manejo del archivo |
| `datos() -> Dictionary` | todo lo que se guarda |
| señales `partida_guardada`, `partida_cargada` | por si una escena tiene que redibujarse después de cargar |
| `activo: bool` | si es `false` no guarda al dormir |
| `ruta: String` | las pruebas usan otro archivo para no pisar el del jugador |
| `VERSION`, `migrar(guardado) -> Dictionary` | versión de hoy (3) y la conversión de partidas viejas (estática, no cambia lo que recibe) |

Para empezar de cero: `godot --path granja-viva -- --nueva-partida`.

**Si tu sistema tiene estado que debe sobrevivir:** dale `guardar() -> Dictionary` y `cargar(datos)` que usen solo tipos de JSON (texto, números, listas, diccionarios con claves de texto; los `Vector2i` como `x` e `y`) y pide que se agregue en `SaveManager.datos()` y `aplicar()` (y que se suba la versión con su paso en `migrar()`). Recuerda que JSON devuelve todos los números como decimales: conviértelos con `int()` al cargar.

Hoy se guarda: fecha y hora, el clima de hoy y el pronóstico, energía, dinero, la mochila espacio por espacio, la ranura, el agua de las regaderas (`"partida"` → `"regaderas"`, sin cambiar la versión: si no está, llegan llenas), la tierra (con la fertilidad y el último cultivo de cada casilla, y las desaradas que se recuerdan con `"arada": false`; sin fertilidad carga en 65), las composteras (`"partida"` → `"composteras"`), los cambios de la finca, el cajón, los peces sacados hoy de cada pozo (`"partida"` → `"pozos"`), lo que quedó en el suelo de cada mapa (`"partida"` → `"caidos"`, sin cambiar la versión: si no está, el suelo queda limpio), lo que Diana conoce para la radio (`"partida"` → `"conocidos"`; si no está, lo de la mochila), los panales y avisperos con su calma y las culebras espantadas hoy (`"partida"` → `"enemigos"`, sin cambiar la versión: si no está, se ponen los iniciales), los animales (gallinas, Lucero, comederos, bebederos, boñigas del corral y las recogidas desde el principio, mejoras de cada instalación, huevos por noche, calostro, la madre de cada cría, huevos y leche por recoger, y el registro de las últimas 28 noches de cada uno), los vecinos (cariño, confianza, ánimos, regalos de la temporada, regalos descubiertos, escenas vistas, últimas líneas, banderas, entre ellas el avance de la cerca del corral y `lucero_regalada`), las líneas de la radio que ya sonaron, las metas (`"metas"`: encargos publicados, aceptados, cumplidos, en espera y por reclamar, y lo aportado a cada proyecto de la Junta con los terminados; sin cambiar la versión) y lo recogido en los mapas (`Recolectable.registro`). No se guarda el mapa donde estaba Diana: al abrir el juego aparece frente a la casa.

## Charlas con los vecinos

Lo que dice cada vecino lo elige `Dialogos` (`sim/dialogos.gd`) y lo que contesta Diana, `CharlaSim` (`sim/charla_sim.gd`, lee `data/dialogos/diana.json`). `Gente` los junta con el estado de cada relación y `scenes/ui/dialogo.gd` arma la conversación. El formato de los JSON está en [relaciones.md](personajes/relaciones.md#formato).

| API | Qué hace |
| --- | --- |
| `Gente.decir(id, tipo, regalo := "")` | El texto listo de una línea (como antes). Anota la línea en `ultimas_lineas` y en `lineas_dichas` |
| `Gente.decir_linea(id, tipo, regalo := "")` | Igual, pero devuelve la línea entera: `"texto"` listo y, si los trae, `"tema"`, `"respuestas"`, `"replica"`. Sin línea del vecino ni común: `{"tipo", "texto": "…"}` |
| `Gente.respuestas_de_diana(id, linea := {})` | Las opciones de Diana para esa línea: `[amable, otro tono, despedida]` y, si el vecino atiende su tienda, `RESPUESTA_TIENDA` de cuarta. Cada respuesta es `{"texto", "tono", "tema", "accion": "responder"}` (con `replica`, `efectos` o `sigue` si los trae); la despedida, `{"texto", "accion": "adios"}` |
| `Gente.responder(id, opcion)` | Diana eligió esa opción: la anota en `frases_hoy`, suma el cariño si el tono es `amable` (`RelacionesSim.responder_amable`, una vez al día) y devuelve la réplica del vecino ya lista ("" para `adios`). Los `efectos` de la opción los aplica `dialogo.gd` con `Gente.aplicar_efectos` |
| `Gente.replica(id, opcion)` | La réplica, en este orden: la de la opción; una línea `replica` del vecino (cond `tono`/`tema`); la general del tema; su `reaccion_amable` si fue amable; la general del tono |
| `Gente.charla` | El `CharlaSim` cargado: `opciones(linea, ctx, evitar, azar, trato)`, `despedida(ctx, evitar, azar, trato)`, `replica_general(tema, tono, ctx, evitar, azar, solo_tema)`, `trato(id)`, `CharlaSim.tema_de(linea)` |
| `Gente.MAX_RESPUESTAS` | 3: a la tercera respuesta el vecino contesta y cierra con `cierre` |
| `Dialogos.elegir_linea(id, tipo, ctx, ultimas, azar, dichas := {}, hoy := -1)` | Con `dichas` (id → `Fecha.dia_total`) rota: `Dialogos.menos_recientes(lineas, dichas, hoy)` deja las no dichas o dichas hace `DIAS_SIN_REPETIR` (14) días o más; si no hay, las que hace más tiempo no se dicen. En `TIPOS_DEL_MOMENTO` gana primero la más específica |
| `Dialogos.candidatas_con_comunes(id, tipo, ctx)` | Las del vecino más las `comunes` de `diana.json` que sirven (todas si él no tiene; si tiene, las comunes con condiciones al menos igual de específicas) |

**En la relación** (`RelacionesSim.Relacion`, se guardan con los vecinos; una partida vieja carga sin nada): `lineas_dichas` (id de línea → `dia_total` en que la dijo por última vez) y `frases_hoy` (lo que Diana le dijo hoy y las réplicas generales que oyó; `nuevo_dia()` lo borra). `ultimas_lineas` sigue igual (las 3 últimas, la usa también la libreta).

**Condiciones nuevas** en `Dialogos.cumple`: `tono` y `tema` (las pone `Gente.replica` en el contexto para elegir una línea `replica`); `energia_max` y `vida_max` (fracción de 0 a 1: `Gente.contexto_general()` trae `"energia"` y `"vida"` de Diana, `Partida.energia` y `Partida.vida`), y `cumpleanos` (bool: `Gente.contexto(id)` trae `"cumpleanos": Gente.es_cumpleanos(id)`). `Dialogos.cuenta_conds(cond)` mide qué tan específica es una línea: `cumpleanos` suma 2 más y `energia_max`/`vida_max` 1 más. `CharlaSim.del_momento(frases)` deja solo las frases de Diana con esas condiciones si alguna se cumple (`CharlaSim.CONDS_DEL_MOMENTO`).

**Para los encargos:** una respuesta propia puede traer `efectos` (por ejemplo `bandera` o `abre_mision`) y `cond`; `dialogo.gd` aplica los efectos al elegirla, igual que en las escenas. Con `sigue` la respuesta abre una escena del mismo archivo y esa escena reemplaza la réplica.

## Historia: efectos de las escenas y banderas corral_arreglado y primera_gallina

- **Efecto `da_animal`** en las escenas de `data/dialogos/<id>.json`: `{"especie": "vaca", "raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7}`. `Gente.aplicar_efectos` emite `EventBus.animal_llega(&"vaca", datos)` con todo lo demás en `datos` (`raza`, `nombre`, `dias_prenez`, `edad_dias`); los números enteros llegan como `int`. Lo usa la escena `ines_regala_lucero`. `herramientas/revisar_dialogos.py` revisa sus claves.
- **Efecto `da_objeto` con `cantidad`:** `{"da_objeto": "colino_platano", "cantidad": 2}` pone 2 en la mochila con `Partida.dar` y avisa "+2 Colino...". Sin `cantidad` da uno (`Gente.cantidad_de(efectos)`, que convierte el decimal del JSON y nunca da menos de 1). Si el objeto todavía no existe en `data/items/`, queda la bandera `tiene_<id>` como antes. `RelacionesSim.aplicar_efectos` devuelve `cantidad` en lo de "aparte" junto a `da_objeto`.
- **Condición `tiene_objeto` con `cantidad`:** `{"tiene_objeto": "leche_buena", "cantidad": 3}` se cumple si Diana lleva al menos 3 en la mochila (sin `cantidad`, uno). El contexto de los diálogos trae `"objetos"` (id → cuántos, `Partida.inventario.totales()`) en `Gente.contexto_general()`. `Dialogos.cantidad_de(datos)` lee la `cantidad` (decimal del JSON, nunca menos de 1). La usa la escena `ruperta_cuajada`.
- **Efecto `quita_objeto` con `cantidad`:** `{"quita_objeto": "leche_buena", "cantidad": 3}` se los quita de la mochila con `inventario.quitar` y avisa "−3 Leche buena"; si no alcanzan no quita nada. No va en el mismo paso que `da_objeto` (comparten `cantidad`; el revisor lo marca). Ruperta se queda con los 3 litros en el primer paso de `ruperta_cuajada`. `revisar_dialogos.py` revisa que el objeto exista en `data/items/`.
- **Efecto `carino_a`:** `{"carino_a": {"rosalba": 3, "efrain": -2}}` da (o quita) cariño en puntos a otros vecinos desde la escena de uno; respeta los topes de cariño y los ids que no existen se ignoran. `revisar_dialogos.py` revisa que los vecinos estén en `personajes.json`, que los puntos sean enteros y que `cantidad` vaya junto a `da_objeto`.
- **Bandera `corral_arreglado`** en `Gente.relaciones.banderas` (se guarda con los vecinos): queda puesta cuando Diana arregla los 4 tramos de la cerca del corral viejo, y en ese momento se emite `EventBus.mision_cumplida(&"cerca_corral")` una sola vez. Las reglas están en `CercaCorral` (`sim/cerca_corral.gd`): una bandera por tramo (`cerca_corral_tramo_1` a `_4`) y `lucero_regalada` cuando la abuela ya dio la vaca.
- **Bandera `primer_parto`** (`Gente.BANDERA_PRIMER_PARTO`): queda puesta el amanecer después del primer parto en la finca (Lucero pare a Aurora). Sirve para la escena o las líneas del primer hito del Acto 1.
- **Bandera `primera_gallina`** en `Gente.relaciones.banderas` (constante `Gente.BANDERA_PRIMERA_GALLINA`): queda puesta cuando llega la primera gallina al gallinero (comprada o regalada; Gente escucha `EventBus.animal_llega` después de Partida). `Gente.anotar_animales(Partida.animales)` la pone si el gallinero tiene alguna; el SaveManager la llama al cargar, así una partida vieja con gallinas también la tiene. Es la única que usan los diálogos y la radio (desde el 07/12/2026 ya no hay `gallinas_llegaron` en los JSON; una prueba lo vigila). El código sigue poniendo también `gallinas_llegaron` (`Gente.BANDERA_GALLINAS_LLEGARON`) por compatibilidad con partidas viejas.

## Input Map

| Acción | Teclado | Ratón |
| --- | --- | --- |
| `mover_arriba`, `mover_abajo`, `mover_izquierda`, `mover_derecha` | WASD o flechas | |
| `usar_herramienta` | C o espacio | clic izquierdo |
| `interactuar` | E | clic derecho |
| `inventario` | I o Tab | |
| `pausa` | Esc | |
| `libreta` | L | |
| `objetivos` | O | pliega y despliega el panel de objetivos |
| `ranura_1` … `ranura_5` | 1 a 5 | clic en la ranura |
| `barra_siguiente`, `barra_anterior` | | rueda |
| `ayuda` | H o F1 | |

Las acciones `ranura_6` a `ranura_12` (6 a 0, - e =) se quitaron el 08/12/2026 con la barra de 5. El diálogo sigue eligiendo respuestas con `ranura_1` a `ranura_4`.

**El aviso de lo que se puede hacer** (`HUD/Indicador`, clase `IndicadorAccion`, `scenes/ui/indicador_accion.gd`). Cada objeto sigue teniendo su `Label` hijo llamado `Aviso` (o en el grupo `aviso_accion`) con un texto como `"E: hablar con Aurelio"` y lo prende o apaga según Diana esté cerca; el indicador los recoge al entrar al árbol (`SceneTree.node_added`), los deja transparentes (`self_modulate.a = 0`, así `visible` sigue diciendo si hay algo que hacer y las pruebas que lo miran siguen igual) y muestra **uno solo**: el del objeto más cercano a Diana (con `cercania_extra`), en una plaquita oscura con la tecla en un cuadrito crema y la acción con mayúscula ("E  Hablar con Aurelio"), donde salía el cartel. Si no hay ninguno y el cursor de casilla del campo está visible (grupo `cursor_herramienta`, lo pone `campo.gd`), dice qué hace C con lo de la mano (`IndicadorAccion.verbo_herramienta(item)`: Arar, Regar, Hachar, Picar, Machetear, Sembrar, Poner..., Echar compost). Se esconde con una ventana abierta (pausa) o si Diana está desmayada. `texto_actual` es lo que muestra (para las pruebas). Un objeto nuevo solo tiene que traer su `Label` `Aviso` con `"E: ..."`.

**La ayuda de teclas** (`HUD/Ayuda`, clase `AyudaTeclas`): abajo a la izquierda siempre está la tira "H Controles"; H o F1 (acción `ayuda`) abren o cierran el panel con todos los controles (`FILAS`). No pausa ni toma el ratón. La primera vez que se juega se abre solo 9 s y queda anotado en `user://ajustes.cfg` (`[ayuda] vista=true`, no es parte de la partida); sin ventana (pruebas) no se abre solo ni escribe nada. `alternar()`, `mostrar_por(segundos)`, `esta_abierta()`.

Un objeto que responde a `interactuar` debe usar `Cercania` (en `scenes/world/objetos/cercania.gd`) para que solo responda el más cercano, y marcar el evento como atendido. El cajón de envío y los recolectables son buenos ejemplos.

## Pruebas

- Lógica pura (`sim/`): `cd granja-viva && godot --headless -s addons/gut/gut_cmdln.gd`
- Pruebas que juegan solas: `bash herramientas/pruebas_juego/correr.sh` (incluye `prueba_interfaz` (indicador de acción, barra con el ratón, mochila, ayuda y que todo quepa en 640x360), `prueba_caidos`, `prueba_cajon`, `prueba_encargos`, `prueba_objetivos`, `prueba_junta`, `prueba_guardado`, `prueba_lluvia`, `prueba_pesca`, `prueba_radio`, `prueba_vida`, `prueba_enemigos` y `prueba_plagas`). `prueba_un_mes` juega 28 días seguidos con todo prendido (bichos incluidos), revisa cada día que no haya valores imposibles, guarda y carga cada 5 días comparando todo lo guardado, llena la mochila el día 4 para que la miel caiga al suelo y la recoge el día 6, y vigila que no se acumulen nodos.
