#!/usr/bin/env python3
"""Arte de las cosas nuevas de la finca (fichas de docs/diseno/), por código.

Usa la paleta y las ayudas de arte_temporal.py para que todo se vea igual. Lo
corre también arte_temporal.py al final, porque agrega filas a iconos.png: si se
corriera solo arte_temporal.py, los íconos nuevos se perderían.

Genera en assets/sprites/temporal/ (ver docs/arte/ENTREGAS_RONDA2.md):
  - platano.png y platano_vaiven.png   el plátano, 5 etapas de 32x48
  - iconos.png                         filas 3 y 4 con los íconos nuevos

Uso (desde la raíz del repo):
    python3 herramientas/arte_objetos.py
Después: cd granja-viva && godot --headless --import
"""

import math

from arte_temporal import (
    SALIDA, T, Lienzo, CONTORNO, CONTORNO_PLANTA,
    PASTO, PASTO_OSC, PASTO_CLA, PASTO_BRILLO,
    TIERRA, TIERRA_OSC, TIERRA_CLA,
    ARADA, ARADA_OSC, ARADA_CLA, MOJADA, MOJADA_OSC, MOJADA_CLA,
    AGUA, AGUA_OSC, AGUA_CLA, ESPUMA, ORILLA,
    BLANCO, BLANCO_SOMBRA, TEJA, TEJA_OSC, TEJA_CLA,
    MADERA, MADERA_OSC, MADERA_CLA,
    VERDE_PUERTA, VERDE_PUERTA_OSC, AZUL_PUERTA, AZUL_PUERTA_OSC,
    VIDRIO, VIDRIO_BRILLO, GUADUA, GUADUA_OSC, GUADUA_CLA, GUADUA_NUDO,
    ROJO, AMARILLO, NARANJA, PARED_INT, PARED_INT_OSC, BELLOTA,
    HUEVO, HUEVO_OSC, HUEVO_CLA,
    elipse_simple, linea, iconos,
)

SPRITES = SALIDA / "sprites" / "temporal"


# ---------------------------------------------------------------- ayudas
def bezier(p0, p1, p2, t):
    """Punto de una curva cuadrática: sale de p0, la jala p1 y llega a p2."""
    u = 1 - t
    return (u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
            u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1])


def recortar_contorno(lz, color=CONTORNO):
    """Contorno de un cuadro suelto y lo devuelve (para encadenar)."""
    lz.contorno(color)
    return lz


# ---------------------------------------------------------------- plátano
# Cada hoja: (base, curva, punta, ancho, vieja). Las coordenadas son del cuadro de
# 32x48 con el pie de la mata en (15.5, 47). Las hojas de atrás van primero.
HOJAS_PLATANO = {
    1: (
        ((15, 37), (9, 28), (5, 33), 2.2, False),
        ((16, 37), (23, 28), (27, 32), 2.2, False),
        ((15, 37), (15, 31), (16, 27), 1.2, False),
    ),
    2: (
        ((15, 20), (8, 22), (4, 33), 2.4, True),
        ((16, 18), (27, 13), (29, 25), 2.6, False),
        ((15, 16), (6, 4), (2, 14), 2.8, False),
        ((16, 16), (25, 3), (29, 13), 2.8, False),
        ((16, 17), (15, 9), (17, 3), 1.3, False),
        ((15, 18), (6, 14), (3, 25), 2.6, False),
    ),
}
HOJAS_PLATANO[3] = HOJAS_PLATANO[2]
HOJAS_PLATANO[4] = HOJAS_PLATANO[2]


