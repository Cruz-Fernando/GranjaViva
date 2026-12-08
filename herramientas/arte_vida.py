#!/usr/bin/env python3
"""Arte de la ronda 3 de GranjaViva: lo que le da vida y sabor al mundo.

Genera en assets/sprites/ (ver docs/arte/ENTREGAS_RONDA3.md):
  - temporal/sombras/*.png       sombras suaves para personas, animales, objetos y edificios
  - temporal/ambiente/*.png      copetón, periquito y luciérnaga
  - enemigos/*.png               abeja, avispa, panal, avispero, culebra, rata y zorro
  - ui/corazones.png             los corazones de Diana (lleno, vacío, curándose, golpe)
  - ui/hud_*.png                 marco del reloj, ranuras de la barra y barra de energía

Lo corre arte_temporal.py al final (después de arte_objetos.py), así un solo
comando regenera todo el arte.

Uso (desde la raíz del repo):
    python3 herramientas/arte_vida.py
Después: cd granja-viva && godot --headless --import
"""

from arte_temporal import (
    SALIDA, Lienzo, SOMBRA_SUELO, CONTORNO, AMARILLO, PICO, MADERA, MADERA_OSC, MADERA_CLA,
    TIERRA_CLA, PASTO_CLA, BLANCO, BLANCO_SOMBRA,
)
from arte_mundo import tira
from arte_temporal import elipse, linea, ROJO, dibujar_texto

ENEMIGOS = SALIDA / "sprites" / "enemigos"
UI = SALIDA / "sprites" / "ui"

SPRITES = SALIDA / "sprites" / "temporal"


# ---------------------------------------------------------------- sombras
SOMBRAS = {
    # nombre: (ancho, alto)
    "persona": (12, 5),
    "gallina": (10, 4),
    "vaca": (26, 6),
    "objeto": (16, 5),
    "edificio": (32, 8),
}


def sombra_suave(ancho, alto):
    """Elipse de sombra con el centro más oscuro y el borde más suave. Va debajo
    de los pies, con el centro en el medio de la imagen."""
    lz = Lienzo(ancho, alto)
    cx, cy = (ancho - 1) / 2, (alto - 1) / 2
    rx, ry = ancho / 2, alto / 2
    for y in range(alto):
        for x in range(ancho):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d <= 0.45:
                lz.p(x, y, SOMBRA_SUELO[:3] + (115,))
            elif d <= 1.0:
                lz.p(x, y, SOMBRA_SUELO[:3] + (70,))
    return lz


# ---------------------------------------------------------------- bichos de ambiente
COPETON_GRIS = (150, 146, 140)
COPETON_RAYA = (52, 44, 40)
COPETON_CANELA = (196, 118, 58)
COPETON_ALA = (126, 88, 56)
COPETON_PECHO = (226, 218, 200)

# Copetón de lado mirando a la derecha, 10x9. '.' vacío.
#  G gris de la cabeza, R rayas negras, C collar canela, A ala café, a ala clara,
#  P pecho claro, B pico, O ojo, L patas
POSES_COPETON = {
    "quieto": """
....RR....
...RGR....
..RGGGRO..
..RGGGGBB.
...CCCC...
..AAaPPP..
.AAaaPPP..
..AAAPP...
....L.L...
""",
    "picotea": """
..........
...RR.....
..RGGR....
..AGGGRO..
.AACCGGB..
.AaaaPPPB.
..AaaPPP..
...AAPP...
....L.L...
""",
    "salta": """
...RR.....
..RGR.....
.RGGGRO...
.RGGGGBB..
..CCCC....
.AAaPPP...
AAaaPPP...
.AAAPP....
..L..L....
""",
    "vuela_a": """
..aa......
..Aaa..RR.
...AAaRGGO
....ACGGBB
...AAPPP..
..AAPPP...
..........
..........
..........
""",
    "vuela_b": """
..........
.......RR.
...AAACGGO
..AaaaCGBB
.Aaa.PPP..
.aa.......
..........
..........
..........
""",
}
COLORES_COPETON = {
    "G": COPETON_GRIS, "R": COPETON_RAYA, "C": COPETON_CANELA, "A": COPETON_ALA,
    "a": MADERA_CLA, "P": COPETON_PECHO, "B": (60, 52, 46), "O": (20, 16, 16), "L": PICO,
}


