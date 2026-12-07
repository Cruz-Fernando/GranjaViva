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

`EventBus` → `TimeManager` → `Partida` → `Gente` → `Clima` → `SaveManager`. Cada uno puede usar a los anteriores en su `_ready()`. `Clima` va antes de `SaveManager` a propósito: los dos escuchan `dia_empezado` y el guardado de la mañana tiene que llevar el clima nuevo. Un autoload nuevo que no guarde nada puede ir al final.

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
| `cambio_de_mapa_pedido(ruta, llegada)` | una puerta pide llevar a Diana a otro mapa, al `Marker2D` `Llegadas/<llegada>` |
| `accion_en_celda(celda: Vector2i, accion: StringName)` | Diana usa la herramienta (`&"usar"`) o interactúa (`&"interactuar"`) con la casilla de enfrente |
| `mensaje(texto: String)` | texto corto en el HUD, como "+3 Fríjol" |
| `conversacion_pedida(personaje, regalo: ItemData)` | Diana le habla a un vecino (con un regalo en la mano o `null`) |
| `cajon_envio_abierto` | Diana abrió el cajón de envío; la mochila se abre en modo cajón |
| `animal_llega(especie: StringName, datos: Dictionary)` | llega un animal a la finca, comprado o regalado. `especie` es `&"gallina"` o `&"vaca"`; `datos` puede traer `"raza"` (id de `data/breeds/`), `"nombre"`, `"edad_dias"` y `"dias_prenez"`. Partida lo mete en su instalación (ver [Animales](#animales)). Lucero llega así (ver abajo) |
| `clima_cambiado(hoy: String, manana: String)` | al amanecer y al cargar la partida. Cada uno es `"sol"`, `"nublado"` o `"lluvia"` (ver [Clima](#clima-sol-nublado-o-lluvia)) |
| `radio_pedida` | Diana prende una radio; se abre la ventana con la emisión del día (ver [Radio](#radio-comunitaria)) |
| `mapa_cargado(ruta: String)` | `main` ya armó el mapa nuevo (`ruta` es su escena). Para lo que depende de dónde está Diana, como la lluvia |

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

**Alimentos.** Un objeto con `energia`, `proteina` o `fibra` mayores que 0 sirve para el comedero (`item.es_alimento()`). Hoy: maíz y concentrado de postura.

**Animales (`ItemData.Tipo.ANIMAL`).** Se compran en la tienda (tienen `precio_compra` y `raza`) pero **nunca entran a la mochila**: `Partida.comprar(id, cantidad, precio)` cobra y emite `EventBus.animal_llega` por cada uno; devuelve `false` y no cobra si no hay sitio en su instalación (`Partida.cabe_animal(ficha, cuantos)`). `Partida.dar()` con un animal tampoco lo mete a la mochila: lo manda a su instalación. No se venden ni se envían en el cajón. Hoy: `gallina` (gallina criolla). La vaca **no** se vende: Lucero solo llega como regalo de la abuela.

### Mochila y barra

La mochila (`Partida.inventario`, clase `Inventario` en `sim/inventario.gd`) tiene **36 espacios**; los **12 primeros son la barra** de abajo. Lo igual se apila hasta 99 en un espacio y las herramientas van de a una. Al recibir algo, primero se completan las pilas que ya hay y después se usa el primer espacio libre.

| Miembro | Para qué |
| --- | --- |
| `Partida.dar(id, cuantos) -> int` | **la forma de darle algo a Diana.** Devuelve cuántos no cupieron y avisa "La mochila está llena" |
| `inventario.cabe(id, cuantos) -> bool` | pregúntalo antes de cosechar o recoger, para no perder nada |
| `inventario.cantidad(id) -> int` | total de un objeto sumando todos sus espacios |
| `inventario.quitar(id, cuantos) -> bool` | gasta si alcanza (empieza por el espacio de más a la izquierda) |
| `inventario.id_en(i)`, `cantidad_en(i)`, `esta_vacio(i)`, `buscar(id)` | leer espacio por espacio |
| `inventario.mover(desde, hasta)` | mueve, junta o intercambia (lo usa la mochila) |
| señal `inventario.cambio(id, cantidad)` | cambió el total de un objeto |
| señal `inventario.espacio_cambiado(indice)` | cambió un espacio (para redibujar) |
| `item_en_mano() -> ItemData` | lo que Diana tiene en la mano: lo sacado de la mochila o el de la ranura elegida. Puede ser `null` si la ranura está vacía |
| `ranura: int`, `elegir_ranura(i)`, `mover_ranura(paso)` | ranura elegida de la barra (0 a 11) |
| señal `ranura_cambiada(indice)` | cambió lo que hay en la mano (`-1` si se sacó algo de la mochila) |
| `sostener(id)`, `sostenido` | sacar un objeto de la mochila para llevarlo en la mano (para regalar) |
| `puede_fabricar(receta)`, `fabricar(receta) -> bool` | recetas de `data/recetas/` |

### Tierra y cultivos

`Partida.cultivos` (clase `CultivosSim`) guarda las casillas aradas de la finca. El nodo `Campo` las dibuja.

| Miembro | Para qué |
| --- | --- |
| `arar(celda)`, `desarar(celda)`, `regar(celda)`, `sembrar(celda, cultivo)` | devuelven `true` si hicieron algo |
| `esta_lista(celda)`, `cosechar(celda) -> CultivoData` | los que rebrotan (pasto, fresa) se quedan sembrados |
| `nuevo_dia(llovio)` | lo llama Partida al terminar el día: crece lo regado y la tierra se seca |
| señal `cambio(celda)` | para redibujar la casilla |

**Dónde se puede arar:** el `MapaFinca` revisa el custom data `arable` del tile en la capa `Suelo` (`es_suelo_firme(celda)`) y que no haya objetos, pisos ni cuerpos encima (`casilla_libre(celda)`). Un mapa nuevo con cultivos necesita ese custom data en su TileSet.

Cultivos de ahora: fríjol, maíz, pasto de corte, papa y fresa.

### Cajón de envío

Está en la finca, junto a la casa (`scenes/world/objetos/cajon_envio.tscn`). Lo de adentro lo guarda `Partida.cajon` (clase `CajonEnvio`). Cada noche se vende a `precio_venta` y el dinero se suma antes de guardar.

| Miembro | Para qué |
| --- | --- |
| `enviar_espacio(indice) -> bool` | pasa al cajón la pila de un espacio (no herramientas) |
| `sacar_del_cajon(id) -> bool` | la devuelve a la mochila si cabe |
| `vender_cajon() -> Dictionary` | `{"total": Dz, "vendido": {id: cantidad}}`. La llama el fin del día |
| `cajon.contenido()`, `cajon.total(Partida.precio_de)` | lo que hay y cuánto daría |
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
| `llenar_bebedero() -> bool`, `agua`, `bebedero_lleno()` | el bebedero (se llena con la regadera) |
| `instalacion: InstalacionData` | capacidades (`data/instalaciones/gallinero.tres`, `corral.tres`) y `alimento_sugerido` para el aviso |

| `animales.gallinero` | Para qué |
| --- | --- |
| `gallinas` | las mismas de `animales` |
| `huevos`, `recoger_huevo() -> bool`, `huevos_perdidos` | huevos por recoger. Los que no se recogen se pierden la noche siguiente |

| `animales.corral` | Para qué |
| --- | --- |
| `vaca() -> AnimalSim` | Lucero, o `null` si todavía no ha llegado |
| `leche: int`, `hay_leche()`, `calidad` | litros listos para ordeñar (los produjo anoche) y su calidad: `&"corriente"`, `&"buena"` o `&"excelente"` |
| `ordenar() -> int` | ordeñar (sin eñe en el código): devuelve los litros y deja el corral sin leche hasta mañana. Una vez al día (`ordenada_hoy`). Quien llama mira `inventario.cabe(objeto_leche(), litros)` antes y da la leche con `Partida.dar` |
| `objeto_leche() -> StringName` | el objeto que va a la mochila: `leche_corriente`, `leche_buena` o `leche_excelente` |
| `leche_perdida`, `noches_sin_ordenar`, `mastitis_anoche` | para avisar lo que pasó anoche por no ordeñar |

Cada animal es un `AnimalSim` (`id`, `nombre`, `especie`, `raza`, `edad_dias`, `salud`, `bienestar`, `nutricion` de 0 a 1, `enfermo`, `enfermedad` (`&""` o `&"mastitis"`), `comio_hoy`, `bebio_hoy`, `dias_prenez`, `registro`, `por_temporada`). `descripcion(raza)` dice cómo se ve en palabras (y cuánto le falta para el parto). Los animales no mueren: enferman y se curan con unos días de cuidado. La producción sigue el diseño: Potencial × Nutrición × Salud × Bienestar, con los números de la raza (`RazaData`, en `data/breeds/`), todos marcados "para validar con Diana".

**La leche de Lucero.** Cada noche come del pesebre (pasto de corte: energía, proteína y fibra) y bebe; la leche que da queda para ordeñar al día siguiente. La calidad sale de nutrición × salud × bienestar con los umbrales de `blanco_orejinegro.tres`. Si no se ordeña, en la noche se pierde, la salud baja un poco y hay riesgo de mastitis (20 % por cada noche seguida sin ordeñar, para validar con Diana). Con mastitis no da leche y se cura con cuidado.

**Registro por noche (libreta de campo).** Cada noche, después de `animales.nuevo_dia()`, Partida llama `animales.anotar_noche(fecha.dia_total())` y cada animal guarda en `registro` una entrada `{"dia", "produjo", "calidad", "comio", "bebio", "enfermo"}` (`calidad` es la de la leche de Lucero; vacía en las gallinas). Se guardan las últimas **28 noches** (`AnimalSim.NOCHES_REGISTRO`); lo más viejo se borra. Aparte, `por_temporada` suma lo producido en cada temporada desde el inicio (clave: índice de la temporada en texto, `"0"` es la primera), para la reunión del Acto 3. Las dos cosas entran en `guardar()`/`cargar()`; un animal de una partida vieja carga con el registro vacío.

| Miembro | Para qué |
| --- | --- |
| `animal.anotar_noche(dia, calidad = "")` | anota la noche (lo usa `AnimalesSim.anotar_noche`) |
| `animal.ultimas_noches(n) -> Array[Dictionary]` | las `n` más nuevas |
| `animal.condicion_corporal() -> float` | de 1 a 5 en pasos de 0,25. **Provisional:** `1 + 2,5 × nutrición` hasta que Diana dé el modelo |
| `animales.todos() -> Array[AnimalSim]` | Lucero primero y después las gallinas |
| `animales.instalacion_del_animal(animal)` | su gallinero o su corral |

**Preñez.** `dias_prenez` es -1 si no está preñada. Sube cada noche hasta `RazaData.dias_gestacion` (28 para la vaca: una temporada, como dice el diseño) y ahí se queda: el parto todavía no está en el juego.

**Contrato para que llegue Lucero** (lo emite la escena de la abuela, no los sistemas):

```gdscript
EventBus.animal_llega.emit(&"vaca", {"raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 10})
```

Lo que falte sale de la raza: sin `"raza"`, la primera de la especie; sin `"nombre"`, el primero libre de la lista de la raza (Lucero); sin `"dias_prenez"` (o con -1) llega sin preñez. `dias_prenez` se recorta a la duración de la gestación. Si el corral ya tiene vaca, no entra (`cabe(&"vaca")` es `false`).

En la finca, el nodo `Granja/Gallinas` dibuja las gallinas y los huevos; `Granja/Comedero` y `Granja/Bebedero` están al lado del gallinero. El corral es una escena aparte, `scenes/animals/corral_animales.tscn` (la vaca, el pesebre y el bebedero; la vaca solo aparece si está en el corral). Su origen es la esquina de arriba a la izquierda del corral por fuera de la cerca y ocupa 240 × 176 px (15 × 11 casillas). Los nodos `Comedero` y `Bebedero` tienen `instalacion` (`&"gallinero"` o `&"corral"`) para saber de quién son; el pesebre (`scenes/world/objetos/pesebre.tscn`) es el comedero del corral.

### Energía y finca

- `Partida.energia`: `actual`, `maximo`, `gastar(n) -> bool`, señal `cambio(actual, maximo)`.
- `Partida.finca` (clase `FincaSim`): lo talado, quitado, construido y desbloqueado en la finca.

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

La emisión (`RadioSim`, `sim/radio_sim.gd`) va en este orden: saludo, pronóstico de mañana, 2 o 3 precios, una noticia de la vereda y el cierre.

**Contrato de `data/radio/radio.json`** (lo escribe el chat de personajes):

```json
{"lineas": [{"id": "...", "tipo": "saludo|pronostico|precios|noticia|cierre", "texto": "...", "cond": {...}, "peso": 1}]}
```

- **Rotación:** se descartan las que no cumplen `cond` y, de las que quedan, se toma la que hace más tiempo no suena (las que nunca han sonado van primero); solo entre esas gana la más específica y después decide `peso`. Así una noticia nueva, que se abre con su `bandera`, sale el primer día y después todas van rotando: no se repite una línea hasta que hayan sonado las demás que cumplen. `RadioSim.escuchadas` (id → `dia_total` en que sonó) se guarda con los vecinos: la radio vive en `Gente.radio` y `Gente.guardar()` la lleva en `"radio"`; una partida vieja empieza sin nada escuchado.
- La emisión de un día se arma una sola vez (`Gente.radio.emision_del_dia(dia_total, ...)`) y se repite igual el resto del día, aunque cambie una bandera. Las condiciones son las de `Dialogos.cumple()` más `"clima_manana": "sol|nublado|lluvia"` (para el pronóstico). El contexto es `Gente.contexto_general()`: `temporada`, `clima`, `clima_manana`, `hora`, `dia_semana`, `banderas` (no hay `corazones` ni `lugar`).
- Marcas en los textos: `{producto}` y `{precio}` (en las de precios), `{dia}` (número del día) y `{temporada}` ("Primeras lluvias").
- Precios: `RadioSim.elegir_precios(items, azar)` toma de 2 a 3 productos (`ItemData.Tipo.PRODUCTO`) con su `precio_venta`, lo que paga el mercado; el precio llega como "15 Dz". Cada precio usa una línea de tipo `precios` sin repetir la frase si hay varias. No se usa `precio_compra` porque la frase no sabe si es para comprar o para vender.
- Si el archivo no existe, está mal escrito o le falta un tipo, ese tipo dice una frase de respaldo (`RadioSim.RESPALDO`, y para el pronóstico `RESPALDO_PRONOSTICO` según el clima de mañana). Nunca falla.
- Las pruebas cargan el JSON desde texto: `RadioSim.new().cargar_texto(texto)`.

## Libreta de campo

Pantalla `HUD/Libreta` (`scenes/ui/libreta.gd`): se abre con **L** (acción `libreta`) si no hay otra ventana abierta y pausa el árbol, como la tienda. Pestañas Animales, Cultivos, Vecinos y Notas de la abuela; Q/E o ←/→ cambian de pestaña, ↑/↓ eligen, L o Esc la cierran. Con la libreta abierta ninguna otra ventana recibe teclas. El arte es temporal (cajas de color dibujadas en código); el marco, las pestañas y los íconos los hace el artista según la [ficha](diseno/objetos/libreta_de_campo.md).

Las cuentas y los textos están en `LibretaSim` (`sim/libreta_sim.gd`, estático, con pruebas): `estado(animal, raza)` (`"bien"`, `"atencion"`, `"enferma"`), `atencion(animales, buscar_raza)`, `nivel_racion(hay, requerida)` y `texto_racion(instalacion, raza)` ("falta" por debajo del 90 % de lo que pide la raza, "sobra" por encima del 125 %, **para validar con Diana**), `texto_produccion`, `resumen(registro)`, `por_noche(animales, hoy, noches)` (huevos del gallinero por noche), `sembrado(cultivos)`, `vecinos_conocidos(relaciones, ids)` (le han hablado, tuvo una escena o recibió un regalo) y `decimal(valor)` ("2,6").

**Regalos descubiertos:** cada regalo aceptado queda en `Relacion.descubiertos` (id del objeto → categoría) y no se borra con la temporada, a diferencia de `regalos_temporada`. `Gente.relaciones.descubiertos(id)` los devuelve agrupados: `{"ama": [&"hierbabuena"], "gusta": [], "neutro": [], "disgusta": [], "odia": []}` (siempre las cinco, en orden de id). Se guardan con los vecinos; una partida vieja carga sin ninguno.

**Notas de la abuela:** `data/libreta/notas_abuela.json`, lo escriben los guionistas. Si no existe, la pestaña dice que las páginas están en blanco.

```json
{"notas": [{"id": "chorrita", "titulo": "La Chorrita", "texto": "...", "requiere_bandera": "chorritas_vistas"}]}
```

Sin `requiere_bandera` (o vacía) la nota se ve desde el principio. Salen en el orden del archivo.

**Falta:** el mapa de la huerta pinta cada casilla por su estado (seca, regada, lista) y no por fertilidad, porque el suelo vivo no existe todavía; el día en que llegó cada animal; los retratos de los animales; los favores abiertos de cada vecino.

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

Hoy se guarda: fecha y hora, el clima de hoy y el pronóstico, energía, dinero, la mochila espacio por espacio, la ranura, la tierra, los cambios de la finca, el cajón, los animales (gallinas, Lucero, comederos, bebederos, huevos y leche por recoger, y el registro de las últimas 28 noches de cada uno), los vecinos (cariño, confianza, ánimos, regalos de la temporada, regalos descubiertos, escenas vistas, últimas líneas, banderas, entre ellas el avance de la cerca del corral y `lucero_regalada`), las líneas de la radio que ya sonaron y lo recogido en los mapas (`Recolectable.registro`). No se guarda el mapa donde estaba Diana: al abrir el juego aparece frente a la casa.

## Historia: efectos de las escenas y bandera corral_arreglado

- **Efecto `da_animal`** en las escenas de `data/dialogos/<id>.json`: `{"especie": "vaca", "raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7}`. `Gente.aplicar_efectos` emite `EventBus.animal_llega(&"vaca", datos)` con todo lo demás en `datos` (`raza`, `nombre`, `dias_prenez`, `edad_dias`); los números enteros llegan como `int`. Lo usa la escena `ines_regala_lucero`. `herramientas/revisar_dialogos.py` revisa sus claves.
- **Efecto `da_objeto` con `cantidad`:** `{"da_objeto": "colino_platano", "cantidad": 2}` pone 2 en la mochila con `Partida.dar` y avisa "+2 Colino...". Sin `cantidad` da uno (`Gente.cantidad_de(efectos)`, que convierte el decimal del JSON y nunca da menos de 1). Si el objeto todavía no existe en `data/items/`, queda la bandera `tiene_<id>` como antes. `RelacionesSim.aplicar_efectos` devuelve `cantidad` en lo de "aparte" junto a `da_objeto`.
- **Efecto `carino_a`:** `{"carino_a": {"rosalba": 3, "efrain": -2}}` da (o quita) cariño en puntos a otros vecinos desde la escena de uno; respeta los topes de cariño y los ids que no existen se ignoran. `revisar_dialogos.py` revisa que los vecinos estén en `personajes.json`, que los puntos sean enteros y que `cantidad` vaya junto a `da_objeto`.
- **Bandera `corral_arreglado`** en `Gente.relaciones.banderas` (se guarda con los vecinos): queda puesta cuando Diana arregla los 4 tramos de la cerca del corral viejo, y en ese momento se emite `EventBus.mision_cumplida(&"cerca_corral")` una sola vez. Las reglas están en `CercaCorral` (`sim/cerca_corral.gd`): una bandera por tramo (`cerca_corral_tramo_1` a `_4`) y `lucero_regalada` cuando la abuela ya dio la vaca.

## Input Map

| Acción | Teclado | Ratón |
| --- | --- | --- |
| `mover_arriba`, `mover_abajo`, `mover_izquierda`, `mover_derecha` | WASD o flechas | |
| `usar_herramienta` | C o espacio | clic izquierdo |
| `interactuar` | E | clic derecho |
| `inventario` | I o Tab | |
| `pausa` | Esc | |
| `libreta` | L | |
| `ranura_1` … `ranura_12` | 1 a 0, - e = | |
| `barra_siguiente`, `barra_anterior` | | rueda |

Un objeto que responde a `interactuar` debe usar `Cercania` (en `scenes/world/objetos/cercania.gd`) para que solo responda el más cercano, y marcar el evento como atendido. El cajón de envío y los recolectables son buenos ejemplos.

## Pruebas

- Lógica pura (`sim/`): `cd granja-viva && godot --headless -s addons/gut/gut_cmdln.gd`
- Pruebas que juegan solas: `bash herramientas/pruebas_juego/correr.sh` (incluye `prueba_cajon`, `prueba_guardado`, `prueba_lluvia` y `prueba_radio`).