def hoja_platano(lz, base, curva, punta, ancho, vieja=False, viento=0):
    """Hoja larga con su nervio. El lado de arriba (hacia la luz) es más claro.
    Las viejas cuelgan rotas en tiras con el borde seco."""
    punta = (punta[0] + viento, punta[1])
    curva = (curva[0] + viento * 0.5, curva[1])
    pasos = 60
    for i in range(pasos + 1):
        t = i / pasos
        x, y = bezier(base, curva, punta, t)
        x2, y2 = bezier(base, curva, punta, min(1, t + 0.01))
        dx, dy = x2 - x, y2 - y
        largo = math.hypot(dx, dy) or 1
        nx, ny = -dy / largo, dx / largo
        if ny > 0 or (ny == 0 and nx > 0):
            nx, ny = -nx, -ny  # que +n apunte hacia arriba
        if t < 0.14:
            lz.p(round(x), round(y), PASTO_OSC)  # peciolo
            continue
        forma = min(1.0, (t - 0.14) / 0.12, (1.0 - t) / 0.22)
        w = ancho * forma
        rota = vieja and i % 7 in (0, 1) and t > 0.4
        s = -w
        while s <= w:
            px, py = round(x + nx * s), round(y + ny * s)
            if vieja:
                if rota and s > 0:
                    s += 0.5
                    continue
                c = GUADUA_OSC if abs(s) > w - 0.9 else (PASTO_OSC if s < 0 else PASTO)
            elif t > 0.86:
                c = PASTO_BRILLO if s >= 0 else PASTO_CLA
            elif s > 0.6:
                c = PASTO_CLA
            elif s < -0.6:
                c = PASTO_OSC
            else:
                c = PASTO  # nervio
            lz.p(px, py, c)
            s += 0.5


def tallo_platano(lz, arriba, ancho):
    """Pseudotallo verde con vetas de madera y la base de tierra oscura."""
    x0 = 16 - ancho // 2
    x1 = x0 + ancho - 1
    lz.rect(x0, arriba, x1, 46, PASTO_OSC)
    lz.rect(x0, arriba, x0, 46, PASTO)
    for y in range(arriba + 2, 44):
        if y % 7 in (0, 1):
            lz.p(x1 - 1, y, MADERA_OSC)
        elif y % 9 == 4:
            lz.p(x0 + 1, y, MADERA_OSC)
    lz.rect(x0 - 1, 45, x1 + 1, 47, ARADA_OSC)
    lz.rect(x0, 45, x1, 45, ARADA)


def bellota(lz, x, y, ry):
    """La flor morada que cuelga al final del racimo."""
    elipse_simple(lz, x, y, 2.2, ry, BELLOTA, BELLOTA)
    lz.p(round(x) - 1, round(y - ry) + 1, TEJA_OSC)
    lz.p(round(x) - 1, round(y - ry) + 2, TEJA_OSC)


def raquis(lz, hasta):
    """El tallo del racimo: sale de la copa y se dobla hacia abajo."""
    for i in range(13):
        x, y = bezier((17, 19), (24, 19), (23, hasta), i / 12)
        lz.p(round(x), round(y), PASTO_OSC)
        lz.p(round(x) + 1, round(y), GUADUA_OSC)


def racimo(lz):
    """Manos de plátanos verdes alrededor del raquis, de arriba hacia abajo. Cada
    dedo es una rayita que se curva hacia arriba en la punta."""
    for y, mitad in ((23, 3), (27, 3), (31, 2)):
        for k in range(-mitad, mitad + 1):
            x = 23 + k
            c = GUADUA_OSC if k % 2 else GUADUA_CLA if k < 0 else GUADUA
            alto = 3 - abs(k) // 2
            lz.rect(x, y, x, y + alto, c)
            lz.p(x, y + alto, GUADUA_OSC)
            lz.p(x + (1 if k > 0 else -1 if k < 0 else 0), y - 1, GUADUA_NUDO)


def platano_cuadro(etapa, viento=0):
    lz = Lienzo(32, 48, 60 + etapa)
    if etapa == 0:
        lz.rect(13, 45, 18, 47, ARADA_OSC)
        lz.rect(14, 45, 17, 45, ARADA)
        lz.rect(15, 39, 16, 45, PASTO_OSC)
        lz.p(15, 41, MADERA_OSC)
        for x, y0, c in ((14, 35, PASTO), (17, 34, PASTO_CLA)):
            linea(lz, 15 if x < 15 else 16, 40, x, y0, c)
            lz.p(x, y0 - 1, PASTO_BRILLO)
        return recortar_contorno(lz)
    hojas = HOJAS_PLATANO[etapa]
    atras, adelante = (hojas[:1], hojas[1:]) if etapa == 1 else (hojas[:2], hojas[2:])
    for h in atras:
        hoja_platano(lz, *h, viento=viento)
    tallo_platano(lz, 36 if etapa == 1 else 16, 3 if etapa == 1 else 4)
    if etapa >= 3:
        raquis(lz, 31 if etapa == 3 else 34)
    if etapa == 4:
        racimo(lz)
    for h in adelante:
        hoja_platano(lz, *h, viento=viento)
    if etapa == 3:
        bellota(lz, 23, 34, 3.6)
    elif etapa == 4:
        bellota(lz, 23, 38, 2.6)
    return recortar_contorno(lz)


