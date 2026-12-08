# Entregas de arte de la ronda 3

Más color, más profundidad y más vida, sin perder el aire andino y sin copiar nada de
otros juegos. Todo sale de código (Python + Pillow, con semilla fija); para regenerar:

```
python3 herramientas/arte_temporal.py      # todo el arte (llama a arte_objetos y arte_vida)
python3 herramientas/arte_personajes.py    # vecinos
python3 herramientas/sonidos.py            # sonidos
python3 herramientas/generar_mapas.py      # mapas del mundo (sombras, viento, pasto variado)
python3 herramientas/vida_escenas.py       # escenas hechas a mano (finca, HUD, sombras...)
cd granja-viva && godot --headless --import && godot --headless -s ../herramientas/importar_arte_temporal.gd
```

Antes y después: `docs/arte/capturas/antes_*.png` y `despues_*.png` (finca de día y al
atardecer, pueblo y bosque de niebla). Salen de `herramientas/capturas/capturar.py`, sin
abrir ventana: no muestran shaders, partículas ni el HUD.

La guía ([GUIA_ESTILO.md](GUIA_ESTILO.md)) tiene la paleta nueva, la "curva viva", la
luz del día, el mundo vivo y todas las hojas.

## Lo que cambió en todo el juego

| Qué | Cómo | Conectado |
| --- | --- | --- |
| Paleta más viva | Curva `vivo()` en `Lienzo.p` (más contraste y saturación; verdes con temperatura, tierra cálida, agua turquesa). Se regeneraron todas las hojas con los mismos tamaños y regiones | Sí (mismos archivos) |
| Sombras suaves | `temporal/sombras/*.png` en nodos `Sombra` | Sí: Diana, vecinos, gallinas, Lucero, cajón, compostera, casa de la abuela y objetos del mundo. El gallinero no (ya trae sombra dibujada) |
| Copas tupidas y contornos tenidos | `copa_frondosa()`, `contorno_tenido()` | Sí |
| Pasto variado | Fila 9 del atlas `finca_temporal.png` (8 variantes), 13 % del pasto | Sí: finca y mapas del mundo |
| Luz de amanecer y atardecer más cálida | `COLORES` de `luz_del_dia.gd` | Sí |
| Viento, agua que brilla | `scenes/efectos/vida/*.gdshader` y sus `.tres` | Sí: campo, arbustos, silvestres, árboles, `Suelo`/`Objetos` de la finca y del mundo |
| Humo de la chimenea | `CPUParticles2D` `Humo` | Sí: `casa_abuela_exterior.tscn` |
| Mariposas, copetones, pericos, luciérnagas | `Ambiente` de la finca | Sí, solo en la finca. Sin colisión |

## Archivos nuevos

| Archivo | Tamaño | Cuadros | Dónde va | Conectado |
| --- | --- | --- | --- | --- |
| `assets/sprites/temporal/sombras/persona.png`, `gallina.png`, `vaca.png`, `objeto.png`, `edificio.png` | 12x5, 10x4, 26x6, 16x5, 32x8 | 1 | Nodo `Sombra` | Sí |
| `assets/sprites/temporal/ambiente/copeton.png` | 50x9 | 5 de 10x9 (quieto, picotea, salta, vuela A, vuela B) | `copetones.tscn` | Sí |
| `assets/sprites/temporal/ambiente/periquito.png` | 16x6 | 2 de 8x6 | `bandada_pericos.tscn` | Sí |
| `assets/sprites/temporal/ambiente/luciernaga.png` | 10x5 | 2 de 5x5 | `luciernagas.tscn` | Sí |
| `assets/sprites/temporal/diana.png` (ahora más ancha) | 96x72 | 6 x 3 de 16x24: caminar (0-3, con brazos), respira (4), parpadeo (5) | `diana_frames.tres` | Sí. Los retratos siguen usando `Rect2(0, 0, 16, 24)` |
| `assets/sprites/temporal/personajes/<id>.png` (más anchas) | 96x72 | Igual que Diana | `vecino_respira.gd` | Sí |
| `assets/sprites/temporal/diana_herida.png` | 224x32 | 7 de 32x32: 0-2 herida, 3-6 desmayo | `diana_frames.tres`: `herida`, `desmayo` y con `_abajo`, `_arriba`, `_lado` (sin bucle; desmayo se queda tendida) | Animaciones listas; las pide el código de vida al fusionar |
| `assets/sprites/ui/corazones.png` | 64x16 | 4 de 16x16: lleno, vacío, curándose, golpe | `scenes/ui/corazones.gd` (main) | Lo toma solo al fusionar (`HOJA`) |
| `assets/sprites/enemigos/abeja.png` | 16x8 | 2 de 8x8 (alas arriba, abajo) | `data/enemigos/abeja.tres` (main) | Al fusionar |
| `assets/sprites/enemigos/avispa.png` | 16x8 | 2 de 8x8 | `data/enemigos/avispa.tres` | Al fusionar |
| `assets/sprites/enemigos/panal.png` | 16x16 | 1, cuelga de una rama en la fila 0 | `scenes/enemigos/panal.gd` | Al fusionar |
| `assets/sprites/enemigos/avispero.png` | 16x16 | 1 | `scenes/enemigos/panal.gd` | Al fusionar |
| `assets/sprites/enemigos/culebra.png` | 128x16 | 4 de 32x16, todos de arrastrarse | `culebra.tres` (`cuadros = 4`, `cuadros_caminar = 4`) | Al fusionar |
| `assets/sprites/enemigos/rata.png` | 64x16 | 4 de 16x16: 0-1 corre, 2-3 quieta olfateando | `rata.tres` (`cuadros_caminar = 2`) | Al fusionar |
| `assets/sprites/enemigos/zorro.png` | 128x32 | 4 de 32x32: 0-1 trota, 2-3 quieto moviendo la cola | `zorro.tres` (`cuadros_caminar = 2`) | Al fusionar |
| `assets/sprites/ui/hud_marco.png` | 20x20 | Nueve partes, márgenes 6 / 8 arriba | Reloj de `hud.tscn` | Sí |
| `assets/sprites/ui/hud_ranura.png`, `hud_ranura_elegida.png` | 24x24 | Nueve partes, márgenes 5 | `barra.gd` | Sí |
| `assets/sprites/ui/hud_energia_fondo.png`, `hud_energia_relleno.png` | 10x16, 10x8 | Nueve partes (3; 2 y 1 arriba) | `Energia` de `hud.tscn` | Sí |
| `assets/sprites/temporal/ternera.png` (Aurora) | 320x32 | 10 de 32x32, en el mismo orden que `vaca.png` (quieta, paso, come pasto, paso, cola, come mascando, echada, echada rumiando, pesebre, pesebre mascando). Blanco orejinegro, cría sin cuernos, más chica, patas abajo | `corral_animales.gd` (con `hframes = 10`, como Lucero) | No: lo conecta el coordinador |
| `assets/sprites/temporal/retratos/aurora.png` | 16x16 | 1 | `LibretaSim.retrato_animal` | No: lo conecta el coordinador |

