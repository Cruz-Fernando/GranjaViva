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

from arte_temporal import SALIDA, Lienzo, SOMBRA_SUELO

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


def main():
    (SPRITES / "sombras").mkdir(parents=True, exist_ok=True)
    for nombre, (ancho, alto) in SOMBRAS.items():
        sombra_suave(ancho, alto).img.save(SPRITES / "sombras" / f"{nombre}.png")
    print("Arte de la ronda 3 generado en", SALIDA / "sprites")


if __name__ == "__main__":
    main()