def copeton():
    """Copetón, el pajarito de la cordillera (gorrito gris con rayas negras y su
    copete, collar canela). Tira de 5 cuadros de 10x9: quieto, picotea, salta,
    vuela con las alas arriba y vuela con las alas abajo. Mira a la derecha."""
    from arte_temporal import dibujar_texto
    cuadros = []
    for nombre in ("quieto", "picotea", "salta", "vuela_a", "vuela_b"):
        lz = Lienzo(10, 9)
        dibujar_texto(lz, 0, 0, POSES_COPETON[nombre], COLORES_COPETON)
        cuadros.append(lz)
    return tira(cuadros)


PERICO = (72, 168, 72)
PERICO_OSC = (40, 120, 64)
PERICO_CLA = (150, 206, 88)


def periquito():
    """Periquito de una bandada que cruza el cielo, 8x6, visto desde abajo y
    lejos: 2 cuadros (alas arriba, alas abajo). Verde con la cola larga y el
    pico claro. Va hacia la derecha."""
    formas = (
        ((0, 0), (1, 0), (1, 1), (2, 1), (2, 2), (3, 2), (4, 2), (5, 2), (6, 2), (7, 3), (3, 3), (4, 3), (5, 3), (1, 3), (0, 3)),
        ((3, 2), (4, 2), (5, 2), (6, 2), (7, 3), (1, 3), (2, 3), (3, 3), (4, 3), (5, 3), (0, 3), (2, 4), (1, 5), (3, 4)),
    )
    cuadros = []
    for forma in formas:
        lz = Lienzo(8, 6)
        for i, (x, y) in enumerate(forma):
            lz.p(x, y, PERICO_CLA if y <= 1 else (PERICO if y < 3 else PERICO_OSC))
        lz.p(7, 3, PICO)
        lz.p(6, 2, PERICO_CLA)
        cuadros.append(lz)
    return tira(cuadros)


def luciernaga():
    """Luciérnaga de 5x5, 2 cuadros: prendida (luz amarilla con halo) y bajita.
    En el juego se pinta con modulate mayor que 1 para que brille de noche."""
    cuadros = []
    for prendida in (True, False):
        lz = Lienzo(5, 5)
        if prendida:
            for x, y in ((2, 1), (1, 2), (3, 2), (2, 3)):
                lz.p(x, y, (220, 236, 110, 120))
            lz.p(2, 2, (250, 255, 170))
        else:
            lz.p(2, 2, (170, 190, 80, 200))
        cuadros.append(lz)
    return tira(cuadros)


# ---------------------------------------------------------------- enemigos
# Todos miran a la derecha (el juego los voltea) y pisan la última fila de su cuadro.
NEGRO_BICHO = (40, 32, 30)
ABEJA_AMARILLA = (240, 184, 52)
AVISPA_AMARILLA = (250, 214, 40)
ALA = (226, 240, 250, 190)


BICHOS_VOLADORES = {
    # Abeja: redondita, de rayas anchas. Avispa: flaca, con cintura y aguijón.
    "abeja": ("""
...AA...
..AAA...
.YKYKKK.
KYKYKKOK
.YKYKKK.
..KKKK..
""", """
........
........
.YKYKKK.
KYKYKKOK
.YKYKKK.
..AAKK..
..AA....
"""),
    "avispa": ("""
....AA..
...AAA..
.YKY.KK.
KYKYKKOK
.YKY.KK.
..K.....
""", """
........
........
.YKY.KK.
KYKYKKOK
.YKY.KK.
..KAA...
...AA...
"""),
}