### Íconos nuevos en `iconos.png` (fila 4, que estaba libre)

| Ícono | Columna, fila | Región |
| --- | --- | --- |
| Ahumador | (5, 4) | `Rect2(80, 64, 16, 16)` |
| Miel (frasco con tapa de tela) | (6, 4) | `Rect2(96, 64, 16, 16)` |

Queda libre la (7, 4). Ningún `.tres` apunta todavía a estos dos: hay que poner la región
en los ítems al fusionar.

### Sonidos nuevos (`assets/audio/`, de `sonidos.py`)

| Sonido | Para qué | Conectado |
| --- | --- | --- |
| `golpe_diana` | A Diana le pegan | Al fusionar |
| `zumbido` | Cerca de un enjambre; **en bucle** (0,5 s, `edit/loop_mode=2` en su `.import`) | Al fusionar |
| `picadura` | Pica una abeja o avispa | Al fusionar |
| `culebra`, `rata`, `zorro` | Siseo, chillido y ladrido | Al fusionar |
| `desmayo` | Se acaban los corazones | Al fusionar |
| `curar_corazon` | Se llena un corazón | Al fusionar |
| `humo` | Usar el ahumador | Al fusionar |

### Escenas y scripts nuevos

| Archivo | Qué hace |
| --- | --- |
| `scenes/efectos/vida/viento.gdshader`, `viento_mata.tres`, `viento_arbol.tres`, `viento_ceiba.tres` | Matas y cultivos se mecen; copas que respiran |
| `scenes/efectos/vida/suelo_vivo.gdshader`, `suelo_vivo.tres` | Agua que brilla; maleza y pasto alto que se mecen |
| `scenes/efectos/vida/hereda_material.gd` | Las matas que crea `campo.gd` usan el material del padre |
| `scenes/world/objetos/copetones.gd/.tscn`, `bandada.gd`, `bandada_pericos.tscn`, `luciernagas.tscn` | Bichos de ambiente, sin colisión, cada uno a su hora |
| `scenes/personajes/vecino_respira.gd` | Los vecinos respiran y parpadean (script del `Sprite2D`, no toca `vecino.gd`) |
| `herramientas/arte_vida.py` | El arte nuevo de esta ronda |
| `herramientas/vida_escenas.py` | Cambios de texto idempotentes en las escenas hechas a mano |
| `herramientas/capturas/` | Capturas sin ventana |

## Archivos compartidos que se tocaron (ojo al fusionar)

- `scenes/world/finca.tscn`: pasto variado en `Suelo`, material `suelo_vivo` en `Suelo` y
  `Objetos`, y el nodo `Ambiente` antes de `Terrenos`. Lo rehace `vida_escenas.py`.
- `scenes/world/campo.tscn` (material y script en `Plantas`), `objetos/arbol.tscn`,
  `objetos/casa_abuela_exterior.tscn` (sombra y `Humo`), `cajon_envio.tscn`,
  `compostera.tscn`, `animals/gallina.tscn`, `animals/vaca.tscn`, `player/jugador.tscn`,
  `personajes/vecino.tscn`: un nodo `Sombra` de primer hijo y, donde toca, `material` o
  `script`.
- Mapas de `generar_mapas.py` (pueblo, vereda, río, nacimiento, páramo, bosque de niebla,
  cueva) y `objetos/mundo/*.tscn`: si hay conflicto, regenerar con el script.
- `scenes/world/luz_del_dia.gd`: solo la tabla `COLORES`.
- `scenes/efectos/efectos.gd`: solo los colores de las partículas.
- `scenes/ui/hud.tscn`: los tres `StyleBoxFlat` pasaron a `StyleBoxTexture` (ids nuevos
  `StyleBoxTexture_marco`, `_fondo_energia`, `_relleno_energia`). `scenes/ui/barra.gd`:
  `_estilo_dibujado()`.
- `assets/sprites/temporal/diana_frames.tres` (regenerado), `iconos.png` y todas las
  hojas regeneradas con la paleta nueva (mismos tamaños y regiones, salvo `diana.png` y
  `personajes/*.png`, que ganaron columnas a la derecha).
- `herramientas/importar_arte_temporal.gd`, `arte_temporal.py`, `arte_mundo.py`,
  `arte_objetos.py`, `arte_personajes.py`, `sonidos.py`, `generar_mapas.py`.
- El gallinero no se movió: el nidal de `gallinas.gd` (`posicion_nidal`) sigue igual.
