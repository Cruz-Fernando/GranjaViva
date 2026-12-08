#!/usr/bin/env python3
"""Arte de las cosas nuevas de la finca (fichas de docs/diseno/), por código.

Usa la paleta y las ayudas de arte_temporal.py para que todo se vea igual. Lo
corre también arte_temporal.py al final, porque agrega filas a iconos.png: si se
corriera solo arte_temporal.py, los íconos nuevos se perderían.

Genera en assets/sprites/temporal/ (ver docs/arte/ENTREGAS_RONDA2.md):
  - platano.png y platano_vaiven.png   el plátano, 5 etapas de 32x48
  - iconos.png                         filas 3 y 4 con los íconos nuevos
  - puerta_gallinero.png               la puerta del gallinero, abierta y cerrada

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
    ROJO, ROSADO, AMARILLO, NARANJA, PARED_INT, PARED_INT_OSC, BELLOTA,
    HUEVO, HUEVO_OSC, HUEVO_CLA, FRESA_CLA,
    elipse_simple, linea, iconos, icono_regadera,
)

from arte_mundo import PIEDRA, PIEDRA_OSC, PIEDRA_CLA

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


# ---------------------------------------------------------------- regadera
def icono_regadera_vacia(lz, ox, oy):
    """La regadera de lata sin agua: sin la gota en la boca y un poco más opaca."""
    icono_regadera(lz, ox, oy, llena=False)
    lz.rect(ox + 3, oy + 6, ox + 10, oy + 7, (70, 130, 176))
    lz.rect(ox + 5, oy + 5, ox + 8, oy + 5, VIDRIO)


def icono_regadera_zinc(lz, ox, oy, llena=True):
    """Regadera de zinc: más grande que la de lata, gris claro con remaches."""
    # cuerpo, un poco más ancho abajo
    lz.rect(ox + 2, oy + 6, ox + 10, oy + 14, BLANCO_SOMBRA)
    lz.rect(ox + 1, oy + 9, ox + 1, oy + 14, BLANCO_SOMBRA)
    lz.rect(ox + 2, oy + 6, ox + 9, oy + 6, BLANCO)
    lz.rect(ox + 3, oy + 7, ox + 3, oy + 13, VIDRIO_BRILLO)
    lz.rect(ox + 9, oy + 7, ox + 10, oy + 14, PARED_INT_OSC)
    lz.rect(ox + 1, oy + 14, ox + 10, oy + 14, PARED_INT_OSC)
    for x in (5, 8):
        lz.p(ox + x, oy + 7, CONTORNO)  # remaches de la tapa
    for y in (9, 12):
        lz.p(ox + 6, oy + y, CONTORNO)  # remaches de la costura
    # boca y asa en arco
    lz.rect(ox + 4, oy + 5, ox + 7, oy + 5, AGUA_OSC if llena else VIDRIO)
    lz.rect(ox + 3, oy + 2, ox + 8, oy + 2, PARED_INT_OSC)
    lz.rect(ox + 2, oy + 3, ox + 2, oy + 5, PARED_INT_OSC)
    lz.rect(ox + 9, oy + 3, ox + 9, oy + 5, PARED_INT_OSC)
    # pico largo y la flor de la regadera
    linea(lz, ox + 11, oy + 12, ox + 13, oy + 6, BLANCO_SOMBRA)
    linea(lz, ox + 11, oy + 13, ox + 14, oy + 7, PARED_INT_OSC)
    lz.rect(ox + 13, oy + 3, ox + 15, oy + 5, VIDRIO_BRILLO)
    lz.p(ox + 13, oy + 3, BLANCO)
    if llena:
        lz.p(ox + 15, oy + 6, AGUA_CLA)
        lz.p(ox + 15, oy + 7, ESPUMA)


def icono_regadera_zinc_vacia(lz, ox, oy):
    icono_regadera_zinc(lz, ox, oy, llena=False)


def barras_agua():
    """La barrita de agua de 12x2 que va debajo del ícono de la regadera: el
    fondo, el relleno y el relleno para cuando queda poca agua (parpadea)."""
    hechas = {}
    for nombre, color in (("barra_agua_fondo", AGUA_OSC), ("barra_agua", AGUA), ("barra_agua_poca", AGUA_CLA)):
        lz = Lienzo(12, 2)
        lz.rect(0, 0, 11, 1, color)
        if nombre == "barra_agua":
            lz.rect(0, 0, 11, 0, AGUA_CLA)
        elif nombre == "barra_agua_poca":
            lz.rect(0, 0, 11, 0, ESPUMA)
        hechas[nombre] = lz
    return hechas


# ---------------------------------------------------------------- pila
LLAVE_PILA = (19, 7)  # donde sale la gota (debajo de la boca de la llave)


def pila_cuadro(brillo):
    """La pila de cemento de la abuela vista desde arriba y de frente, 32x32."""
    lz = Lienzo(32, 32, 70)
    # cara de arriba: el borde y el agua
    lz.rect(2, 9, 29, 21, PARED_INT_OSC)
    lz.rect(2, 9, 29, 9, BLANCO_SOMBRA)
    lz.rect(2, 9, 2, 21, BLANCO_SOMBRA)
    lz.rect(5, 12, 26, 19, AGUA)
    lz.rect(5, 12, 26, 12, AGUA_OSC)  # la sombra de la pared de atrás
    lz.rect(5, 12, 5, 19, AGUA_OSC)
    rayas = ((8, 15, 4), (17, 17, 3), (21, 14, 2)) if brillo == 0 else ((10, 16, 3), (15, 14, 4), (22, 18, 2))
    for x, y, largo in rayas:
        lz.rect(x, y, x + largo - 1, y, AGUA_CLA)
    lz.p(9 if brillo == 0 else 23, 14 if brillo == 0 else 16, ESPUMA)
    # cara del frente, con luz a la izquierda y lama abajo
    lz.rect(2, 22, 29, 30, BLANCO_SOMBRA)
    lz.rect(2, 22, 29, 22, PARED_INT_OSC)
    lz.rect(3, 23, 4, 29, BLANCO)
    lz.rect(3, 23, 23, 23, BLANCO)
    lz.rect(24, 23, 29, 30, PARED_INT_OSC)
    for x, y in ((4, 30), (5, 29), (5, 30), (8, 30), (13, 29), (14, 30), (19, 30), (20, 29), (26, 29), (27, 30), (28, 28)):
        lz.p(x, y, PASTO_OSC)
    lz.p(15, 25, PARED_INT_OSC)  # una grieta fina
    lz.p(16, 26, PARED_INT_OSC)
    # el tubo sube por detrás y la llave sale sobre el agua
    lz.rect(23, 1, 24, 9, VIDRIO)
    lz.rect(23, 1, 23, 9, VIDRIO_BRILLO)
    lz.rect(19, 3, 24, 4, VIDRIO)
    lz.rect(19, 3, 23, 3, VIDRIO_BRILLO)
    lz.rect(18, 3, 19, 6, VIDRIO)
    lz.rect(20, 1, 21, 1, NARANJA)  # la manija de la llave
    lz.p(20, 2, VIDRIO)
    # la manguera negra que sale hacia el oeste
    lz.rect(0, 25, 1, 26, CONTORNO)
    lz.p(1, 24, CONTORNO)
    lz.contorno()
    return lz


def pila():
    """64x32: 2 cuadros de 32x32 con el brillo del agua corrido (0,8 s cada uno)."""
    lz = Lienzo(64, 32)
    for c in range(2):
        lz.pegar(pila_cuadro(c), c * 32, 0)
    return lz


def pila_gota():
    """96x32: 3 cuadros de 32x32 para poner encima de la pila (mismo origen): la
    gota se forma en la llave, cae y hace una ondita en el agua. Cada 2 s."""
    lz = Lienzo(96, 32)
    x, y = LLAVE_PILA
    lz.p(x, y, AGUA_CLA)
    lz.p(32 + x, y + 3, ESPUMA)
    lz.p(32 + x, y + 4, AGUA_CLA)
    for dx in (-2, -1, 1, 2):
        lz.p(64 + x + dx, y + 8, ESPUMA if abs(dx) == 2 else AGUA_CLA)
    lz.p(64 + x, y + 7, ESPUMA)
    return lz


# ---------------------------------------------------------------- compostera
def monton(lz, cx, base_y, ancho, alto, colores, motas, prob, semilla_extra=0):
    """Un montón redondeado (media elipse) con ruido de colores y luz arriba a la izquierda."""
    for y in range(base_y - alto, base_y + 1):
        for x in range(round(cx - ancho), round(cx + ancho) + 1):
            if ((x - cx) / ancho) ** 2 + ((y - base_y) / alto) ** 2 <= 1:
                luz = (x - cx) / ancho + (y - base_y + alto) / alto
                c = colores[0] if luz < 0.5 else colores[1] if luz < 1.3 else colores[2]
                if lz.azar.random() < prob:
                    c = lz.azar.choice(motas)
                lz.p(x, y, c)


def compostera_cuadro(estado):
    """Cajón de tablas sobre piedras, 32x32: 0 vacía, 1 con material, 2 lista."""
    lz = Lienzo(32, 32, 80 + estado)
    # piedras debajo
    for x in (3, 13, 23):
        elipse_simple(lz, x + 3, 29, 3.4, 2.2, PIEDRA_OSC, PIEDRA)
        lz.p(x + 2, 28, PIEDRA_CLA)
    # pared de atrás y fondo
    lz.rect(3, 8, 28, 13, MADERA)
    for y in (8, 11):
        lz.rect(3, y, 28, y, MADERA_CLA)
    lz.rect(5, 14, 26, 19, ARADA_OSC if estado else MADERA_OSC)
    # lo que tiene adentro
    if estado == 1:
        monton(lz, 15.5, 20, 11, 11, (GUADUA_OSC, PASTO_OSC, ARADA), (PASTO, GUADUA, ARADA_OSC), 0.3)
        for x, y in ((9, 12), (13, 10), (19, 11), (22, 14)):
            lz.p(x, y, GUADUA_CLA)  # tallitos de paja
            lz.p(x + 1, y - 1, GUADUA)
    elif estado == 2:
        monton(lz, 15.5, 20, 11, 9, (ARADA_OSC, MOJADA, MOJADA_OSC), (MOJADA_CLA,), 0.14)
    # postes de las esquinas y tablas del frente (con rendijas)
    for x in (2, 28):
        lz.rect(x, 6, x + 1, 27, MADERA)
        lz.rect(x, 6, x, 27, MADERA_CLA)
    for y in (20, 24):
        lz.rect(4, y, 27, y + 2, MADERA)
        lz.rect(4, y, 27, y, MADERA_CLA)
        lz.rect(4, y + 2, 27, y + 2, MADERA_OSC)
    for x, y in ((8, 21), (20, 25), (15, 21)):
        lz.p(x, y, MADERA_OSC)  # vetas
        lz.p(x + 1, y, MADERA_OSC)
    lz.contorno()
    return lz


def compostera():
    """96x32: 3 cuadros de 32x32 (vacía, con material, lista). Ocupa 2x2 casillas."""
    lz = Lienzo(96, 32)
    for estado in range(3):
        lz.pegar(compostera_cuadro(estado), estado * 32, 0)
    return lz


def compostera_vapor():
    """64x32: 2 cuadros de vapor tenue para poner encima de la compostera con
    material en las mañanas frías (1 s cada uno)."""
    lz = Lienzo(64, 32)
    vapor = BLANCO_SOMBRA + (128,)
    for c, puntos in enumerate((((10, 6), (11, 5), (11, 4), (10, 3), (19, 7), (20, 6), (20, 5), (21, 4)),
                                ((11, 5), (10, 4), (10, 3), (11, 2), (20, 6), (19, 5), (19, 4), (20, 3)))):
        for x, y in puntos:
            lz.p(c * 32 + x, y, vapor)
    return lz


def boniga(lz, ox, oy, aplastada):
    """Boñiga de vaca: plasta oscura con su vuelta encima."""
    if aplastada:
        elipse_simple(lz, ox + 7.5, oy + 12, 5.5, 2.4, ARADA_OSC, MADERA_OSC)
        elipse_simple(lz, ox + 7, oy + 11, 3, 1.4, MADERA_OSC, MADERA)
        lz.p(ox + 6, oy + 10, MADERA_CLA)
    else:
        elipse_simple(lz, ox + 7.5, oy + 11, 5.5, 3.2, ARADA_OSC, MADERA_OSC)
        elipse_simple(lz, ox + 7, oy + 9, 3.6, 2, MADERA_OSC, MADERA)
        elipse_simple(lz, ox + 7, oy + 7.5, 1.8, 1.1, MADERA_OSC, MADERA)
        lz.p(ox + 6, oy + 7, MADERA_CLA)
        lz.p(ox + 11, oy + 3, CONTORNO)  # la mosca
        lz.p(ox + 12, oy + 2, BLANCO_SOMBRA)


def boniga_suelo():
    """La boñiga en el corral, 16x16, aplastada contra el pasto."""
    lz = Lienzo(T, T, 85)
    boniga(lz, 0, 0, True)
    lz.contorno()
    return lz


def icono_compost(lz, ox, oy):
    """Un puñado de compost oscuro y suelto."""
    elipse_simple(lz, ox + 7.5, oy + 10, 6, 4, ARADA_OSC, ARADA_CLA)
    for x, y in ((5, 9), (8, 8), (10, 10), (6, 11), (9, 12), (11, 8)):
        lz.p(ox + x, oy + y, MOJADA_OSC)
    lz.p(ox + 7, oy + 7, ARADA_CLA)
    lz.p(ox + 4, oy + 8, PASTO_OSC)
    for x, y in ((2, 14), (13, 13), (12, 15)):
        lz.p(ox + x, oy + y, ARADA_OSC)


def icono_boniga(lz, ox, oy):
    boniga(lz, ox, oy, False)


def icono_compostera(lz, ox, oy):
    """La compostera en chiquito: cajón de tablas con el montón asomado."""
    elipse_simple(lz, ox + 7.5, oy + 6, 5, 3, ARADA_OSC, ARADA)
    lz.p(ox + 6, oy + 4, PASTO_OSC)
    lz.p(ox + 9, oy + 5, GUADUA)
    for y in (7, 10, 13):
        lz.rect(ox + 2, oy + y, ox + 13, oy + y + 1, MADERA)
        lz.rect(ox + 2, oy + y, ox + 13, oy + y, MADERA_CLA)
    for x in (1, 14):
        lz.rect(ox + x, oy + 5, ox + x, oy + 14, MADERA_OSC)


# ---------------------------------------------------------------- mejoras de los animales
MAIZ_OSC = (214, 170, 40)  # el mismo amarillo oscuro del maíz de comedero.png


def nidal_cuadro(con_huevos):
    """Fila de 4 cajones de tabla con paja, 32x16. Con huevos asoman en la paja."""
    lz = Lienzo(32, 16, 90 + con_huevos)
    lz.rect(0, 2, 31, 14, MADERA)
    lz.rect(0, 2, 31, 2, MADERA_CLA)  # el techito
    lz.rect(0, 3, 31, 3, MADERA_OSC)
    for i in range(4):
        x0 = i * 8
        lz.rect(x0 + 1, 5, x0 + 6, 11, MADERA_OSC)  # el hueco del cajón
        for x in range(x0 + 1, x0 + 7):
            lz.p(x, 10, GUADUA if (x + i) % 2 else GUADUA_CLA)
            lz.p(x, 11, GUADUA_OSC if x % 3 else GUADUA)
        lz.p(x0 + 2, 9, GUADUA)
        lz.p(x0 + 5, 9, GUADUA_CLA)
        if con_huevos and i != 2:
            lz.rect(x0 + 3, 8, x0 + 4, 10, HUEVO)
            lz.p(x0 + 3, 8, HUEVO_CLA)
            lz.p(x0 + 4, 10, HUEVO_OSC)
        lz.rect(x0 + 7, 4, x0 + 7, 14, MADERA_CLA if i < 3 else MADERA)  # tabla que separa
    lz.rect(0, 12, 31, 14, MADERA)
    lz.rect(0, 12, 31, 12, MADERA_CLA)
    lz.rect(0, 14, 31, 14, MADERA_OSC)
    lz.rect(1, 15, 2, 15, MADERA_OSC)
    lz.rect(29, 15, 30, 15, MADERA_OSC)
    lz.contorno()
    return lz


def nidal():
    """64x16: 2 cuadros de 32x16 (vacío, con huevos)."""
    lz = Lienzo(64, 16)
    for c in range(2):
        lz.pegar(nidal_cuadro(c), c * 32, 0)
    return lz


def comedero_tolva_cuadro(nivel):
    """Comedero de tabla con una tolva de lámina encima, 16x32 (base abajo).
    nivel: 0 vacío, 1 a medias, 2 lleno. El maíz se ve por la ventanita."""
    lz = Lienzo(16, 32, 95 + nivel)
    # tolva de lámina: ancha arriba y en embudo abajo
    lz.rect(3, 3, 12, 16, BLANCO_SOMBRA)
    lz.rect(3, 3, 12, 3, BLANCO)
    lz.rect(3, 4, 3, 16, VIDRIO_BRILLO)
    lz.rect(11, 4, 12, 16, PARED_INT_OSC)
    for i, y in enumerate(range(17, 21)):
        lz.rect(4 + i // 2, y, 11 - i // 2, y, BLANCO_SOMBRA)
        lz.p(4 + i // 2, y, VIDRIO_BRILLO)
        lz.p(11 - i // 2, y, PARED_INT_OSC)
    lz.rect(2, 2, 13, 2, PARED_INT_OSC)  # la tapa
    lz.rect(5, 1, 10, 1, PARED_INT_OSC)
    # ventanita con el maíz adentro
    lz.rect(6, 6, 9, 14, VIDRIO)
    lleno_desde = {0: 15, 1: 11, 2: 7}[nivel]
    for y in range(lleno_desde, 15):
        for x in range(6, 10):
            lz.p(x, y, AMARILLO if (x + y) % 3 else MAIZ_OSC)
    lz.p(6, 6, VIDRIO_BRILLO)
    for y in (4, 15):
        lz.p(4, y, CONTORNO)  # remaches
        lz.p(10, y, CONTORNO)
    # canoa de madera abajo
    lz.rect(1, 22, 14, 28, MADERA)
    lz.rect(1, 22, 14, 22, MADERA_CLA)
    lz.rect(2, 23, 13, 24, MADERA_OSC)
    lz.rect(1, 28, 14, 28, MADERA_OSC)
    for x in (2, 13):
        lz.rect(x, 28, x, 29, MADERA_OSC)
    lz.rect(5, 21, 10, 21, PARED_INT_OSC)  # la boca de la tolva
    if nivel:
        for x in range(2, 14):
            lz.p(x, 23, AMARILLO if x % 3 else MAIZ_OSC)
            if nivel == 2:
                lz.p(x, 22, MAIZ_OSC if x % 2 else AMARILLO)
    lz.contorno()
    return lz


def comedero_tolva():
    """48x32: 3 cuadros de 16x32 (vacío, a medias, lleno)."""
    lz = Lienzo(48, 32)
    for nivel in range(3):
        lz.pegar(comedero_tolva_cuadro(nivel), nivel * 16, 0)
    return lz


def bebedero_flotador_cuadro(lleno):
    """El bebedero de barro de siempre con la cajita del flotador en una esquina,
    la bola naranja y la manguera que sale por la izquierda. 16x16."""
    lz = Lienzo(T, T, 98 + lleno)
    elipse_simple(lz, 8.5, 11.5, 6.5, 3.5, TEJA_OSC, TEJA)
    elipse_simple(lz, 8.5, 10.5, 5, 2, (110, 70, 48), (128, 84, 58))
    if lleno:
        elipse_simple(lz, 8.5, 10.5, 4.5, 1.6, AGUA_OSC, AGUA)
        lz.p(7, 10, ESPUMA)
    else:
        elipse_simple(lz, 9.5, 11, 2.5, 0.9, AGUA_OSC, AGUA)
    # cajita del flotador, arriba a la derecha
    lz.rect(11, 4, 15, 9, BLANCO_SOMBRA)
    lz.rect(11, 4, 15, 4, BLANCO)
    lz.rect(15, 5, 15, 9, PARED_INT_OSC)
    bola_y = 8 if lleno else 9
    lz.rect(12, bola_y, 13, bola_y + 1, NARANJA)
    lz.p(12, bola_y, AMARILLO)
    lz.contorno()
    # la manguera va después del contorno: es un trazo de 1 px
    lz.rect(0, 7, 9, 7, CONTORNO)
    return lz


def bebedero_flotador():
    """32x16: 2 cuadros (con poca agua, lleno)."""
    lz = Lienzo(32, 16)
    for c in range(2):
        lz.pegar(bebedero_flotador_cuadro(c), c * 16, 0)
    return lz


def icono_nidal(lz, ox, oy):
    """Dos cajones de nidal con un huevo en la paja."""
    lz.rect(ox + 1, oy + 4, ox + 14, oy + 13, MADERA)
    lz.rect(ox + 1, oy + 4, ox + 14, oy + 4, MADERA_CLA)
    for x0 in (2, 9):
        lz.rect(ox + x0, oy + 6, ox + x0 + 4, oy + 10, MADERA_OSC)
        lz.rect(ox + x0, oy + 10, ox + x0 + 4, oy + 10, GUADUA)
        lz.p(ox + x0 + 1, oy + 9, GUADUA_CLA)
    lz.rect(ox + 10, oy + 8, ox + 11, oy + 9, HUEVO)
    lz.p(ox + 10, oy + 8, HUEVO_CLA)
    lz.rect(ox + 7, oy + 5, ox + 8, oy + 13, MADERA_CLA)
    lz.rect(ox + 1, oy + 11, ox + 14, oy + 13, MADERA)
    lz.rect(ox + 1, oy + 11, ox + 14, oy + 11, MADERA_CLA)


def icono_tolva(lz, ox, oy):
    """La tolva de lámina con la ventanita de maíz."""
    lz.rect(ox + 4, oy + 1, ox + 11, oy + 11, BLANCO_SOMBRA)
    lz.rect(ox + 4, oy + 1, ox + 11, oy + 1, BLANCO)
    lz.rect(ox + 4, oy + 2, ox + 4, oy + 11, VIDRIO_BRILLO)
    lz.rect(ox + 10, oy + 2, ox + 11, oy + 11, PARED_INT_OSC)
    lz.rect(ox + 6, oy + 4, ox + 8, oy + 9, VIDRIO)
    lz.rect(ox + 6, oy + 6, ox + 8, oy + 9, AMARILLO)
    lz.p(ox + 7, oy + 7, MAIZ_OSC)
    lz.rect(ox + 2, oy + 12, ox + 13, oy + 14, MADERA)
    lz.rect(ox + 2, oy + 12, ox + 13, oy + 12, AMARILLO)


def icono_flotador(lz, ox, oy):
    """El kit del flotador: la bola naranja con su varilla y un rollo de manguera."""
    elipse_simple(lz, ox + 9, oy + 10, 5, 4, CONTORNO, VIDRIO)
    elipse_simple(lz, ox + 9, oy + 10, 2.4, 1.6, (0, 0, 0, 0), (0, 0, 0, 0))
    lz.p(ox + 7, oy + 7, VIDRIO_BRILLO)
    lz.p(ox + 6, oy + 8, VIDRIO_BRILLO)
    linea(lz, ox + 3, oy + 6, ox + 8, oy + 2, BLANCO_SOMBRA)
    elipse_simple(lz, ox + 3.5, oy + 4.5, 2.4, 2.4, (200, 110, 30), NARANJA)
    lz.p(ox + 2, oy + 3, AMARILLO)


def icono_cuajada(lz, ox, oy):
    """Un bloque de cuajada blanca y blandita sobre una hoja de plátano."""
    elipse_simple(lz, ox + 7.5, oy + 11, 7, 3.4, PASTO_OSC, PASTO)
    linea(lz, ox + 2, oy + 12, ox + 13, oy + 10, PASTO_OSC)
    lz.rect(ox + 4, oy + 5, ox + 11, oy + 11, BLANCO)
    lz.rect(ox + 5, oy + 4, ox + 10, oy + 4, BLANCO)
    lz.rect(ox + 10, oy + 5, ox + 11, oy + 11, BLANCO_SOMBRA)
    lz.rect(ox + 4, oy + 11, ox + 11, oy + 11, BLANCO_SOMBRA)
    lz.p(ox + 6, oy + 7, BLANCO_SOMBRA)  # huequitos del suero
    lz.p(ox + 8, oy + 9, BLANCO_SOMBRA)
    lz.p(ox + 5, oy + 5, (250, 248, 242))


def icono_cuajo(lz, ox, oy):
    """Frasquito de cuajo con tapa de corcho y etiqueta amarilla."""
    lz.rect(ox + 5, oy + 5, ox + 10, oy + 14, VIDRIO_BRILLO)
    lz.rect(ox + 6, oy + 6, ox + 9, oy + 13, ESPUMA)
    lz.rect(ox + 9, oy + 6, ox + 10, oy + 14, VIDRIO)
    lz.rect(ox + 6, oy + 3, ox + 9, oy + 4, VIDRIO_BRILLO)
    lz.rect(ox + 6, oy + 1, ox + 9, oy + 2, MADERA_CLA)
    lz.p(ox + 9, oy + 2, MADERA)
    lz.rect(ox + 5, oy + 8, ox + 10, oy + 11, AMARILLO)
    lz.rect(ox + 6, oy + 9, ox + 9, oy + 9, MADERA_OSC)
    lz.rect(ox + 6, oy + 10, ox + 8, oy + 10, MADERA)
    lz.p(ox + 6, oy + 6, BLANCO)


def icono_ahumador(lz, ox, oy):
    """Ahumador de apicultor: tarro de lata con pico, fuelle de cuero y humito."""
    # Fuelle de cuero (atrás, a la izquierda)
    lz.rect(ox + 1, oy + 8, ox + 4, oy + 14, MADERA)
    lz.rect(ox + 2, oy + 9, ox + 3, oy + 13, (176, 110, 64))
    for y in (10, 12):
        lz.p(ox + 2, oy + y, MADERA_OSC)
    # Tarro de lata
    lz.rect(ox + 5, oy + 6, ox + 11, oy + 14, (170, 176, 184))
    lz.rect(ox + 10, oy + 6, ox + 11, oy + 14, (130, 136, 146))
    lz.rect(ox + 6, oy + 7, ox + 6, oy + 13, (220, 224, 230))
    lz.rect(ox + 5, oy + 10, ox + 11, oy + 10, (130, 136, 146))
    # Tapa con pico
    lz.rect(ox + 6, oy + 4, ox + 10, oy + 5, (130, 136, 146))
    lz.rect(ox + 9, oy + 2, ox + 10, oy + 3, (170, 176, 184))
    # Humo
    for x, y in ((11, 1), (12, 0), (13, 1), (13, 0)):
        lz.p(ox + x, oy + y, (226, 226, 222))


def icono_miel(lz, ox, oy):
    """Frasco de miel de abejas con tapa de tela a cuadros y un chorrito."""
    MIEL, MIEL_OSC, MIEL_CLA = (232, 150, 30), (184, 100, 26), (252, 204, 90)
    lz.rect(ox + 3, oy + 6, ox + 12, oy + 14, MIEL)
    lz.rect(ox + 10, oy + 7, ox + 12, oy + 14, MIEL_OSC)
    lz.rect(ox + 4, oy + 7, ox + 5, oy + 12, MIEL_CLA)
    lz.p(ox + 4, oy + 7, BLANCO)
    # Tapa de tela roja a cuadros, amarrada
    lz.rect(ox + 2, oy + 3, ox + 13, oy + 5, (200, 50, 50))
    for x in range(2, 14, 2):
        lz.p(ox + x, oy + 4, BLANCO)
    lz.rect(ox + 3, oy + 5, ox + 12, oy + 5, MADERA_OSC)
    lz.p(ox + 2, oy + 6, (200, 50, 50))
    lz.p(ox + 13, oy + 6, (200, 50, 50))
    # Etiqueta con una abejita
    lz.rect(ox + 6, oy + 9, ox + 9, oy + 12, BLANCO)
    lz.p(ox + 7, oy + 10, (40, 32, 30))
    lz.p(ox + 8, oy + 10, AMARILLO)
    lz.p(ox + 7, oy + 11, AMARILLO)
    lz.p(ox + 8, oy + 11, (40, 32, 30))


# ---------------------------------------------------------------- ronda 4
METAL, METAL_OSC, METAL_FILO = (170, 176, 184), (140, 146, 156), (220, 224, 230)


def puerta_gallinero_cuadro(cerrada):
    """La puertica del gallinero (gallinero() de arte_mundo.py) vista encima del
    hueco oscuro. 20x13: el hueco va en x 9..16, y 1..11 (en el gallinero empieza
    en (1, 26)). Abierta, la hoja queda de canto a la izquierda del hueco; cerrada,
    tapa el hueco con sus tablas, travesaños y la aldaba de lata."""
    lz = Lienzo(20, 13, 150 + cerrada)
    if cerrada:
        for x in range(9, 17):
            lz.rect(x, 1, x, 11, MADERA_CLA if x % 3 == 0 else MADERA)
        lz.rect(16, 1, 16, 11, MADERA_OSC)
        lz.rect(9, 2, 16, 2, MADERA_OSC)
        lz.rect(9, 10, 16, 10, MADERA_OSC)
        for i in range(6):
            lz.p(10 + i, 9 - i, MADERA_OSC)
        lz.rect(14, 5, 15, 5, METAL)
        lz.p(15, 6, METAL_OSC)
    else:
        # la hoja abierta hacia afuera, de canto: angosta y con la luz en el filo
        lz.rect(5, 1, 8, 11, MADERA)
        lz.rect(5, 1, 5, 11, MADERA_CLA)
        lz.rect(8, 1, 8, 11, MADERA_OSC)
        lz.rect(5, 2, 8, 2, MADERA_OSC)
        lz.rect(5, 10, 8, 10, MADERA_OSC)
        lz.p(6, 6, METAL)
    lz.contorno()
    return lz


def puerta_gallinero():
    """40x13: 2 cuadros (abierta, cerrada). La usa puerta_gallinero.tscn."""
    lz = Lienzo(40, 13)
    for c in range(2):
        lz.pegar(puerta_gallinero_cuadro(c), c * 20, 0)
    return lz


def icono_machete(lz, ox, oy):
    """Machete de monte: hoja larga de lata, un poco curva, con el filo claro
    abajo y el cabo de madera con sus remaches."""
    # hoja: de (5, 10) a la punta en (14, 1), ancha de 2 a 3 px
    for i in range(10):
        x, y = ox + 5 + i, oy + 10 - i
        lz.p(x, y, METAL)
        lz.p(x, y - 1, METAL_OSC if i > 1 else METAL)
        lz.p(x + 1, y, METAL_FILO)
        if 3 <= i <= 7:
            lz.p(x - 1, y - 1, METAL_OSC)
    lz.p(ox + 15, oy + 1, METAL_FILO)
    lz.p(ox + 14, oy + 0, METAL)
    # guarda y cabo
    lz.rect(ox + 4, oy + 10, ox + 6, oy + 11, MADERA_OSC)
    for i in range(4):
        lz.p(ox + 1 + i, oy + 14 - i, MADERA if i % 2 else MADERA_CLA)
        lz.p(ox + 2 + i, oy + 14 - i, MADERA_OSC)
    lz.p(ox + 2, oy + 13, AMARILLO)
    lz.p(ox + 4, oy + 11, AMARILLO)


# ---------------------------------------------------------------- libreta de campo
CREMA = (239, 226, 195)  # el de la tienda (tienda.gd) y las hojas de la libreta
ANCHO_LIBRETA, ALTO_LIBRETA = 432, 280  # abierta; cada página de 208x272
BORDE_TAPA = 4
LOMO = 8
PESTANA = (20, 48)


def mezcla(a, b, t):
    """El color que queda de poner b encima de a con opacidad t (0 a 1)."""
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


CUADRICULA = mezcla(CREMA, BLANCO_SOMBRA, 0.45)
SOMBRA_HOJA = mezcla(CREMA, PARED_INT_OSC, 0.5)
CAFE = mezcla(CREMA, MADERA_CLA, 0.45)
CAFE_SUAVE = mezcla(CREMA, MADERA_CLA, 0.18)


def hoja_de_papel(lz, x0, y0, x1, y1, ox=0, oy=0):
    """Papel crema con cuadrícula de 8 px. (ox, oy) es el origen de la cuadrícula."""
    lz.rect(x0, y0, x1, y1, CREMA)
    for x in range(x0, x1 + 1):
        if (x - ox) % 8 == 0:
            lz.rect(x, y0, x, y1, CUADRICULA)
    for y in range(y0, y1 + 1):
        if (y - oy) % 8 == 0:
            lz.rect(x0, y, x1, y, CUADRICULA)


def mancha_cafe(lz, cx, cy, r):
    """El aro que deja un pocillo de café: más oscuro en el borde, irregular."""
    for y in range(cy - r - 1, cy + r + 2):
        for x in range(cx - r - 1, cx + r + 2):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if r - 1.5 <= d <= r and lz.azar.random() < 0.85:
                lz.p(x, y, CAFE)
            elif d < r - 1.5 and lz.azar.random() < 0.5:
                lz.p(x, y, CAFE_SUAVE)


def borde_cuero(lz, x0, y0, x1, y1):
    """Tapa de cuero de 4 px alrededor del rectángulo, con la costura punteada."""
    for i, c in enumerate((CONTORNO, MADERA, MADERA_OSC, MADERA_OSC)):
        lz.rect(x0 + i, y0 + i, x1 - i, y0 + i, c)
        lz.rect(x0 + i, y1 - i, x1 - i, y1 - i, c)
        lz.rect(x0 + i, y0 + i, x0 + i, y1 - i, c)
        lz.rect(x1 - i, y0 + i, x1 - i, y1 - i, c)
    lz.rect(x0 + 1, y0 + 1, x1 - 1, y0 + 1, MADERA_CLA)  # luz arriba a la izquierda
    lz.rect(x0 + 1, y0 + 1, x0 + 1, y1 - 1, MADERA_CLA)
    for x in range(x0 + 3, x1 - 2):
        if (x - x0) % 4 < 2:
            lz.p(x, y0 + 2, MADERA_CLA)
            lz.p(x, y1 - 2, MADERA_CLA)
    for y in range(y0 + 3, y1 - 2):
        if (y - y0) % 4 < 2:
            lz.p(x0 + 2, y, MADERA_CLA)
            lz.p(x1 - 2, y, MADERA_CLA)


def libreta_9():
    """La libreta en 9 partes para un NinePatchRect: 48x48 con márgenes de 12 px
    (4 de cuero y 8 de papel). El centro, de 24x24, se puede repetir (tile) y la
    cuadrícula casa. La mancha de café va en la esquina de abajo a la derecha."""
    lz = Lienzo(48, 48, 120)
    hoja_de_papel(lz, 4, 4, 43, 43, 4, 4)
    mancha_cafe(lz, 38, 38, 4)
    borde_cuero(lz, 0, 0, 47, 47)
    return lz


def lomo(lz, x0, y0, y1):
    """El pliegue del centro: las hojas se oscurecen hasta el cuero del lomo."""
    for i, c in enumerate((SOMBRA_HOJA, PARED_INT_OSC, MADERA, MADERA_OSC, MADERA_OSC, MADERA, PARED_INT_OSC, SOMBRA_HOJA)):
        lz.rect(x0 + i, y0, x0 + i, y1, c)
    for y in range(y0 + 6, y1 - 4, 16):
        lz.rect(x0 + 3, y, x0 + 4, y + 3, MADERA_CLA)  # el hilo de la costura


def libreta_abierta():
    """La libreta abierta completa, 432x280 (lo de la ficha): tapa de 4 px, dos
    páginas de 208x272 y el lomo de 8 px en el centro."""
    lz = Lienzo(ANCHO_LIBRETA, ALTO_LIBRETA, 121)
    medio = BORDE_TAPA + 208
    hoja_de_papel(lz, BORDE_TAPA, BORDE_TAPA, ANCHO_LIBRETA - 5, ALTO_LIBRETA - 5, BORDE_TAPA, BORDE_TAPA)
    for i, c in enumerate((SOMBRA_HOJA, CUADRICULA)):  # sombra suave junto al lomo
        lz.rect(medio - 1 - i, BORDE_TAPA, medio - 1 - i, ALTO_LIBRETA - 5, c)
        lz.rect(medio + LOMO + i, BORDE_TAPA, medio + LOMO + i, ALTO_LIBRETA - 5, c)
    lomo(lz, medio, BORDE_TAPA, ALTO_LIBRETA - 5)
    mancha_cafe(lz, 396, 248, 11)
    borde_cuero(lz, 0, 0, ANCHO_LIBRETA - 1, ALTO_LIBRETA - 1)
    return lz


def hoja_que_pasa(lz, x_lomo, x_punta, y_arriba, y_abajo, levanta):
    """Una hoja en el aire: va del lomo a la punta (a la izquierda o a la derecha),
    y en la punta sube [levanta] px por la perspectiva."""
    paso = 1 if x_punta > x_lomo else -1
    largo = abs(x_punta - x_lomo)
    for i in range(largo + 1):
        x = x_lomo + i * paso
        t = i / max(largo, 1)
        y0 = round(y_arriba - levanta * t)
        y1 = round(y_abajo - levanta * t * 0.4)
        c = SOMBRA_HOJA if i < 4 else CUADRICULA if i < 7 else BLANCO if largo - i < 3 else CREMA
        lz.rect(x, y0, x, y1, c)
        lz.p(x, y0, CONTORNO)
        lz.p(x, y1, CONTORNO)
    xf = x_punta
    lz.rect(xf, round(y_arriba - levanta), xf, round(y_abajo - levanta * 0.4), CONTORNO)


def libreta_pagina():
    """Pasar página: 4 cuadros de 432x280 (40 ms cada uno). La hoja de la derecha
    se levanta, se para en el lomo, cae a la izquierda y se asienta."""
    base = libreta_abierta()
    lz = Lienzo(4 * ANCHO_LIBRETA, ALTO_LIBRETA)
    medio = BORDE_TAPA + 208 + LOMO // 2
    arriba, abajo = BORDE_TAPA + 1, ALTO_LIBRETA - 6
    for c, (punta, levanta) in enumerate(((medio + 180, 6), (medio + 40, 18), (medio - 90, 12), (medio - 190, 4))):
        cuadro = Lienzo(ANCHO_LIBRETA, ALTO_LIBRETA)
        cuadro.pegar(base, 0, 0)
        if c == 0:  # la esquina de abajo se dobla
            for i in range(22):
                cuadro.rect(ANCHO_LIBRETA - 6 - i, abajo - 21 + i, ANCHO_LIBRETA - 6, abajo - 21 + i, SOMBRA_HOJA)
                cuadro.p(ANCHO_LIBRETA - 6 - i, abajo - 21 + i, CONTORNO)
        hoja_que_pasa(cuadro, medio, punta, arriba, abajo, levanta)
        lz.pegar(cuadro, c * ANCHO_LIBRETA, 0)
    return lz


def tapa_cerrada(lz, x0, y0, x1, y1):
    """La tapa de cuero por fuera, con el resorte que la cierra."""
    lz.rect(x0, y0, x1, y1, MADERA)
    for _ in range(60):
        lz.p(lz.azar.randint(x0 + 6, x1 - 6), lz.azar.randint(y0 + 6, y1 - 6), MADERA_OSC)
    borde_cuero(lz, x0, y0, x1, y1)
    lz.rect(x0 + 5, y0 + 4, x0 + 5, y1 - 4, MADERA_CLA)
    xr = x1 - 22
    lz.rect(xr, y0, xr + 5, y1, MADERA_OSC)  # el resorte
    lz.rect(xr, y0, xr, y1, CONTORNO)
    lz.rect(xr + 5, y0, xr + 5, y1, CONTORNO)
    cx, cy = (x0 + xr) // 2, y0 + 70
    lz.rect(cx - 36, cy - 14, cx + 36, cy + 14, CREMA)  # la etiqueta
    lz.rect(cx - 36, cy - 14, cx + 36, cy - 14, CONTORNO)
    lz.rect(cx - 36, cy + 14, cx + 36, cy + 14, CONTORNO)
    lz.rect(cx - 36, cy - 14, cx - 36, cy + 14, CONTORNO)
    lz.rect(cx + 36, cy - 14, cx + 36, cy + 14, CONTORNO)
    for y in (cy - 5, cy + 3):
        lz.rect(cx - 28, y, cx + 28, y, CUADRICULA)


def libreta_abrir():
    """Abrir: 3 cuadros de 432x280 (60 ms cada uno): cerrada (la tapa sobre la
    mitad derecha), a medio abrir (la tapa parada, en perspectiva) y abierta.
    Para cerrar, los mismos al revés."""
    lz = Lienzo(3 * ANCHO_LIBRETA, ALTO_LIBRETA, 122)
    mitad = ANCHO_LIBRETA // 2
    cerrada = Lienzo(ANCHO_LIBRETA, ALTO_LIBRETA, 123)
    cerrada.rect(mitad + 2, 3, ANCHO_LIBRETA - 2, ALTO_LIBRETA - 2, BLANCO_SOMBRA)  # canto de las hojas
    tapa_cerrada(cerrada, mitad - 4, 0, ANCHO_LIBRETA - 4, ALTO_LIBRETA - 4)
    lz.pegar(cerrada, 0, 0)
    media = Lienzo(ANCHO_LIBRETA, ALTO_LIBRETA, 124)
    abierta = libreta_abierta()
    media.img.paste(abierta.img.crop((mitad, 0, ANCHO_LIBRETA, ALTO_LIBRETA)), (mitad, 0))
    media.px = media.img.load()
    for i in range(110):  # la tapa por dentro, angosta por la perspectiva
        x = mitad - 1 - i
        t = i / 109
        y0, y1 = round(4 - 10 * t), round(ALTO_LIBRETA - 4 + 6 * t)
        media.rect(x, max(y0, 0), x, min(y1, ALTO_LIBRETA - 1), MADERA_OSC if t < 0.9 else MADERA)
        media.p(x, max(y0, 0), CONTORNO)
        media.p(x, min(y1, ALTO_LIBRETA - 1), CONTORNO)
    media.rect(mitad - 110, 0, mitad - 110, ALTO_LIBRETA - 1, CONTORNO)
    lz.pegar(media, ANCHO_LIBRETA, 0)
    lz.pegar(abierta, 2 * ANCHO_LIBRETA, 0)
    return lz


# Glifos de 7x7 de las pestañas ("#" = dibujo, "." = sombra del dibujo)
GLIFOS_PESTANA = {
    "animales": ("..##...", ".####..", "######.", "######.", "######.", ".####..", "..##..."),
    "cultivos": ("...#...", ".#.#.#.", "##.#.##", ".#.#.#.", "...#...", "...#...", "..###.."),
    "vecinos": ("..##...", ".####..", ".####..", "..##...", ".####..", "######.", "######."),
    "notas": (".....##", "....###", "...###.", "..###..", ".###...", "##.....", "#......"),
}
PESTANAS = (
    ("animales", TEJA, TEJA_OSC, TEJA_CLA, CREMA),
    ("cultivos", PASTO, PASTO_OSC, PASTO_CLA, CREMA),
    ("vecinos", AZUL_PUERTA, AZUL_PUERTA_OSC, VIDRIO_BRILLO, CREMA),
    ("notas", AMARILLO, (214, 170, 40), (250, 226, 130), MADERA_OSC),
)


def pestana(lz, ox, oy, colores, ancho):
    """Una pestaña de cartulina que sale por la derecha de la libreta."""
    nombre, base, osc, cla, tinta = colores
    alto = PESTANA[1]
    lz.rect(ox, oy, ox + ancho - 1, oy + alto - 1, base)
    lz.rect(ox, oy + 1, ox + ancho - 2, oy + 1, cla)
    lz.rect(ox + ancho - 2, oy + 2, ox + ancho - 2, oy + alto - 2, osc)
    lz.rect(ox, oy + alto - 2, ox + ancho - 2, oy + alto - 2, osc)
    lz.rect(ox, oy, ox + ancho - 2, oy, CONTORNO)
    lz.rect(ox, oy + alto - 1, ox + ancho - 2, oy + alto - 1, CONTORNO)
    lz.rect(ox + ancho - 1, oy + 1, ox + ancho - 1, oy + alto - 2, CONTORNO)
    lz.p(ox + ancho - 1, oy, (0, 0, 0, 0))  # esquinas redondeadas
    lz.p(ox + ancho - 1, oy + alto - 1, (0, 0, 0, 0))
    glifo = GLIFOS_PESTANA[nombre]
    gx, gy = ox + (ancho - 7) // 2, oy + (alto - 7) // 2
    for y, fila in enumerate(glifo):
        for x, ch in enumerate(fila):
            if ch == "#":
                lz.p(gx + x, gy + y, tinta)


def libreta_pestanas():
    """80x96: las 4 pestañas de 20x48 (animales, cultivos, vecinos, notas). Fila 0
    normal (16 px de cartulina y 4 transparentes); fila 1 la elegida, que sobresale
    los 4 px más. El borde izquierdo va pegado a la tapa."""
    lz = Lienzo(4 * PESTANA[0], 2 * PESTANA[1])
    for i, colores in enumerate(PESTANAS):
        pestana(lz, i * PESTANA[0], 0, colores, PESTANA[0] - 4)
        pestana(lz, i * PESTANA[0], PESTANA[1], colores, PESTANA[0])
    return lz


# Íconos de 8x8 ("#" color, "+" brillo, "-" sombra); el contorno se pone solo.
ICONOS_LIBRETA = (
    ("bien", PASTO, PASTO_CLA, PASTO_OSC, ("........", "..###...", ".#+###..", ".#####..", ".####-..", "..#--...", "........", "........")),
    ("atencion", AMARILLO, (250, 226, 130), (214, 170, 40), ("........", "...##...", "...+#...", "...#-...", "........", "...##...", "........", "........")),
    ("enferma", ROJO, FRESA_CLA, TEJA_OSC, ("........", "...##...", "...##...", ".#+####.", ".#####-.", "...#-...", "...#-...", "........")),
    ("corazon_lleno", ROJO, FRESA_CLA, TEJA_OSC, ("........", ".##.##..", ".+####..", ".####-..", "..##-...", "...-....", "........", "........")),
    ("corazon_vacio", BLANCO_SOMBRA, BLANCO, PARED_INT_OSC, ("........", ".##.##..", ".+####..", ".####-..", "..##-...", "...-....", "........", "........")),
    ("gota", AGUA, AGUA_CLA, AGUA_OSC, ("........", "...#....", "..##....", ".#+##...", ".####...", "..#-....", "........", "........")),
    ("espiga", AMARILLO, (250, 226, 130), (214, 170, 40), ("........", "....#+..", "...#+#..", "...+#-..", "..#+#...", "..-#....", ".-......", "........")),
)


def libreta_iconos():
    """56x8: bien, atención, enferma, corazón lleno, corazón vacío, gota, espiga."""
    lz = Lienzo(8 * len(ICONOS_LIBRETA), 8)
    for i, (_nombre, base, luz, sombra, filas) in enumerate(ICONOS_LIBRETA):
        sub = Lienzo(8, 8)
        for y, fila in enumerate(filas):
            for x, ch in enumerate(fila):
                c = {"#": base, "+": luz, "-": sombra}.get(ch)
                if c:
                    sub.p(x, y, c)
        sub.contorno()
        lz.pegar(sub, i * 8, 0)
    return lz


VECINOS = ("aurelio", "camila", "efrain", "fernando", "ines", "julian", "lucia",
           "marleny", "mateo", "rosalba", "ruperta", "saldana", "yeison")


def retratos():
    """Retratos de 16x16 para la libreta, cada uno en su archivo de retratos/:
    las tres gallinas, Lucero y los vecinos (cabeza y hombros de su hoja)."""
    from PIL import Image
    hechos = {}
    gallinas = Image.open(SPRITES / "gallinas.png")
    for fila, color in enumerate(("colorada", "negra", "blanca")):
        hechos[f"gallina_{color}"] = gallinas.crop((0, fila * T, T, fila * T + T))
    hechos["lucero"] = Image.open(SPRITES / "vaca.png").crop((16, 3, 32, 19))
    for vecino in VECINOS:
        hechos[vecino] = Image.open(SPRITES / "personajes" / f"{vecino}.png").crop((0, 0, T, T))
    return hechos


# ---------------------------------------------------------------- lluvia y radio
def lluvia_gota():
    """Gota de lluvia de 2x7, ya inclinada como cae (un poco hacia la izquierda):
    transparente arriba y más fuerte abajo."""
    lz = Lienzo(2, 7)
    for y in range(7):
        x = 1 if y < 4 else 0
        a = 60 + y * 30
        lz.p(x, y, (AGUA_CLA if y < 5 else ESPUMA) + (a,))
    return lz


def lluvia_gota_lejos():
    """Gota de las de atrás, más chica y tenue: 1x4."""
    lz = Lienzo(1, 4)
    for y in range(4):
        lz.p(0, y, AGUA_CLA + (40 + y * 30,))
    return lz


def lluvia_salpicadura():
    """La gotica que rebota al pegar en el suelo: 5x3, se ve un instante."""
    lz = Lienzo(5, 3)
    claro = ESPUMA + (200,)
    for x, y in ((0, 2), (1, 1), (3, 1), (4, 2)):
        lz.p(x, y, claro)
    lz.p(2, 0, AGUA_CLA + (180,))
    lz.p(2, 2, AGUA_CLA + (140,))
    return lz


def radio():
    """Radio de transistores de la abuela, 16x16: caja de madera, parlante de
    rejilla, el dial con la aguja roja, dos perillas y la antena."""
    lz = Lienzo(T, T, 130)
    lz.rect(1, 6, 14, 14, MADERA)
    lz.rect(1, 6, 14, 6, MADERA_CLA)
    lz.rect(1, 7, 1, 14, MADERA_CLA)
    lz.rect(2, 14, 14, 14, MADERA_OSC)
    lz.rect(14, 7, 14, 14, MADERA_OSC)
    lz.rect(3, 8, 8, 12, GUADUA_CLA)  # rejilla del parlante, de tela
    for y in (9, 11):
        lz.rect(3, y, 8, y, GUADUA_OSC)
    lz.rect(10, 8, 12, 9, CREMA)  # el dial
    lz.p(11, 8, ROJO)
    lz.p(11, 9, ROJO)
    lz.p(10, 11, CONTORNO)  # perillas
    lz.p(12, 11, CONTORNO)
    lz.p(10, 12, VIDRIO)
    lz.p(12, 12, VIDRIO)
    lz.rect(2, 15, 3, 15, MADERA_OSC)  # paticas
    lz.rect(12, 15, 13, 15, MADERA_OSC)
    lz.contorno()
    linea(lz, 12, 5, 14, 0, VIDRIO_BRILLO)  # la antena, delgadita (sin contorno)
    lz.p(14, 0, BLANCO)
    return lz


# ---------------------------------------------------------------- notas de la abuela
LAPIZ = VIDRIO + (220,)  # trazo de lápiz
LAPIZ_SUAVE = VIDRIO_BRILLO + (170,)
AGUADA = AGUA_CLA + (110,)  # acuarela aguada encima del lápiz
AGUADA_FUERTE = AGUA + (130,)


def nota_chorrita():
    """El dibujo de la abuela para la nota de la Chorrita, 64x48 sin fondo (va
    sobre la hoja crema): el primer chorro bajando entre piedras hasta un pocito
    y, al lado, una Chorrita (espíritu del agua con forma de gota, una hojita en
    la punta) que se asoma. Lápiz con un poco de acuarela azul."""
    lz = Lienzo(64, 48, 140)
    # pocito abajo
    for x in range(5, 42):
        t = (x - 23.5) / 18.5
        y = round(41 + 3.5 * (1 - t * t) ** 0.5)
        lz.p(x, y, LAPIZ)
        for yy in range(39, y):
            lz.p(x, yy, AGUADA)
    linea(lz, 5, 40, 41, 40, LAPIZ_SUAVE)
    # el chorro, con dos trazos que tiemblan un poco
    for y in range(5, 39):
        x0 = 14 + round(math.sin(y / 3.0) * 0.7)
        x1 = 19 + round(math.sin(y / 2.5 + 1) * 0.7)
        lz.p(x0, y, LAPIZ)
        lz.p(x1, y, LAPIZ_SUAVE)
        for x in range(x0 + 1, x1):
            lz.p(x, y, AGUADA_FUERTE if (y + x) % 5 == 0 else AGUADA)
    for x, y in ((11, 37), (12, 35), (21, 36), (22, 34), (10, 33), (23, 38)):
        lz.p(x, y, LAPIZ_SUAVE)  # salpique
    # piedras de donde sale el agua
    for cx, cy, rx, ry in ((9, 7, 7, 4), (22, 6, 6, 3.5), (6, 16, 5, 5)):
        for i in range(48):
            a = math.pi * 2 * i / 48
            x, y = round(cx + rx * math.cos(a)), round(cy + ry * math.sin(a))
            if not (12 < x < 20 and y > 6):
                lz.p(x, y, LAPIZ)
    for x, y in ((6, 6), (8, 5), (20, 5), (4, 15)):
        lz.p(x, y, LAPIZ_SUAVE)  # rayado de sombra
        lz.p(x + 1, y + 1, LAPIZ_SUAVE)
    # la Chorrita: una gota con cara, bracitos y una hojita en la punta
    cx, base = 48, 38
    for y in range(18, base + 1):
        t = (y - 18) / (base - 18)
        ancho = 7 * (t / 0.7) ** 0.7 if t < 0.7 else 7 * max(0.0, 1 - ((t - 0.7) / 0.34) ** 2) ** 0.5
        x0, x1 = round(cx - ancho), round(cx + ancho)
        lz.p(x0, y, LAPIZ)
        lz.p(x1, y, LAPIZ)
        for x in range(x0 + 1, x1):
            lz.p(x, y, AGUADA)
    linea(lz, cx - 4, base + 1, cx + 4, base + 1, LAPIZ)
    for x, y in ((cx - 3, 26), (cx - 4, 27), (cx - 4, 28)):
        lz.p(x, y, ESPUMA + (230,))  # brillo
    lz.p(cx - 2, 31, CONTORNO)  # ojos
    lz.p(cx + 2, 31, CONTORNO)
    lz.p(cx - 1, 34, LAPIZ)  # sonrisa
    lz.p(cx, 35, LAPIZ)
    lz.p(cx + 1, 34, LAPIZ)
    linea(lz, cx - 7, 32, cx - 10, 28, LAPIZ)  # bracito que saluda
    linea(lz, cx + 7, 33, cx + 9, 36, LAPIZ)
    linea(lz, cx, 18, cx + 3, 14, PASTO_OSC + (220,))  # la hojita
    lz.p(cx + 2, 14, PASTO + (200,))
    lz.p(cx + 3, 15, PASTO + (200,))
    lz.p(cx + 4, 14, PASTO_CLA + (200,))
    for x, y in ((57, 20), (58, 19), (59, 20), (58, 21), (38, 15), (55, 12)):
        lz.p(x, y, LAPIZ_SUAVE)  # chispitas
    return lz


# ---------------------------------------------------------------- íconos
# Filas que se agregan debajo de las 3 de arte_temporal.iconos(). Cada entrada es
# (columna, fila, función). Ver la tabla de docs/arte/ENTREGAS_RONDA2.md.
ICONOS_NUEVOS = [
    (0, 3, icono_platano),
    (1, 3, icono_colino),
    (2, 3, icono_regadera_vacia),
    (3, 3, icono_regadera_zinc),
    (4, 3, icono_regadera_zinc_vacia),
    (5, 3, icono_compost),
    (6, 3, icono_boniga),
    (7, 3, icono_compostera),
    (0, 4, icono_nidal),
    (1, 4, icono_tolva),
    (2, 4, icono_flotador),
    (3, 4, icono_cuajada),
    (4, 4, icono_cuajo),
    (5, 4, icono_ahumador),  # ronda 3: Rect2(80, 64, 16, 16)
    (6, 4, icono_miel),  # ronda 3: Rect2(96, 64, 16, 16)
    (7, 4, icono_machete),  # ronda 4: Rect2(112, 64, 16, 16)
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
    for nombre, lz in barras_agua().items():
        lz.img.save(SPRITES / f"{nombre}.png")
    pila().img.save(SPRITES / "pila.png")
    pila_gota().img.save(SPRITES / "pila_gota.png")
    compostera().img.save(SPRITES / "compostera.png")
    compostera_vapor().img.save(SPRITES / "compostera_vapor.png")
    boniga_suelo().img.save(SPRITES / "boniga.png")
    nidal().img.save(SPRITES / "nidal.png")
    comedero_tolva().img.save(SPRITES / "comedero_tolva.png")
    bebedero_flotador().img.save(SPRITES / "bebedero_flotador.png")
    puerta_gallinero().img.save(SPRITES / "puerta_gallinero.png")
    libreta_9().img.save(SPRITES / "libreta.png")
    libreta_abierta().img.save(SPRITES / "libreta_abierta.png")
    libreta_abrir().img.save(SPRITES / "libreta_abrir.png")
    libreta_pagina().img.save(SPRITES / "libreta_pagina.png")
    libreta_pestanas().img.save(SPRITES / "libreta_pestanas.png")
    libreta_iconos().img.save(SPRITES / "libreta_iconos.png")
    (SPRITES / "retratos").mkdir(exist_ok=True)
    for nombre, img in retratos().items():
        img.save(SPRITES / "retratos" / f"{nombre}.png")
    lluvia_gota().img.save(SPRITES / "lluvia_gota.png")
    lluvia_gota_lejos().img.save(SPRITES / "lluvia_gota_lejos.png")
    lluvia_salpicadura().img.save(SPRITES / "lluvia_salpicadura.png")
    radio().img.save(SPRITES / "radio.png")
    nota_chorrita().img.save(SPRITES / "nota_chorrita.png")
    iconos_completos().img.save(SPRITES / "iconos.png")
    print("Arte de los objetos nuevos generado en", SPRITES)


if __name__ == "__main__":
    main()
