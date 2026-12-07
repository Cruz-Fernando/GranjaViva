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
| `cria_nacida(especie, madre: String, cria: String)` | al amanecer, si anoche nació una cría en la finca (el parto de Lucero: Aurora). Gente pone la bandera `primer_parto` |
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

**Alimentos.** Un objeto con `energia`, `proteina` o `fibra` mayores que 0 sirve para el comedero (`item.es_alimento()`). Hoy: maíz (la mazorca), maíz desgranado y concentrado de postura. La receta `desgranar_maiz` vuelve 1 mazorca en 3 de maíz desgranado (venta 12, los mismos nutrientes), para que alimentar con maíz propio salga más barato que el concentrado.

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

Está en la finca, junto a la casa (`scenes/world/objetos/cajon_envio.tscn`). Lo de adentro lo guarda `Partida.cajon` (clase `CajonEnvio`). Cada noche la chiva de Yeison se lo lleva y paga **el 80 % de `precio_venta`** (`Partida.precio_cajon(id)`); el dinero se suma antes de guardar. Ese 80 % está en `data/economia/economia.tres` (`EconomiaData.pago_cajon`). La tienda de Aurelio paga entre el 90 y el 110 % según el cariño (`TiendaSim.PAGO_MINIMO` y `PAGO_MAXIMO`): siempre más que el cajón.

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
| `llenar_bebedero() -> bool`, `agua`, `bebedero_lleno()` | el bebedero (se llena con la regadera) |
| `instalacion: InstalacionData` | capacidades (`data/instalaciones/gallinero.tres`, `corral.tres`) y `alimento_sugerido` para el aviso |
| `mejoras: Array[StringName]`, `tiene(id)`, `acepta_mejora(ficha)`, `poner_mejora(ficha) -> bool` | las mejoras puestas (una de cada una; no se quitan en la Fase 1) |
| `capacidad_comedero()`, `bebedero_automatico()`, `noches_huevos()`, `bienestar_extra()` | los efectos sumados de las mejoras. Usa `capacidad_comedero()` en vez de `instalacion.capacidad_comedero` |

**Mejoras de animales** (`MejoraData`, `data/mejora_data.gd`; un `.tres` por mejora en `data/mejoras/`, con el nombre del id; `MejoraData.por_id(id)`). Cada una viene en un objeto con `ItemData.mejora` que va a la mochila y se pone con E en el comedero o el bebedero (`MejoraData.se_pone_en`: `&"comedero"`, `&"bebedero"` o vacío para cualquiera de los dos); se gasta al ponerla. Lo hace `Comedero.poner_mejora_en_mano(lugar, donde)`, que usa también el bebedero. Todo para validar con Diana:

| Mejora (id) | Dónde | Cómo se consigue | Efecto |
| --- | --- | --- | --- |
| Nidal (`nidal`) | gallinero | receta: 3 leña + 4 fibra, desde `primera_gallina` | los huevos aguantan 2 noches; +0,02 de bienestar cada noche bien cuidada; E en un huevo recoge todos los que quepan |
| Comedero de tolva (`comedero_tolva`) | gallinero, en el comedero | Aurelio, 300 Dz, desde `primera_gallina` | el comedero pasa de 5 a 20 |
| Kit de flotador (`kit_flotador`) | gallinero o corral, en el bebedero | Aurelio, 400 Dz | cada noche el bebedero se llena antes de que beban |

Se guardan con la instalación (`"mejoras"`); el gallinero guarda además `"huevos_por_noche"` (los de anoche primero). Una partida vieja carga sin mejoras y con todos los huevos de anoche. `GallineroSim.recoger_huevos(cuantos) -> int` recoge varios de una vez, primero los más viejos.

**Lo que pide una bandera.** `RecetaData.requiere_bandera` y `ItemData.requiere_bandera` (texto; vacío: siempre). La mochila solo muestra la receta y la tienda solo vende el objeto si la bandera está en `Gente.relaciones.banderas` (`receta.disponible(banderas)`, `item.disponible(banderas)`).