def bicho_volador(nombre, amarillo):
    """Abeja o avispa de 8x8 mirando a la derecha, 2 cuadros: alas arriba y abajo."""
    paleta = {"K": NEGRO_BICHO, "Y": amarillo, "A": ALA, "O": (120, 86, 60)}
    cuadros = []
    for dibujo in BICHOS_VOLADORES[nombre]:
        lz = Lienzo(8, 8)
        dibujar_texto(lz, 0, 1, dibujo, paleta)
        cuadros.append(lz)
    return tira(cuadros)


CERA = (214, 170, 80)
CERA_OSC = (166, 118, 50)
CERA_CLA = (244, 210, 120)
PAPEL = (190, 180, 160)
PAPEL_OSC = (140, 128, 112)
PAPEL_CLA = (222, 214, 196)


def colmena(base, osc, cla, celdas):
    """Panal (de cera, con celditas) o avispero (de papel, a franjas), 16x16, que
    cuelga de una rama por arriba."""
    lz = Lienzo(16, 16)
    linea(lz, 0, 1, 15, 2, MADERA_OSC)
    linea(lz, 0, 0, 15, 1, MADERA)
    lz.rect(7, 2, 8, 3, osc)
    elipse(lz, 7.5, 9.0, 5.6, 6.2, base, osc, cla)
    if celdas:
        # Celditas hexagonales insinuadas y miel que escurre
        for x, y in ((5, 7), (8, 7), (6, 10), (9, 10), (4, 10), (7, 13)):
            lz.p(x, y, CERA_OSC)
            lz.p(x + 1, y, CERA_OSC)
            lz.p(x, y - 1, CERA_CLA)
        lz.p(10, 14, (236, 160, 40))
        lz.p(10, 15, (236, 160, 40))
    else:
        for y in (6, 9, 12):
            for x in range(3, 13):
                if lz.get(x, y)[3]:
                    lz.p(x, y, osc)
        # La boca abajo
        lz.rect(7, 13, 8, 14, NEGRO_BICHO)
    lz.contorno()
    return lz


CULEBRA = (96, 138, 58)
CULEBRA_OSC = (58, 92, 44)
CULEBRA_VIENTRE = (208, 198, 120)
CULEBRA_MANCHA = (52, 60, 36)


def culebra():
    """Culebra cazadora, 32x16, 4 cuadros: se arrastra en ondas (la onda corre de
    la cabeza a la cola) con la lengüita afuera en dos de ellos."""
    import math
    cuadros = []
    for c in range(4):
        lz = Lienzo(32, 16)
        fase = c * math.pi / 2
        puntos = []
        for x in range(3, 27):
            amplitud = 1.8 * (x - 3) / 24 + 0.6
            y = 12.5 + math.sin(x * 0.42 + fase) * amplitud
            puntos.append((x, y))
        for i, (x, y) in enumerate(puntos):
            grueso = 1 if i < 5 else 2
            yi = int(round(y))
            for dy in range(-grueso + 1, 1):
                lz.p(x, yi + dy, CULEBRA)
            lz.p(x, yi + 1, CULEBRA_VIENTRE if grueso == 2 else CULEBRA_OSC)
            if grueso == 2:
                lz.p(x, yi - 1, CULEBRA_OSC if i % 4 else CULEBRA_MANCHA)
                if i % 4 == 0:
                    lz.p(x, yi, CULEBRA_MANCHA)
        # Cabeza levantada al frente
        hy = int(round(puntos[-1][1]))
        lz.rect(26, hy - 3, 29, hy, CULEBRA)
        lz.rect(26, hy - 4, 28, hy - 4, CULEBRA_OSC)
        lz.p(28, hy - 2, NEGRO_BICHO)
        lz.p(29, hy, CULEBRA_VIENTRE)
        lz.contorno()
        if c % 2 == 0:
            # La lengüita bífida, por fuera del contorno
            lz.p(31, hy - 1, ROJO)
        cuadros.append(lz)
    return tira(cuadros)