def platano(viento=0):
    """Hoja de 160x48: 5 etapas de 32x48 (colino, mata joven, mata grande, con la
    bellota y con el racimo). El pie va centrado abajo: los 16 px del medio caen
    sobre la casilla. Con viento=1 sale el segundo cuadro del vaivén."""
    lz = Lienzo(5 * 32, 48)
    for etapa in range(5):
        lz.pegar(platano_cuadro(etapa, viento if etapa >= 2 else 0), etapa * 32, 0)
    return lz


def icono_platano(lz, ox, oy):
    """Dos dedos de plátano verde cruzados."""
    for i in range(10):
        t = i / 9
        x = ox + 3 + i
        y = oy + 11 - round(4 * math.sin(math.pi * t))
        lz.rect(x, y, x, y + 2, GUADUA)
        lz.p(x, y, GUADUA_CLA)
        lz.p(x, y + 2, GUADUA_OSC)
    for i in range(9):
        t = i / 8
        x = ox + 4 + round(7 * t)
        y = oy + 3 + i
        lz.rect(x, y, x + 1, y, GUADUA_CLA if i < 3 else GUADUA)
        lz.p(x + 2, y, GUADUA_OSC)
    lz.p(ox + 3, oy + 2, MADERA_OSC)
    lz.p(ox + 2, oy + 11, MADERA_OSC)


def icono_colino(lz, ox, oy):
    """Hijuelo de plátano con su raíz y un terrón de tierra arada."""
    elipse_simple(lz, ox + 7.5, oy + 12, 5, 2.6, ARADA_OSC, ARADA)
    lz.p(ox + 5, oy + 11, ARADA_CLA)
    for x, y in ((4, 14), (3, 15), (11, 14), (12, 15), (8, 15)):
        lz.p(ox + x, oy + y, MADERA_CLA)
    lz.rect(ox + 7, oy + 5, ox + 8, oy + 11, PASTO_OSC)
    lz.rect(ox + 7, oy + 5, ox + 7, oy + 11, PASTO)
    linea(lz, ox + 7, oy + 6, ox + 3, oy + 2, PASTO_CLA)
    linea(lz, ox + 8, oy + 5, ox + 11, oy + 1, PASTO)
    lz.p(ox + 3, oy + 2, PASTO_BRILLO)
    lz.p(ox + 11, oy + 1, PASTO_BRILLO)


# ---------------------------------------------------------------- íconos
# Filas que se agregan debajo de las 3 de arte_temporal.iconos(). Cada entrada es
# (columna, fila, función). Ver la tabla de docs/arte/ENTREGAS_RONDA2.md.
ICONOS_NUEVOS = [
    (0, 3, icono_platano),
    (1, 3, icono_colino),
]
FILAS_ICONOS = 5


def iconos_completos():
    """iconos.png con las filas nuevas debajo de las de siempre (que no se mueven)."""
    viejos = iconos()
    lz = Lienzo(8 * T, FILAS_ICONOS * T, 13)
    lz.pegar(viejos, 0, 0)
    for col, fila, dibujar in ICONOS_NUEVOS:
        sub = Lienzo(T, T, 40 + col + fila * 8)
        dibujar(sub, 0, 0)
        sub.contorno()
        lz.pegar(sub, col * T, fila * T)
    return lz


def main():
    SPRITES.mkdir(parents=True, exist_ok=True)
    platano().img.save(SPRITES / "platano.png")
    platano(viento=1).img.save(SPRITES / "platano_vaiven.png")
    iconos_completos().img.save(SPRITES / "iconos.png")
    print("Arte de los objetos nuevos generado en", SPRITES)


if __name__ == "__main__":
    main()