**Cuajada** (`docs/diseno/objetos/cuajada.md`): se aprende con la escena `ruperta_cuajada`, que pone la bandera `receta_cuajada`. Desde ahí la mochila muestra tres recetas (`data/recetas/cuajada_leche_*.tres`: 3 leche buena, 4 corriente o 3 excelente, cada una con 1 cuajo → 1 cuajada) y Aurelio vende el cuajo (`cuajo`, compra 5, venta 1). La cuajada (`cuajada`) se vende a 95.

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

Cada animal es un `AnimalSim` (`id`, `nombre`, `especie`, `raza`, `edad_dias`, `salud`, `bienestar`, `nutricion` de 0 a 1, `enfermo`, `enfermedad` (`&""` o `&"mastitis"`), `comio_hoy`, `bebio_hoy`, `dias_prenez`). `descripcion(raza)` dice cómo se ve en palabras (y cuánto le falta para el parto). Los animales no mueren: enferman y se curan con unos días de cuidado. La producción sigue el diseño: Potencial × Nutrición × Salud × Bienestar, con los números de la raza (`RazaData`, en `data/breeds/`), todos marcados "para validar con Diana".

**La leche de Lucero.** Cada noche come del pesebre (pasto de corte: energía, proteína y fibra) y bebe; la leche que da queda para ordeñar al día siguiente. La calidad sale de nutrición × salud × bienestar con los umbrales de `blanco_orejinegro.tres`. Si no se ordeña, en la noche se pierde, la salud baja un poco y hay riesgo de mastitis (20 % por cada noche seguida sin ordeñar, para validar con Diana). Con mastitis no da leche y se cura con cuidado.

**Preñez y parto.** `dias_prenez` es -1 si no está preñada. Sube cada noche hasta `RazaData.dias_gestacion` (28 para la vaca: una temporada, como dice el diseño); esa noche pare (`AnimalesSim.parir`, señal `AnimalesSim.nacio(cria, madre)`) y vuelve a -1. Nace la ternera **Aurora** (el primer nombre de `RazaData.nombres_crias`) con 0 días, `madre` = id de Lucero y `tomo_calostro = false`. Al amanecer Partida avisa en el HUD y emite `EventBus.cria_nacida`.

- **El corral tiene sitio para las dos:** las crías nacidas en la finca (`AnimalSim.madre` no vacío) no ocupan el puesto de una adulta (`InstalacionSim.espacio_libre()`), así que sigue sin caber otra vaca. `corral.vaca()` es la adulta y `corral.crias()` las crías.
- **Calostro el primer día:** la leche del día siguiente al parto es calostro (`corral.calostro`, `hay_calostro()`). `ordenar()` no lo da a la mochila; E en Lucero llama `corral.dar_calostro()` y Aurora lo toma (cuenta como el ordeño del día). Si nadie se lo da, esa noche Aurora amanece débil (`RazaData.salud_baja_sin_calostro` 0,75 y `bienestar_baja_sin_calostro` 0,3: enferma y se cura con cuidado) y `cria_sin_calostro_anoche` queda en `true` para avisar.
- **Lactancia:** durante `RazaData.dias_lactancia` (56) la cría no come del pesebre ni bebe del bebedero (`InstalacionSim.come_del_comedero()`): le va bien si a la madre le alcanzó la comida. Se toma `leche_para_cria` (1 litro) de lo que da Lucero cada noche. No da leche hasta `edad_produccion_dias`.
- Todos esos números están en `blanco_orejinegro.tres`, **para validar con Diana**. Se guardan `madre` y `tomo_calostro` en cada animal y `calostro` en el corral; las partidas viejas cargan sin crías, y una Lucero que se había quedado en el tope pare la noche siguiente.
- En el mapa, `corral_animales.gd` dibuja a Aurora con la escena de la vaca a escala (`escala_cria`), al lado de la madre, hasta que el artista haga la ternera. Con E dice cómo está.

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
| `Partida.economia: EconomiaData` | `pago_cajon`, `energia_por_lance`, `peces_por_pozo` |