RATA = (126, 112, 104)
RATA_OSC = (90, 78, 74)
RATA_CLA = (166, 152, 142)
RATA_ROSADO = (226, 150, 150)


def rata():
    """Rata de monte, 16x16, 4 cuadros: 0-1 corre (patas abiertas y juntas, la
    cola ondea), 2-3 quieta olfateando (el hocico sube y baja)."""
    cuadros = []
    for c in range(4):
        lz = Lienzo(16, 16)
        corre = c < 2
        sube = 1 if c == 3 else 0
        # Cola rosada que se curva
        cola = ((0, 10), (1, 11), (2, 12), (3, 12)) if c % 2 == 0 else ((0, 13), (1, 13), (2, 12), (3, 12))
        for x, y in cola:
            lz.p(x, y, RATA_ROSADO)
        elipse(lz, 7.5, 11.5, 4.2, 2.6, RATA, RATA_OSC, RATA_CLA)
        # Cabeza y hocico
        elipse(lz, 11.5, 10.5 - sube, 2.4, 2.0, RATA, RATA_OSC, RATA_CLA)
        lz.rect(13, 11 - sube, 14, 11 - sube, RATA)
        lz.p(15, 11 - sube, RATA_ROSADO)
        lz.p(10, 8 - sube, RATA_ROSADO)  # oreja
        lz.p(10, 7 - sube, RATA_OSC)
        lz.p(12, 10 - sube, NEGRO_BICHO)  # ojo
        # Patas
        patas = ((5, 14), (10, 14)) if not corre or c == 1 else ((4, 14), (6, 14), (9, 14), (11, 14))
        for x, y in patas:
            lz.p(x, y, RATA_ROSADO)
        lz.contorno()
        cuadros.append(lz)
    return tira(cuadros)


ZORRO = (210, 110, 50)
ZORRO_OSC = (150, 72, 38)
ZORRO_CLA = (238, 156, 80)
ZORRO_BLANCO = (240, 232, 214)
ZORRO_PATA = (64, 44, 36)


