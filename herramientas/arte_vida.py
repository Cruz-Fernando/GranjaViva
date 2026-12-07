#!/usr/bin/env python3
"""Arte de la ronda 3 de GranjaViva: lo que le da vida y sabor al mundo.

Genera en assets/sprites/ (ver docs/arte/ENTREGAS_RONDA3.md):
  - temporal/sombras/*.png       sombras suaves para personas, animales, objetos y edificios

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


def main():
    (SPRITES / "sombras").mkdir(parents=True, exist_ok=True)
    for nombre, (ancho, alto) in SOMBRAS.items():
        sombra_suave(ancho, alto).img.save(SPRITES / "sombras" / f"{nombre}.png")
    ambiente = SPRITES / "ambiente"
    ambiente.mkdir(parents=True, exist_ok=True)
    copeton().img.save(ambiente / "copeton.png")
    periquito().img.save(ambiente / "periquito.png")
    luciernaga().img.save(ambiente / "luciernaga.png")
    print("Arte de la ronda 3 generado en", SALIDA / "sprites")


if __name__ == "__main__":
    main()