Se guarda en `"partida"` → `"pozos"`; una partida vieja carga con los pozos llenos.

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

**Lo que se ve:** `scenes/world/lluvia.tscn` (va en `main.tscn`, antes del HUD) pone gotas (`CPUParticles2D`) y una luz más gris con lluvia, y un poco más apagada con nublado. Solo al aire libre: no llueve en `casa_abuela.tscn`, `cueva.tscn` ni en `scenes/world/interiores/` (`Lluvia.es_al_aire_libre(ruta)`). Es temporal y está aislada para que el artista la cambie sin tocar nada más; se entera del clima por `clima_cambiado` y del mapa por `mapa_cargado`. Una escena nueva en `scenes/world/` que no sea un mapa (como esta) hay que agregarla a las listas `NO_SON_*` de `tests/test_conexiones.gd`, `tests/test_mapa_mundo.gd` y `prueba_puertas.gd`.

## Radio comunitaria

Hay una radio en la mesa de la casa de la finca (`casa_abuela.tscn`, `Muebles/Radio`) y otra en la cabina de la casa comunal (`interiores/casa_comunal.tscn`, `Muebles/Radio`, con `mostrar_sprite = false` porque la cabina ya se ve). La escena es `scenes/world/objetos/radio.tscn` (sprite temporal `assets/sprites/temporal/radio.png`, 16x16): con E emite `EventBus.radio_pedida` y la ventana `HUD/Radio` (`scenes/ui/radio.gd`) transmite línea por línea, letra por letra y con una pausa entre líneas. E adelanta; al final E o Esc la apagan. Mientras suena el juego está en pausa. La emisión es la misma todo el día (el azar se siembra con la fecha).

La emisión (`RadioSim`, `sim/radio_sim.gd`) va en este orden: saludo, pronóstico de mañana, 2 o 3 precios, una noticia de la vereda y el cierre.

**Contrato de `data/radio/radio.json`** (lo escribe el chat de personajes):

```json
{"lineas": [{"id": "...", "tipo": "saludo|pronostico|precios|noticia|cierre", "texto": "...", "cond": {...}, "peso": 1}]}
```

- Se elige como en los diálogos: se descartan las que no cumplen `cond`, gana la más específica y entre empatadas decide `peso`. Las condiciones son las de `Dialogos.cumple()` más `"clima_manana": "sol|nublado|lluvia"` (para el pronóstico). El contexto es `Gente.contexto_general()`: `temporada`, `clima`, `clima_manana`, `hora`, `dia_semana`, `banderas` (no hay `corazones` ni `lugar`).
- Marcas en los textos: `{producto}` y `{precio}` (en las de precios), `{dia}` (número del día) y `{temporada}` ("Primeras lluvias").
- Precios: `RadioSim.elegir_precios(items, azar)` toma de 2 a 3 productos (`ItemData.Tipo.PRODUCTO`) con su `precio_venta`, lo que paga el mercado; el precio llega como "15 Dz". Cada precio usa una línea de tipo `precios` sin repetir la frase si hay varias. No se usa `precio_compra` porque la frase no sabe si es para comprar o para vender.
- Si el archivo no existe, está mal escrito o le falta un tipo, ese tipo dice una frase de respaldo (`RadioSim.RESPALDO`, y para el pronóstico `RESPALDO_PRONOSTICO` según el clima de mañana). Nunca falla.
- Las pruebas cargan el JSON desde texto: `RadioSim.new().cargar_texto(texto)`.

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

