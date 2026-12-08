# Vida y enemigos

**Estado:** en código (arte temporal). **Fase:** 1. **Decidido por el usuario el 07/12/2026:** 5 corazones, curación sola, desmayo con cobro de la Dra. Camila y defensa "mezcla".

## Para qué sirve

Que la finca y el monte tengan un poco de peligro sin volver el juego de pelea. Diana no mata a nadie: a los insectos los esquiva, se mete al agua o los calma con humo; a las plagas (ratas, zorro) les pega con una herramienta para que se vayan, y vuelven otro día. Lo peor que pasa es un desmayo: Diana amanece en la cama de la abuela, con media energía y 50 Dz menos.

## Los corazones

| Qué | Número | Dónde se cambia |
| --- | --- | --- |
| Corazones | 5 | `data/vida/vida.tres` (`VidaData`) |
| Lo que quita cada golpe | 1 | `danio` en la ficha de cada bicho |
| Invulnerable después de un golpe | 0,8 s (parpadea) | `segundos_invulnerable` |
| Primer corazón que vuelve | a los 15 s sin golpes | `segundos_primera_cura` |
| Los siguientes | uno cada 1,3 s mientras no la golpeen | `segundos_entre_curas` |
| Retroceso al recibir un golpe | 10 px en 0,12 s | `retroceso`, `segundos_retroceso` |

Un golpe reinicia la cuenta: vuelven a hacer falta 15 s. Al dormir o desmayarse amanece con los 5. Los corazones no se guardan (siempre amanecen llenos).

## El desmayo

Con 0 corazones Diana cae al suelo (1,2 s), pasa a la mañana siguiente como si hubiera dormido y aparece junto a la cama de la abuela (`casa_abuela.tscn`, `Llegadas/Cama`).

- Energía: la mitad (`fraccion_energia_desmayo` 0,5), aunque haya trasnochado.
- Le paga 50 Dz a la Dra. Camila (`cobro_desmayo`). Si tiene menos, paga lo que tenga; nunca queda en negativo.
- No pierde nada de la mochila.
- Queda la bandera `diana_se_desmayo` y la abuela Inés amanece con el ánimo `preocupada` (1 punto, `animo_ines_desmayo`).
- El HUD lo explica: "Diana se desmayó. La Dra. Camila la atendió: 50 Dz. Amaneció en la cama de la abuela."

## Los bichos

Cada uno tiene su ficha en `data/enemigos/<id>.tres` (`EnemigoData`). Diana camina a 80 px/s.

| Bicho | Dónde | Cómo se defiende Diana | Velocidad | Persigue hasta |
| --- | --- | --- | --- | --- |
| Abejas (enjambre de 5) | panales en árboles del monte de la finca y del bosque de niebla | correr lejos, meterse al agua, humo | 52 | 110 px o 25 s |
| Avispas (enjambre de 4) | avisperos en árboles | igual, pero son más bravas | 64 | 150 px o 35 s |
| Culebra | zonas de pasto alto en el monte de la finca y del bosque | esquivarla; un golpe de hacha o de machete la espanta por hoy | 8 (30 al tirarse) | se tira 1,5 s |
| Ratas (2) | gallinero, de noche | un golpe de azadón, hacha o pico | 45 | 3 s |
| Zorro | gallinero, de noche | dos golpes de azadón, hacha o pico | 55 | 4 s |

Todos quitan 1 corazón por picadura o mordisco y esperan 1 a 1,5 s antes del siguiente.

### Panales y avisperos

- Empiezan 2 panales y 1 avispero en la finca (árboles 97, 84 y 22) y 2 panales y 1 avispero en el bosque de niebla. Están en `data/enemigos/enemigos.tres` (`EnemigosData`).
- **Avisperos en los aleros:** uno bajo el alero de cada casa de balcón del pueblo (`CasaBalcon1`, esquina izquierda, y `CasaBalcon3`, esquina derecha, lejos de las puertas) y uno en la casa de Mateo en la vereda (`avisperos_aleros`). Se portan como los de los árboles: se alborotan si Diana se queda cerca y se calman con humo; las casas no se tumban, así que se quedan.
- El enjambre sale si Diana le da un hachazo al árbol, lo tala o se queda cerca: 6 s a menos de 36 px del panal; el avispero, 3 s a menos de 44 px. Antes de salir el panal tiembla.
- Se va si Diana se aleja lo suficiente, si se cansa de perseguirla o si ella llega al agua (las casillas con el custom data `agua` no se pueden pisar, así que cuenta pararse en la orilla: su casilla o una vecina). Después el panal descansa 10 s.
- **Ahumador** (receta: 3 leña + 2 fibra de fique; la enseña Efraín con la bandera `receta_ahumador`): usado a menos de unos 40 px del panal, lo deja tranquilo 120 minutos de juego (unos 90 s reales) y espanta al enjambre que esté afuera. Gasta 2 de energía.
- Talar el árbol con el panal calmado da **3 frascos de miel** (`miel`, 70 Dz). El avispero no da nada.
- **Miel sin talar:** con el panal calmado, E con el ahumador en la mano saca **1 frasco** y el panal se queda; se puede repetir cada **3 días** por panal (`miel_sin_talar` y `dias_entre_miel` en `enemigos.tres`, para validar con Diana).
- Los hachazos que no tumban el árbol a veces sueltan hojas de la copa (40 %, solo se ve).
- Cada amanecer hay 15 % de que llegue un enjambre nuevo a un árbol del monte (lista `arboles_monte`), hasta 4 panales por mapa.

