# GranjaViva

Simulador de granja y vida en 2D, en pixel art, ambientado en la vereda Los Chorros, en los Andes colombianos. Diana Valentina, estudiante de zootecnia, recupera la finca de su abuela Inés cuidando cultivos y animales con criterios reales de zootecnia (nutrición, salud, genética y bienestar), y ayuda a la vereda a recuperar el agua de sus tres cascadas.

Inspirado en el género de Stardew Valley, con mundo, personajes e historia propios. Es un proyecto personal para aprender desarrollo de videojuegos.

![Maqueta de GranjaViva](docs/arte/maqueta-v2.png)

## Estado

**Fase 0 · Preparación: cumplida.** Diana camina por la finca, entra a la casa de la abuela y duerme para pasar al día siguiente. Los gráficos son temporales.

**Fase 1 · MVP: en curso.** Diana ara en cualquier parte de la finca, riega y cosecha fríjol, maíz, pasto de corte, papa y fresa; vende en el cajón de envío; tala árboles, rompe piedras y arranca maleza para ganar terreno; fabrica y construye cercas, portones y caminos de piedra; y puede comprar dos terrenos vecinos. Se puede recorrer el mundo entero del mapa de la historia: la vereda, el pueblo, el río, el nacimiento de la quebrada, el páramo, el bosque de niebla y la Cueva de los Guácharos, y los 13 vecinos están en su sitio según la hora: se les habla, se les regala y la abuela, la doctora Camila y Don Aurelio tienen sus escenas. Don Aurelio compra cosechas y vende semillas y gallinas. Las gallinas ponen huevos y, después de arreglar la cerca del corral, la abuela regala a Lucero, la vaca que se ordeña. Cada día amanece con sol, nublado o lluvia según la temporada, y la lluvia riega los cultivos; la radio de la casa y la de la casa comunal dan el pronóstico de mañana, los precios y las noticias de la vereda. La libreta de campo (L) muestra cómo está cada animal con su registro de las últimas noches, la huerta, los corazones de los vecinos con los regalos que ya les gustaron y las notas de la abuela. En el campo se ve si la tierra está rica o cansada, la regadera muestra en la barra cuánta agua le queda y el nidal, la tolva y el flotador cambian el dibujo del gallinero. La partida se guarda sola cada mañana, con los animales y el clima. Falta: el plátano.

## Cómo abrirlo

1. Instalar Godot 4.7 o superior (`sudo pacman -S godot`).
2. Instalar Git LFS antes de clonar (`sudo pacman -S git-lfs` y `git lfs install`), porque las imágenes y el audio van por LFS.
3. Abrir Godot, elegir *Importar* y seleccionar `granja-viva/project.godot`.
4. F5 para jugar.

## Estructura

```
docs/            documento de diseño, arte de concepto e ideas pendientes
granja-viva/     proyecto de Godot
  autoload/      servicios globales (EventBus, TimeManager, Partida, Gente, Clima, SaveManager)
  sim/           simulación pura: AnimalSim, Genetics, CropSim, Market
  data/          razas, cultivos y objetos como Resources (.tres)
  scenes/        mundo, jugador, animales e interfaz
  assets/        sprites, tiles y audio
  tests/         pruebas GUT de la simulación
```

## Controles

| Acción | Teclado | Ratón |
| --- | --- | --- |
| Moverse | WASD o flechas | |
| Usar lo que está en la mano (arar, regar, sembrar, talar, picar, construir) | C o espacio | clic izquierdo |
| Interactuar (cosechar, arrancar maleza, abrir portones, comprar terrenos, dormir, abrir el cajón de envío) | E | clic derecho |
| Elegir objeto de la barra (5 ranuras) | 1 a 5 | rueda o clic en la ranura |
| Mochila: 36 espacios (los 5 primeros, aparte arriba, son la barra) y fabricar | I o Tab | botón de la bolsa junto a la barra; arrastrar o clic para mover, clic derecho para llevar en la mano |
| Tienda: comprar y vender | Q/E: pestaña, flechas: elegir y cantidad, T: todo, Enter: aceptar, Esc: salir | clic en la lista, −/+ (se pueden dejar pulsados), Todo y el botón grande |
| Ver los controles | H o F1 | |
| Cajón de envío: dejar lo que se vende esa noche | E junto al cajón | clic en un espacio |
| Hablar con un vecino / regalarle lo que llevas en la mano | E | clic derecho |
| Elegir una opción en una conversación | 1 a 4 | clic |
| Libreta de campo: animales, cultivos, vecinos y notas | L (Q/E: pestaña, ↑↓: elegir, L o Esc: cerrar) | clic en las pestañas y las filas, rueda para bajar |
| Pausa | Esc | |

## Guardado

La partida se guarda sola cada mañana, al despertar, en `user://save.json` (en Linux, `~/.local/share/godot/app_userdata/GranjaViva/save.json`), y se carga al abrir el juego. Para empezar de cero: `godot --path granja-viva -- --nueva-partida`, o borrar ese archivo.

## Pruebas

La lógica del juego (calendario, y después genética, nutrición y cultivos) se prueba con [GUT](https://github.com/bitwes/Gut) sin abrir el juego:

```
cd granja-viva
godot --headless -s addons/gut/gut_cmdln.gd
```

También se pueden correr desde el panel de GUT dentro del editor.

Además hay pruebas que juegan solas (Diana camina, ara, habla con los vecinos y cruza todas las puertas):

```
bash herramientas/pruebas_juego/correr.sh
```

## Documentación

- [Documento de diseño](docs/diseno.md)
- [Historia y mundo](docs/historia.md)
- [Próximos pasos e ideas pendientes](docs/PENDIENTES.md)
