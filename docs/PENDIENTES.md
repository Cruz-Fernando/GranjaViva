# Ideas pendientes

Aquí van las ideas que surgen pero no son de la fase actual. Nada pasa al MVP si no está en la lista de la Fase 1 del [documento de diseño](diseno.md#hoja-de-ruta).

Formato: `- [fase sugerida] idea · fecha`

## Próximos pasos (en este orden)

Lo que sigue para terminar el MVP (Fase 1). Cada paso cierra algo jugable.

1. **Tienda de Don Aurelio.** El mostrador ya existe en `interiores/tienda_aurelio.tscn` y cada objeto tiene `precio_venta`. Falta: con E en el mostrador, una ventana para vender cosechas y comprar semillas, con el precio según el cariño con Aurelio (ver `docs/personajes/relaciones.md`, "Por cariño"). Cierra el ciclo sembrar → vender → comprar.
2. **Animales: gallinas y la vaca Lucero.** El corazón del juego (`docs/diseno.md`, "Sistema de zootecnia"): nutrición, salud y bienestar diarios en `sim/`, producción de huevos y leche, gallinero y corral en la finca. La historia dice que la abuela regala a Lucero preñada.
3. **Guardado (SaveManager).** Guardar al dormir: Partida (energía, dinero, inventario, cultivos, finca), TimeManager, Gente (relaciones y banderas) y lo recogido en los mapas.
4. **Clima y radio comunitaria.** WeatherManager con lluvia que riega sola (`CultivosSim.nuevo_dia` ya recibe `llovio`) y la radio de la casa comunal con el pronóstico y los precios.
5. **Plátano y libreta de campo.** El cuarto cultivo del MVP y la libreta con las fichas de los animales.
6. **Vecinos:** ver los corazones (libreta de relaciones), encargos (`favor_pide`) y los diálogos de los otros 10 vecinos.
7. **Tablero de la Junta** con los proyectos que abren zonas (puente colgante → bosque, reserva → páramo).

## Preguntas abiertas del diseño

- [ ] ¿Los animales pueden morir, o solo enfermar y recuperarse? (recomendado: que no mueran en el MVP)
- [ ] ¿Se incluye sacrificio para carne o solo huevos, leche y miel?
- [ ] ¿Juego en español con traducción al inglés más adelante?
- [ ] ¿Un personaje del pueblo inspirado en Diana?

## Pendiente de la Fase 1

- [ ] Tienda de Don Aurelio para vender y comprar semillas (los precios ya están en `data/items/`)
- [ ] Plátano (perenne, 32x48, cosecha cada 7 días)
- [ ] Regadera con capacidad que se llena en la quebrada
- [ ] Suelo vivo: fertilidad que baja al repetir cultivo y sube con fríjol o compost
- [ ] Clima: lluvia que riega sola (CultivosSim.nuevo_dia ya recibe `llovio`)
- [ ] Temporadas por cultivo (por ahora todo crece en cualquier temporada)
- [ ] Animación de Diana usando herramientas y sonidos
- [ ] Guardado (SaveManager): Partida y TimeManager tienen todo lo que hay que guardar

## Para los otros chats (mapas y personajes)

- La finca sale al **borde este** por `SalidaVereda`, que lleva a `res://scenes/world/vereda.tscn` al punto `Llegadas/DesdeFinca`. Para volver, la vereda necesita una puerta hacia `res://scenes/world/finca.tscn` con punto de llegada `DesdeVereda`. Mientras la vereda no exista, el camino avisa que todavía no lleva a ninguna parte.
- **Dinero:** `Partida.dinero`, `Partida.ganar_dinero(n)`, `Partida.gastar_dinero(n)` (devuelve false si no alcanza) y la señal `Partida.dinero_cambiado`. El HUD ya lo muestra.
- **Objetos y recetas nuevos:** basta con crear el `.tres` en `data/items/` o `data/recetas/`; Partida los carga solos.
- **Precios de venta:** cada `ItemData` tiene `precio_venta`.

## Pendiente de los personajes

- [ ] Diálogos de los otros 10 vecinos (`data/dialogos/<id>.json`)
- [ ] Mapas para la casa de Efraín, la de Ruperta y su quesera, la escuela, la cooperativa y los huertos
- [ ] Ver los corazones de cada vecino (una libreta de relaciones)
- [ ] Encargos (`favor_pide`), chisme, celos y romance: los datos ya están, falta el código
- [ ] Que los vecinos caminen entre sus puntos en vez de aparecer

## Ideas