def zorro():
    """Zorro perruno de lado, 32x32, 4 cuadros: 0-1 trota (patas cruzadas y
    abiertas), 2-3 quieto vigilando (mueve la cola)."""
    cuadros = []
    for c in range(4):
        lz = Lienzo(32, 32)
        trota = c < 2
        cuerpo_y = 21 - (1 if c == 1 else 0)
        # Cola esponjada con la punta blanca
        cola_alta = c in (0, 3)
        cy = cuerpo_y - (3 if cola_alta else 0)
        elipse(lz, 6.5, cy + 1, 5.0, 2.6, ZORRO, ZORRO_OSC, ZORRO_CLA)
        elipse(lz, 2.5, cy + 1 + (-1 if cola_alta else 1), 2.0, 1.8, ZORRO_BLANCO, BLANCO_SOMBRA, ZORRO_BLANCO)
        # Patas (atrás y adelante)
        if trota and c == 0:
            pies = ((10, 8), (13, 15), (19, 22), (22, 25))
        elif trota:
            pies = ((11, 12), (13, 13), (21, 21), (23, 23))
        else:
            pies = ((11, 11), (13, 13), (21, 21), (23, 23))
        for arriba, abajo in pies:
            linea(lz, (arriba + abajo) // 2, cuerpo_y + 2, abajo, 30, ZORRO_OSC)
            lz.p(abajo, 30, ZORRO_PATA)
            lz.p(abajo, 29, ZORRO_PATA)
        # Cuerpo
        elipse(lz, 17.0, cuerpo_y, 8.0, 4.2, ZORRO, ZORRO_OSC, ZORRO_CLA)
        lz.rect(15, cuerpo_y + 3, 21, cuerpo_y + 3, ZORRO_BLANCO)
        # Cuello, cabeza, orejas y hocico
        hy = cuerpo_y - 6
        elipse(lz, 25.0, hy + 2, 3.4, 3.0, ZORRO, ZORRO_OSC, ZORRO_CLA)
        lz.rect(23, hy + 3, 25, cuerpo_y, ZORRO)
        for x in (23, 25):
            lz.rect(x, hy - 2, x + 1, hy - 1, ZORRO_OSC)
            lz.p(x, hy - 3, ZORRO_PATA)
        lz.rect(27, hy + 2, 30, hy + 4, ZORRO_CLA)
        lz.rect(27, hy + 4, 30, hy + 4, ZORRO_BLANCO)
        lz.p(30, hy + 2, NEGRO_BICHO)  # nariz
        lz.p(26, hy + 1, NEGRO_BICHO)  # ojo
        lz.rect(24, hy + 4, 26, cuerpo_y - 1, ZORRO_BLANCO)  # pecho
        lz.contorno()
        cuadros.append(lz)
    return tira(cuadros)


# ---------------------------------------------------------------- corazones
CORAZON = (
    ".XXX..XXX.",
    "XXXXXXXXXX",
    "XXXXXXXXXX",
    "XXXXXXXXXX",
    ".XXXXXXXX.",
    "..XXXXXX..",
    "...XXXX...",
    "....XX....",
)
CORAZON_ROJO = (222, 46, 64)
CORAZON_OSC = (160, 28, 52)
CORAZON_CLA = (255, 128, 130)
CORAZON_VACIO = (96, 62, 56)
CORAZON_VACIO_OSC = (70, 44, 42)
CURA_VERDE = (130, 210, 100)


def corazon(lz, ox, oy, relleno, osc, cla, hasta=0, brillo=True):
    """Corazón de 10x8 en (ox, oy). Las filas por encima de [hasta] se pintan
    vacías (para el que se está llenando de abajo para arriba)."""
    for y, fila in enumerate(CORAZON):
        for x, ch in enumerate(fila):
            if ch != "X":
                continue
            lleno = y >= hasta
            base = relleno if lleno else CORAZON_VACIO
            sombra = osc if lleno else CORAZON_VACIO_OSC
            abajo = y + 1 >= len(CORAZON) or CORAZON[y + 1][x] != "X"
            derecha = x + 1 >= len(fila) or fila[x + 1] != "X"
            lz.p(ox + x, oy + y, sombra if abajo or derecha else base)
    if brillo:
        lz.p(ox + 2, oy + 1, cla)
        lz.p(ox + 1, oy + 2, cla)
        lz.p(ox + 2, oy + 2, BLANCO)


def corazones():
    """ui/corazones.png: 4 cuadros de 16x16 en fila (lleno, vacío, curándose, golpe),
    lo que espera CorazonesHud. Corazón rojo con brillo y contorno oscuro; el
    vacío queda café; el que se cura se va llenando con un brillito verde; el del
    golpe se ve blanco y partido."""
    cuadros = []
    for c in range(4):
        lz = Lienzo(16, 16)
        ox, oy = 3, 4
        if c == 0:
            corazon(lz, ox, oy, CORAZON_ROJO, CORAZON_OSC, CORAZON_CLA)
        elif c == 1:
            corazon(lz, ox, oy, CORAZON_VACIO, CORAZON_VACIO_OSC, CORAZON_VACIO, brillo=False)
        elif c == 2:
            corazon(lz, ox, oy, CORAZON_ROJO, CORAZON_OSC, CORAZON_CLA, hasta=4, brillo=False)
            for x, y in ((13, 2), (12, 3), (14, 3), (13, 4)):
                lz.p(x, y, CURA_VERDE)
            lz.p(13, 3, BLANCO)
        else:
            corazon(lz, ox, oy, BLANCO, BLANCO_SOMBRA, BLANCO)
            # La grieta del medio
            for x, y in ((7, 5), (8, 6), (7, 7), (8, 8), (7, 9), (8, 10)):
                lz.px[x, y] = (0, 0, 0, 0)
            for x, y in ((1, 3), (14, 3), (1, 10), (14, 10)):
                lz.p(x, y, AMARILLO)
        lz.contorno((54, 22, 26))
        cuadros.append(lz)
    return tira(cuadros)


# ---------------------------------------------------------------- Aurora, la ternera
# Mismos 10 cuadros que la vaca (POSES_VACA en arte_temporal.py), cada uno de 32x32
# con las patas abajo, pero la ternera es más chica: cuerpo corto, patas largas
# de cría, cabeza grande sin cuernos, orejas y hocico negros (blanco orejinegro).
# (paso de las patas, cabeza (x, y), cola al lado, cuánto baja el cuerpo, ¿echada?)
POSES_TERNERA = (
    ((0, 0), (21, 16), False, 0, False),    # 0 quieta
    ((1, -1), (21, 15), False, 0, False),   # 1 paso
    ((0, 0), (22, 25), False, 0, False),    # 2 come pasto
    ((-1, 1), (21, 15), False, 0, False),   # 3 paso, la otra pata
    ((0, 0), (21, 16), True, 0, False),     # 4 quieta, mueve la cola
    ((0, 0), (22, 24), True, 0, False),     # 5 come mascando, cola al lado
    ((0, 0), (21, 21), False, 4, True),     # 6 echada
    ((0, 0), (21, 20), True, 4, True),      # 7 echada rumiando
    ((0, 0), (22, 18), False, 0, False),    # 8 come en el pesebre
    ((0, 0), (22, 17), True, 0, False),     # 9 come en el pesebre mascando
)


def dibujar_ternera(lz, cuadro):
    from arte_temporal import VACA, VACA_OSC, VACA_CLA, VACA_NEGRO, VACA_HOCICO, PEZUNA, elipse_simple, PASTO_OSC
    adelante, (hx, hy), cola_lado, baja, echada = POSES_TERNERA[cuadro]
    come = hy >= 22
    for i, x in enumerate((10, 12, 17, 19)):
        dx = adelante[i % 2]
        color = VACA_OSC if i % 2 else VACA
        if echada:
            lz.rect(x - 1, 28, x + 1, 29, color)
            lz.p(x + 1, 29, PEZUNA)
            continue
        lz.rect(x + dx, 24, x + dx, 29, color)
        lz.p(x + dx, 30, PEZUNA)
    # Cola cortica: colgando o espantando moscas
    if cola_lado:
        linea(lz, 7, 19 + baja, 5, 23 + baja, VACA_OSC)
        lz.rect(4, 23 + baja, 5, 24 + baja, VACA_NEGRO)
    else:
        fin = min(24 + baja, 28)
        lz.rect(7, 19 + baja, 7, fin, VACA_OSC)
        lz.rect(7, fin, 7, fin + 1, VACA_NEGRO)
    # Cuerpo
    elipse_simple(lz, 14.5, 21.0 + baja, 6.5, 3.8, VACA_OSC, VACA)
    lz.rect(11, 18 + baja, 17, 18 + baja, VACA_CLA)
    # Cuello y cabeza
    if not come:
        lz.rect(18, hy + 1, 20, 20 + baja, VACA)
    else:
        lz.rect(18, 19, 21, hy - 1, VACA)
    elipse_simple(lz, hx, hy, 2.5, 2.7, VACA_OSC, VACA)
    lz.rect(hx + 1, hy + 1, hx + 3, hy + 2, VACA_HOCICO)
    lz.p(hx + 3, hy + 1, VACA_NEGRO)
    lz.p(hx + 1, hy - 1, VACA_NEGRO)  # ojo grande de cría
    lz.p(hx + 1, hy - 2, VACA_NEGRO)
    # Orejas negras, caídas hacia atrás
    lz.rect(hx - 4, hy - 1, hx - 2, hy - 1, VACA_NEGRO)
    lz.p(hx - 3, hy, VACA_NEGRO)
    if cuadro in (2, 5):
        for x, y in ((hx + 3, hy + 3), (hx + 4, hy + 2)):
            lz.p(x, y, PASTO_CLA)
    elif cuadro in (8, 9):
        for dx, dy in ((1, 3), (2, 4), (3, 3)):
            lz.p(hx + dx, hy + dy, PASTO_CLA if dx != 2 else PASTO_OSC)


def ternera():
    """Hoja de Aurora, 10 cuadros de 32x32 en el mismo orden que vaca.png."""
    cuadros = []
    for cuadro in range(len(POSES_TERNERA)):
        sub = Lienzo(32, 32)
        dibujar_ternera(sub, cuadro)
        sub.contorno()
        cuadros.append(sub)
    return tira(cuadros)


def retrato_ternera(hoja):
    """Retrato de 16x16 para la libreta: la cabeza y el cuello del cuadro quieta."""
    return hoja.img.crop((12, 8, 28, 24))


# ---------------------------------------------------------------- HUD
# Madera de la finca con clavitos, crema de la libreta y la tela de la ruana de
# Diana (rojo con la franja amarilla). Son "nueve partes": las esquinas quedan y
# lo del medio se estira (márgenes en ENTREGAS_RONDA3.md).
CREMA_HUD = (239, 226, 195)
CREMA_SOMBRA = (214, 196, 158)
RUANA, RUANA_OSC = (178, 64, 46), (140, 46, 34)
CLAVO = (196, 200, 206)


def _marco_madera(lz, ancho, alto, grosor=3):
    """Contorno, madera de [grosor] px (clara arriba-izquierda, oscura abajo-derecha)
    y una línea oscura por dentro."""
    lz.rect(0, 0, ancho - 1, alto - 1, CONTORNO)
    for g in range(1, grosor + 1):
        for x in range(g, ancho - g):
            lz.p(x, g, MADERA_CLA if g == 1 else MADERA)
            lz.p(x, alto - 1 - g, MADERA_OSC)
        for y in range(g, alto - g):
            lz.p(g, y, MADERA_CLA if g == 1 else MADERA)
            lz.p(ancho - 1 - g, y, MADERA_OSC if g < grosor else MADERA)
    d = grosor + 1
    lz.rect(d, d, ancho - 1 - d, alto - 1 - d, MADERA_OSC)


def hud_marco():
    """Marco del reloj, 20x20 (márgenes 6, arriba 8): madera con clavos en las
    esquinas, una tira de tela de ruana (roja con franja amarilla) arriba y el
    centro crema con sombrita."""
    lz = Lienzo(20, 20)
    _marco_madera(lz, 20, 20)
    lz.rect(5, 5, 14, 14, CREMA_HUD)
    lz.rect(5, 5, 5, 14, CREMA_SOMBRA)
    # Tela de ruana sobre el borde de arriba: entre las esquinas, y se estira
    for x in range(5, 15):
        for y, c in ((1, RUANA), (2, RUANA), (3, AMARILLO), (4, RUANA), (5, RUANA_OSC), (6, CREMA_SOMBRA)):
            lz.p(x, y, c)
        if x % 2:
            lz.p(x, 6, RUANA_OSC)  # flecos
    for x, y in ((2, 2), (17, 2), (2, 17), (17, 17)):
        lz.p(x, y, CLAVO)
    return lz


def hud_ranura(elegida):
    """Ranura de la barra, 24x24 (márgenes 5). La elegida va bordeada de ruana
    con puntadas amarillas y el centro más claro."""
    lz = Lienzo(24, 24)
    if elegida:
        lz.rect(0, 0, 23, 23, CONTORNO)
        lz.rect(1, 1, 22, 22, RUANA)
        lz.rect(2, 2, 21, 2, (214, 96, 70))
        lz.rect(2, 21, 21, 21, RUANA_OSC)
        for i in range(3, 21, 3):
            for x, y in ((i, 1), (i, 22), (1, i), (22, i)):
                lz.p(x, y, AMARILLO)
        lz.rect(3, 3, 20, 20, RUANA_OSC)
        lz.rect(4, 4, 19, 19, BLANCO)
        lz.rect(4, 4, 19, 4, CREMA_HUD)
    else:
        _marco_madera(lz, 24, 24, grosor=2)
        lz.rect(4, 4, 19, 19, CREMA_HUD)
        lz.rect(4, 4, 19, 4, CREMA_SOMBRA)
        lz.rect(4, 4, 4, 19, CREMA_SOMBRA)
    return lz


def hud_energia():
    """Barra de energía: el fondo (10x16, márgenes 3) es una canal de madera
    oscura por dentro; el relleno (10x8, márgenes 2 a los lados y abajo, que
    quedan vacíos para no tapar la madera; arriba 1) es verde con brillo a la izquierda."""
    fondo = Lienzo(10, 16)
    fondo.rect(0, 0, 9, 15, CONTORNO)
    fondo.rect(1, 1, 8, 14, MADERA)
    fondo.rect(1, 1, 8, 1, MADERA_CLA)
    fondo.rect(1, 1, 1, 14, MADERA_CLA)
    fondo.rect(1, 14, 8, 14, MADERA_OSC)
    fondo.rect(2, 2, 7, 13, (40, 28, 22))
    relleno = Lienzo(10, 8)
    for x, c in zip(range(2, 8), ((190, 236, 110), (130, 206, 72), (110, 190, 64), (110, 190, 64), (84, 158, 54), (62, 124, 50))):
        relleno.rect(x, 0, x, 5, c)
    relleno.rect(2, 0, 7, 0, (220, 248, 150))  # el borde de arriba brilla (margen 1)
    return fondo, relleno


def main():
    (SPRITES / "sombras").mkdir(parents=True, exist_ok=True)
    for nombre, (ancho, alto) in SOMBRAS.items():
        sombra_suave(ancho, alto).img.save(SPRITES / "sombras" / f"{nombre}.png")
    ambiente = SPRITES / "ambiente"
    ambiente.mkdir(parents=True, exist_ok=True)
    copeton().img.save(ambiente / "copeton.png")
    periquito().img.save(ambiente / "periquito.png")
    luciernaga().img.save(ambiente / "luciernaga.png")
    ENEMIGOS.mkdir(parents=True, exist_ok=True)
    bicho_volador("abeja", ABEJA_AMARILLA).img.save(ENEMIGOS / "abeja.png")
    bicho_volador("avispa", AVISPA_AMARILLA).img.save(ENEMIGOS / "avispa.png")
    colmena(CERA, CERA_OSC, CERA_CLA, celdas=True).img.save(ENEMIGOS / "panal.png")
    colmena(PAPEL, PAPEL_OSC, PAPEL_CLA, celdas=False).img.save(ENEMIGOS / "avispero.png")
    culebra().img.save(ENEMIGOS / "culebra.png")
    rata().img.save(ENEMIGOS / "rata.png")
    zorro().img.save(ENEMIGOS / "zorro.png")
    aurora = ternera()
    aurora.img.save(SPRITES / "ternera.png")
    retrato_ternera(aurora).save(SPRITES / "retratos" / "aurora.png")
    UI.mkdir(parents=True, exist_ok=True)
    corazones().img.save(UI / "corazones.png")
    hud_marco().img.save(UI / "hud_marco.png")
    hud_ranura(False).img.save(UI / "hud_ranura.png")
    hud_ranura(True).img.save(UI / "hud_ranura_elegida.png")
    fondo, relleno = hud_energia()
    fondo.img.save(UI / "hud_energia_fondo.png")
    relleno.img.save(UI / "hud_energia_relleno.png")
    print("Arte de la ronda 3 generado en", SALIDA / "sprites")


if __name__ == "__main__":
    main()
