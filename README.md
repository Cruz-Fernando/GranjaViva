# GranjaViva

Simulador de granja y vida en 2D, en pixel art, ambientado en la vereda Los Chorros, en los Andes colombianos. Diana Valentina, estudiante de zootecnia, recupera la finca de su abuela Inés cuidando cultivos y animales con criterios reales de zootecnia (nutrición, salud, genética y bienestar), y ayuda a la vereda a recuperar el agua de sus tres cascadas.

Inspirado en el género de Stardew Valley, con mundo, personajes e historia propios. Es un proyecto personal para aprender desarrollo de videojuegos.

![Maqueta de GranjaViva](docs/arte/maqueta-v2.png)

## Estado

**Fase 0 · Preparación.** Meta: el personaje se mueve por la finca y entra a la casa.

## Cómo abrirlo

1. Instalar Godot 4.7 o superior (`sudo pacman -S godot`).
2. Instalar Git LFS antes de clonar (`sudo pacman -S git-lfs` y `git lfs install`), porque las imágenes y el audio van por LFS.
3. Abrir Godot, elegir *Importar* y seleccionar `granja-viva/project.godot`.
4. F5 para jugar.

## Estructura

```
docs/            documento de diseño, arte de concepto e ideas pendientes
granja-viva/     proyecto de Godot
  autoload/      servicios globales (TimeManager, WeatherManager, EventBus, SaveManager)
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
| Usar herramienta | C | clic izquierdo |
| Interactuar | E | clic derecho |
| Inventario | I o Tab | |
| Pausa | Esc | |

## Documentación

- [Documento de diseño](docs/diseno.md)
- [Historia y mundo](docs/historia.md)
- [Ideas pendientes](docs/PENDIENTES.md)
