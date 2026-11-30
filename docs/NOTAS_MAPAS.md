# Notas del agente de mapas

Rama `tienda-y-gallinero`, sacada de `main` después del merge de los subagentes (da0d6b1). Se trabajó en el clon principal, no en un worktree.

## El encargo estaba desactualizado

El encargo de mapas pedía crear desde cero la granja, Pueblo Chitaga, las transiciones, el dato `arable` y un `PlayerSpawn`. Todo eso ya existía en `main` (ver también `docs/NOTAS_PERSONAJES.md`):

| Pedido | Dónde está ya |
| --- | --- |
| Granja con TileMapLayer, casa, caminos, agua y colisión | `scenes/world/finca.tscn` (64x42) |
| Dato `arable` en el TileSet | `finca_temporal.tres`, lo lee `mapa_finca.gd` |
| Pueblo Chitaga y transiciones | `scenes/world/pueblo.tscn` y 34 conexiones probadas |
| `PlayerSpawn` | No hace falta: Diana llega a `Llegadas/<nombre>` |

Con el usuario se acordó hacer lo que de verdad faltaba: **la tienda de Don Aurelio**, **el gallinero y el corral** y **un letrero con el mapa del mundo**.

## Lo que hice

1. **Tienda de Don Aurelio.** `sim/tienda_sim.gd` (precios por cariño), `Partida.comprar()` / `Partida.vender()`, `ItemData.precio_compra`, `scenes/ui/tienda.gd`, la cuarta respuesta "Quiero comprar y vender" en `Gente.respuestas_de_diana(id)` y la señal `EventBus.tienda_pedida`.
2. **Gallinero, corral y letrero en la finca**, en el nodo `Granja`, más `Puntos/corral` y `Puntos/gallinero_puerta`.
3. **Mapa del mundo:** `scenes/ui/mapa_mundo.gd`, `data/mapa_mundo.json`, la señal `EventBus.mapa_pedido` y `tests/test_mapa_mundo.gd`.
4. Pruebas: 133 GUT (15 nuevas) y 8 que juegan solas (`prueba_tienda` y `prueba_letrero` nuevas).

## Lo que necesito de los otros agentes

### SISTEMAS (rama `feat/sistemas`)

La tienda tocó archivos de sistemas porque el usuario la pidió aquí. Las dos ramas se fusionan sin conflictos de texto (probado con `git merge-tree`), pero al juntarlas hay que revisar esto:

- **Mochila llena.** Con la mochila de 36 espacios, `Inventario.agregar()` devuelve lo que no cupo. `Partida.comprar()` cobra y después agrega, así que con la mochila llena Diana pagaría por semillas que no recibe. Hay que revisar `inventario.cabe(id, cantidad)` antes de `gastar_dinero()` y, en `scenes/ui/tienda.gd`, apagar el botón de comprar si no cabe.
- **Semillas nuevas.** `semilla_papa` y `semilla_fresa` necesitan `precio_compra` en su `.tres` para aparecer en la tienda. Una prueba de `test_tienda_sim.gd` revisa que el `precio_compra` sea mayor que el `precio_venta` (que no se gane plata revendiendo).
- **HUD.** `scenes/ui/hud.tscn` tiene dos nodos nuevos, `Tienda` y `MapaMundo`, después de `Dialogo`. Si la rama de sistemas rehízo el HUD, hay que conservarlos.
- **Guardado.** El SaveManager no tiene nada nuevo que guardar de la tienda (el dinero y la mochila ya están en Partida).

### PERSONAJES (rama `feat/personajes`)

- **Aurelio** ya usa sus líneas de tipo `tienda` de `data/dialogos/aurelio.json`: la ventana muestra la que toca según el cariño. Las que dependen de banderas (`regateo_gano`, `vende_corriente`, `fiado_vencido`...) no salen todavía porque no hay regateo, calidades ni fiado.
- Si otro vecino va a tener tienda (Rosalba en la panadería), basta con agregarlo a `Gente.TIENDAS` con el lugar de `horarios.json` donde atiende.
- El letrero del mapa usa `Cercania` como los recolectables. Cuando entre la `ZonaInteraccion`, se puede meter el letrero al grupo `"interactuable"`.
- No moví ni renombré ningún Marker2D de los que usan los horarios. En la finca hay un nodo `Puntos` nuevo con `corral` y `gallinero_puerta`.

## Al fusionar con `feat/sistemas` (revisado con 2dee8e4)

Mientras yo trabajaba, sistemas agregó el cajón de envío, el guardado y `Partida.dar()`, `se_vende()` y `precio_de()`. `git merge-tree` marca 4 conflictos, todos de agregar en el mismo sitio; se resuelven conservando los dos lados:

| Archivo | Qué choca | Cómo resolverlo |
| --- | --- | --- |
| `scenes/world/finca.tscn` | Su `CajonEnvio` (296, 160) y mi nodo `Granja`, los dos después de `CasaAbuela` | Dejar los dos nodos y los dos `ext_resource` (revisar que no se repitan los id) |
| `autoload/partida.gd` | Funciones nuevas de los dos al mismo tiempo | Dejar las dos. Después, `comprar()` debería usar `dar()` o `cabe()` para no cobrar lo que no cabe |
| `tests/test_partida.gd` | Pruebas nuevas al final del archivo | Dejar las dos |
| `docs/PENDIENTES.md` | Los dos cambiamos la lista de próximos pasos | Juntar a mano |

**Para decidir:** el cajón de envío y la tienda venden lo mismo, con dos precios distintos (`Partida.precio_de()` y los de `TiendaSim`). El diseño dice que se vende en la tienda del pueblo (precio fijo) y en el mercado de los domingos. Hay que escoger si quedan los dos o solo uno.