### La noche en el gallinero

- **La puerta del gallinero** se abre y se cierra con E (mirándola de frente). Cerrada pone la bandera `gallinero_cerrado` y las gallinas se quedan adentro; abierta salen a picotear al frente. Si no se abre en todo el día, esa noche cada gallina pierde 0,05 de bienestar (`bienestar_baja_encerradas` en `data/instalaciones/gallinero.tres`, para validar con Diana). Se guarda.
- A las 6:00 p. m. se sortea la noche. Ratas: 8 %, o 35 % si el comedero del gallinero tiene comida a esa hora. Zorro: 5 % con la puerta abierta a esa hora y 0 % con la puerta cerrada. Si llegó el zorro pero Diana cierra la puerta antes de dormir, ronda y no les hace nada.
- Si Diana está en la finca de noche, los ve en el gallinero (las ratas junto al comedero, el zorro rondando la puerta).
- Si nadie los ahuyenta, en la noche las ratas se comen 2 del comedero (antes de que coman las gallinas) y el zorro baja 0,15 el bienestar de cada gallina. Ninguna gallina muere. Al amanecer un aviso cuenta lo que pasó.
- Al amanecer se van.

## Para el artista

Archivos con estos nombres exactos (el código ya los busca; mientras no estén usa los `_temp` de `assets/sprites/temporal/`, que salen de `herramientas/arte_ronda3_temp.py`):

| Archivo | Cuadros |
| --- | --- |
| `assets/sprites/ui/corazones.png` | 16x16 en fila: lleno, vacío, curándose, golpe |
| `assets/sprites/enemigos/abeja.png` | 8x8, 2 cuadros de aleteo |
| `assets/sprites/enemigos/avispa.png` | 8x8, 2 cuadros de aleteo |
| `assets/sprites/enemigos/panal.png` | 16x16, 1 cuadro |
| `assets/sprites/enemigos/avispero.png` | 16x16, 1 cuadro |
| `assets/sprites/enemigos/culebra.png` | 32x16, 4 cuadros (se arrastra) |
| `assets/sprites/enemigos/rata.png` | 16x16, 4 cuadros: 2 de caminar, 2 de comer |
| `assets/sprites/enemigos/zorro.png` | 32x32, 4 cuadros: 2 de caminar, quieto, alerta |
| `diana_frames.tres` | animaciones `herida` y `desmayo` (con `_abajo/_arriba/_lado` o sin lado) |

Íconos del ahumador y la miel: `assets/sprites/temporal/iconos_ronda3_temp.png` (fila de 16x16: ahumador, miel), aparte de `iconos.png`.

## Para el guionista

- Bandera `diana_se_desmayo` y ánimo `preocupada` de Inés el día después.
- Bandera `receta_ahumador` (la escena `efrain_ahumador`): abre la receta del ahumador.
- La miel de monte se le vende a Aurelio.

## Para validar

- Con Diana: la velocidad y el aguante de cada bicho, el 15 % de enjambres nuevos, la probabilidad de ratas y zorro, cuánto comen las ratas y cuánto asusta el zorro.
- Si la culebra debería ser venenosa (hoy solo quita 1 corazón).
- La miel sin talar (1 frasco cada 3 días por panal) frente a talar (3 de una vez): ¿cuánto y cada cuánto?
- El agua: hoy basta con pararse en la orilla; ¿hace falta un vado o un charco que se pueda pisar?
- **Machete** (Aurelio, 250 Dz): espanta a la culebra de un golpe, como el hacha, y además limpia la maleza de a tres casillas y tumba el plátano de un machetazo.
- Falta: los sonidos (`golpe_diana`, `zumbido`, `picadura`, `culebra`, `rata`, `zorro`, `desmayo`, `humo`).