Hoy se guarda: fecha y hora, el clima de hoy y el pronóstico, energía, dinero, la mochila espacio por espacio, la ranura, la tierra, los cambios de la finca, el cajón, los peces sacados hoy de cada pozo, los animales (gallinas, Lucero, comederos, bebederos, huevos y leche por recoger), los vecinos (cariño, confianza, ánimos, regalos de la temporada, escenas vistas, últimas líneas, banderas, entre ellas el avance de la cerca del corral y `lucero_regalada`) y lo recogido en los mapas (`Recolectable.registro`). No se guarda el mapa donde estaba Diana: al abrir el juego aparece frente a la casa.

## Historia: efecto da_animal y banderas corral_arreglado y primera_gallina

- **Efecto `da_animal`** en las escenas de `data/dialogos/<id>.json`: `{"especie": "vaca", "raza": "blanco_orejinegro", "nombre": "Lucero", "dias_prenez": 7}`. `Gente.aplicar_efectos` emite `EventBus.animal_llega(&"vaca", datos)` con todo lo demás en `datos` (`raza`, `nombre`, `dias_prenez`, `edad_dias`); los números enteros llegan como `int`. Lo usa la escena `ines_regala_lucero`. `herramientas/revisar_dialogos.py` revisa sus claves.
- **Bandera `corral_arreglado`** en `Gente.relaciones.banderas` (se guarda con los vecinos): queda puesta cuando Diana arregla los 4 tramos de la cerca del corral viejo, y en ese momento se emite `EventBus.mision_cumplida(&"cerca_corral")` una sola vez. Las reglas están en `CercaCorral` (`sim/cerca_corral.gd`): una bandera por tramo (`cerca_corral_tramo_1` a `_4`) y `lucero_regalada` cuando la abuela ya dio la vaca.
- **Bandera `primer_parto`** (`Gente.BANDERA_PRIMER_PARTO`): queda puesta el amanecer después del primer parto en la finca (Lucero pare a Aurora). Sirve para la escena o las líneas del primer hito del Acto 1.
- **Bandera `primera_gallina`** en `Gente.relaciones.banderas` (constante `Gente.BANDERA_PRIMERA_GALLINA`): queda puesta cuando llega la primera gallina al gallinero (comprada o regalada; Gente escucha `EventBus.animal_llega` después de Partida). `Gente.anotar_animales(Partida.animales)` la pone si el gallinero tiene alguna; el SaveManager la llama al cargar, así una partida vieja con gallinas también la tiene. La usan diálogos de Lucía, Fernando, Marleny, Julián y Efraín, y una noticia de la radio. Al mismo tiempo se pone `gallinas_llegaron` (`Gente.BANDERA_GALLINAS_LLEGARON`), el nombre que usan diálogos de Rosalba, Yeison, Saldaña y Aurelio, hasta que se unifiquen.

## Input Map

| Acción | Teclado | Ratón |
| --- | --- | --- |
| `mover_arriba`, `mover_abajo`, `mover_izquierda`, `mover_derecha` | WASD o flechas | |
| `usar_herramienta` | C o espacio | clic izquierdo |
| `interactuar` | E | clic derecho |
| `inventario` | I o Tab | |
| `pausa` | Esc | |
| `ranura_1` … `ranura_12` | 1 a 0, - e = | |
| `barra_siguiente`, `barra_anterior` | | rueda |

Un objeto que responde a `interactuar` debe usar `Cercania` (en `scenes/world/objetos/cercania.gd`) para que solo responda el más cercano, y marcar el evento como atendido. El cajón de envío y los recolectables son buenos ejemplos.

## Pruebas

- Lógica pura (`sim/`): `cd granja-viva && godot --headless -s addons/gut/gut_cmdln.gd`
- Pruebas que juegan solas: `bash herramientas/pruebas_juego/correr.sh` (incluye `prueba_cajon`, `prueba_guardado`, `prueba_lluvia`, `prueba_pesca` y `prueba_radio`).
