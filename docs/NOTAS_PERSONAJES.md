# Notas del agente de personajes

Rama `feat/personajes`, sacada de `main` en a3bee21. Worktree en `../GranjaViva-feat-personajes`.

## Ojo: los encargos estaban desactualizados

Los encargos de los tres agentes hablan de carpetas en inglés (`scenes/characters/`, `scripts/maps/`, `scripts/systems/`) y de cosas que hay que crear desde cero. Pero el proyecto ya va por la Fase 1 y casi todo eso existe en `main`. Si los otros agentes siguen su encargo al pie de la letra, van a quedar dos versiones de lo mismo. Lo que ya hay:

| Pedido en los encargos | Dónde está ya |
| --- | --- |
| Diana: 4 direcciones, quieta/caminar, cámara con límites | `scenes/player/jugador.tscn` y `jugador.gd`; los límites los pone `scenes/main.gd` según el `Suelo` del mapa |
| Escena base de NPC | `scenes/personajes/vecino.tscn` (13 vecinos, fichas en `data/personajes/personajes.json`) |
| Diálogo por líneas con retrato | `scenes/ui/dialogo.gd` + `sim/dialogos.gd` + `data/dialogos/*.json` |
| Horario de NPC según la hora | `data/personajes/horarios.json` + `sim/horarios.gd` + `scenes/personajes/gente_en_mapa.gd` |
| TimeManager | `autoload/time_manager.gd` (ya existe, con la señal `hora_cambiada`) |
| Inventario, cultivos, energía, dinero | `autoload/partida.gd` y `sim/` |
| Granja, Pueblo Chitaga, transiciones | `scenes/world/` (9 zonas, 8 interiores, 34 conexiones probadas) |
| Acciones de teclado | Ya están en `project.godot`, en español: `interactuar` (E), `usar_herramienta` (clic y C), `inventario`, `pausa`, `mover_*` |

## Lo que hice en esta rama

1. **Zona de interacción de Diana** (`ZonaInteraccion`, un Area2D delante de los pies que gira con ella).
   - Señal `Jugador.interaccion(objetivo: Node2D)`: se emite con E cuando hay algo del grupo `"interactuable"` enfrente (lo más cercano).
   - Señal `Jugador.herramienta_usada(celda: Vector2i)`: se emite al usar la herramienta.
   - Lo que ya existía (`EventBus.accion_en_celda`) sigue igual, así que nada de la finca cambia.
   - Los vecinos ya están en el grupo. Sirve sobre todo para los animales que caminan, que no viven en una casilla fija.
2. **Diálogos propios para los otros 10 vecinos** (`data/dialogos/`): saludos según la hora y el cariño, charlas sacadas de su ficha, regalos, cumpleaños y resentido. Las escenas quedan para después.
3. Pruebas: `tests/test_jugador_interaccion.gd` (8) y una nueva en `test_dialogos.gd`. Pasan las 127 GUT y las 6 que juegan solas.

## Lo que necesito de los otros agentes

### SISTEMAS (es el único que toca `project.godot` y los Autoloads)

- **Espacio para la herramienta:** el encargo pedía "clic o espacio" y hoy `usar_herramienta` es clic y C. Si quieren el espacio, hay que agregarlo a `usar_herramienta` en `project.godot`. No hace falta crear acciones nuevas `interact`/`use_tool`: ya están `interactuar` y `usar_herramienta`.
- **No crear otro TimeManager.** Los horarios de los vecinos ya leen `TimeManager.minuto_del_dia`, `TimeManager.fecha` y la señal `hora_cambiada(minuto)`. Si se cambia algún nombre, se rompen `autoload/gente.gd` y `gente_en_mapa.gd`.
- **Clima:** `Gente.contexto()` tiene `"clima": "sol"` fijo. Cuando exista el WeatherManager, necesito una forma de leer el clima de hoy (`"sol"` o `"lluvia"`). Varios diálogos ya tienen la condición `"clima": "lluvia"`.
- **Guardado:** el SaveManager tiene que guardar `Gente.relaciones` (cariño, confianza, ánimos, banderas, escenas vistas, últimas líneas).

### MAPAS

- **No hace falta `PlayerSpawn`.** Diana llega a los Marker2D de `Llegadas/<nombre>` de cada mapa (lo lee `scenes/main.gd`). Un mapa nuevo necesita al menos `Llegadas/Inicio` o la llegada que usen sus puertas.
- Cada mapa necesita un `TileMapLayer` llamado `Suelo`: de ahí salen los límites de la cámara.
- Los vecinos se paran en los Marker2D que nombra el campo `"punto"` de `data/personajes/horarios.json`. Si se mueve o renombra uno de esos marcadores, hay que avisarme.
- `herramientas/generar_mapas.py` regenera vereda, pueblo, río, zonas e interiores: lo que se edite a mano en Godot en esos mapas se borra al correrlo.

## Pendientes que vi

- Camila y Aurelio no tienen saludo propio a algunas horas (Aurelio de madrugada y de noche; Camila a las 6 y en la tarde con menos de 4 corazones). En esos casos el juego usa un saludo genérico. No es un error, pero se puede completar.
- La zona de interacción mide 16x16 y no llega a un vecino que esté detrás de un mostrador. Él sigue hablando igual con su propio `Alcance`; solo la señal `interaccion` no lo ve.
