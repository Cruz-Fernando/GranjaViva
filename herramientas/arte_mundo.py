#!/usr/bin/env python3
"""Arte temporal de los mapas del mundo: vereda, pueblo y río.

Usa la paleta y las ayudas de arte_temporal.py para que todo se vea igual.
Genera:
  - assets/tiles/temporal/mundo_temporal.png   (empedrado, pisos, paredes, puente)
  - assets/sprites/temporal/mundo/*.png       (edificios, árboles, arbustos, muebles)
  - assets/sprites/temporal/iconos_mundo.png  (frutas, plantas y peces recogidos)

Los árboles y arbustos que dan fruta vienen en tiras de dos cuadros:
el de la izquierda con fruta y el de la derecha sin fruta.

Uso (desde la raíz del repo):
    python3 herramientas/arte_mundo.py
Después: herramientas/importar_arte_mundo.gd arma el TileSet.
"""

import math

from arte_temporal import (
    SALIDA, T, Lienzo, CONTORNO,
    PASTO, PASTO_OSC, PASTO_CLA, PASTO_BRILLO,
    TIERRA, TIERRA_OSC, TIERRA_CLA,
    AGUA, AGUA_OSC, AGUA_CLA, ESPUMA, ORILLA,
    BLANCO, BLANCO_SOMBRA, TEJA, TEJA_OSC, TEJA_CLA,
    MADERA, MADERA_OSC, MADERA_CLA,
    VERDE_PUERTA, VERDE_PUERTA_OSC, AZUL_PUERTA, AZUL_PUERTA_OSC,
    VIDRIO, VIDRIO_BRILLO, GUADUA, GUADUA_OSC,
    ROJO, ROSADO, AMARILLO, LILA, NARANJA,
    pasto, agua, piso_madera, SOMBRA_SUELO,
)

# ---------------------------------------------------------------- paleta nueva
PIEDRA = (150, 146, 136)
PIEDRA_OSC = (112, 108, 100)
PIEDRA_CLA = (184, 180, 168)
LOSA = (196, 184, 160)
LOSA_OSC = (168, 154, 128)
ARCILLA = (176, 104, 64)
ARCILLA_OSC = (146, 82, 48)
AZUL_CASA = (80, 142, 214)
AZUL_CASA_OSC = (60, 110, 176)
AMARILLO_CASA = (242, 200, 96)
AMARILLO_CASA_OSC = (212, 164, 70)
SALMON = (238, 140, 108)
SALMON_OSC = (204, 108, 84)
VERDE_CASA = (118, 190, 112)
VERDE_CASA_OSC = (86, 152, 92)
BAHAREQUE = (206, 180, 140)
BAHAREQUE_OSC = (176, 150, 112)
MORA = (92, 30, 70)
MORA_CLA = (150, 50, 110)
UCHUVA = (248, 172, 40)
CAPACHO = (214, 196, 140)
GUAYABA = (196, 214, 96)
GUAYABA_ROSA = (238, 140, 140)
TOMATE_ARBOL = (214, 70, 40)
DURAZNO = (250, 160, 90)
DURAZNO_ROJO = (226, 90, 70)
HOJA = (62, 134, 60)
HOJA_OSC = (36, 94, 68)
HOJA_CLA = (122, 174, 66)
NEGRO_SUAVE = (40, 40, 48)

SPRITES = SALIDA / "sprites" / "temporal" / "mundo"


# ---------------------------------------------------------------- letras 3x5
LETRAS = {
    "A": "010101111101101", "B": "110101110101110", "C": "011100100100011",
    "D": "110101101101110", "E": "111100110100111", "G": "011100101101011",
    "I": "111010010010111", "J": "001001001101010", "L": "100100100100111",
    "M": "101111111101101", "N": "110101101101101", "O": "010101101101010",
    "P": "110101110100100", "R": "110101110101101", "S": "011100010001110",
    "T": "111010010010010", "U": "101101101101111", "V": "101101101101010",
    "Ñ": "111000110101101", " ": "000000000000000",
}


def texto(lz, x, y, cadena, color):
    for ch in cadena:
        g = LETRAS[ch]
        for i, bit in enumerate(g):
            if bit == "1":
                lz.p(x + i % 3, y + i // 3, color)
        x += 4


def letrero(lz, cx, y, cadena, fondo=BLANCO, tinta=CONTORNO):
    ancho = len(cadena) * 4 + 5
    x0 = cx - ancho // 2
    lz.rect(x0, y, x0 + ancho - 1, y + 8, MADERA_OSC)
    lz.rect(x0 + 1, y + 1, x0 + ancho - 2, y + 7, fondo)
    texto(lz, x0 + 3, y + 2, cadena, tinta)


# ---------------------------------------------------------------- ayudas
def circulo_lleno(lz, cx, cy, r, base, osc, cla, luz_x=0.6):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            if ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 <= r:
                luz = (x - cx) * luz_x + (y - cy)
                lz.p(x, y, cla if luz < -r * 0.5 else osc if luz > r * 0.5 else base)


def copa(lz, circulos, base, osc, cla, centro):
    cx0, cy0 = centro
    for y in range(lz.alto):
        for x in range(lz.ancho):
            if any(((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 <= r for cx, cy, r in circulos):
                luz = (x - cx0) * 0.6 + (y - cy0)
                if luz < -8 + lz.azar.random() * 4:
                    c = cla
                elif luz > 6 + lz.azar.random() * 4:
                    c = osc
                else:
                    c = base
                lz.p(x, y, c)


def sombra(lz, cx, cy, rx, ry):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                lz.p(x, y, SOMBRA_SUELO)


def frutas(lz, cantidad, zona, dibujo):
    x0, y0, x1, y1 = zona
    puestas = 0
    intentos = 0
    while puestas < cantidad and intentos < 400:
        intentos += 1
        x, y = lz.azar.randint(x0, x1), lz.azar.randint(y0, y1)
        if lz.get(x, y)[3] and lz.get(x + 1, y + 1)[3] and lz.get(x - 1, y)[3]:
            dibujo(lz, x, y)
            puestas += 1


def tira(cuadros):
    """Une cuadros del mismo tamaño en una tira horizontal."""
    ancho, alto = cuadros[0].ancho, cuadros[0].alto
    lz = Lienzo(ancho * len(cuadros), alto)
    for i, c in enumerate(cuadros):
        lz.pegar(c, i * ancho, 0)
    return lz


# ---------------------------------------------------------------- tiles
N, E, S, O = 1, 2, 4, 8


def empedrado(lz, ox, oy, mascara):
    lz.rect(ox, oy, ox + 15, oy + 15, PIEDRA_OSC)
    # Piedras redondeadas en filas desfasadas
    for fila, y in enumerate((0, 5, 10)):
        desfase = 3 if fila % 2 else 0
        for x in range(-desfase, 16, 6):
            for dy in range(5):
                for dx in range(6):
                    if (dx in (0, 5) and dy in (0, 4)) or dx == 5 or dy == 4:
                        continue
                    c = PIEDRA_CLA if dy == 0 or dx == 0 else PIEDRA
                    if lz.azar.random() < 0.08:
                        c = (164, 158, 146)
                    px, py = x + dx, y + dy
                    if 0 <= px < 16 and py < 16:
                        lz.p(ox + px, oy + py, c)
    for lado in (N, S, E, O):
        if mascara & lado:
            continue
        for i in range(16):
            prof = lz.azar.choice((1, 2, 2))
            for d in range(prof + 1):
                x, y = {N: (i, d), S: (i, 15 - d), E: (15 - d, i), O: (d, i)}[lado]
                lz.p(ox + x, oy + y, PIEDRA_OSC if d == prof else lz.azar.choice((PASTO, PASTO, PASTO_OSC)))


def losas(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, LOSA, (LOSA_OSC,), 0.06)
    for i in (0, 8):
        lz.rect(ox, oy + i, ox + 15, oy + i, LOSA_OSC)
        lz.rect(ox + i + (4 if i else 0), oy, ox + i + (4 if i else 0), oy + 15, LOSA_OSC)


def baldosa(lz, ox, oy, a, b, ajedrez):
    for y in range(16):
        for x in range(16):
            if ajedrez:
                c = a if ((x // 4) + (y // 4)) % 2 == 0 else b
            else:
                c = b if x % 8 == 0 or y % 8 == 0 else a
            lz.p(ox + x, oy + y, c)


def pirca(lz, ox, oy):
    """Muro bajo de piedra pegada con barro."""
    pasto(lz, ox, oy, 1)
    lz.rect(ox, oy + 4, ox + 15, oy + 15, (120, 100, 76))
    for fila, y in enumerate((4, 8, 12)):
        for x in range(-2 * (fila % 2), 16, 5):
            lz.rect(ox + max(x, 0), oy + y, ox + min(x + 3, 15), oy + y + 2, PIEDRA)
            lz.rect(ox + max(x, 0), oy + y, ox + min(x + 3, 15), oy + y, PIEDRA_CLA)
    lz.rect(ox, oy + 3, ox + 15, oy + 3, CONTORNO)


def piedras_agua(lz, ox, oy):
    agua(lz, ox, oy, N | E | S | O)
    for cx, cy, r in ((5, 6, 3.5), (11, 10, 3)):
        circulo_lleno(lz, ox + cx, oy + cy, r, PIEDRA, PIEDRA_OSC, PIEDRA_CLA)
        lz.rect(ox + int(cx - r), oy + int(cy + r), ox + int(cx + r), oy + int(cy + r), ESPUMA)


def cascajo(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, (176, 160, 130), (PIEDRA, PIEDRA_CLA, TIERRA_OSC), 0.35)


def derrumbe(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, TIERRA_OSC, (TIERRA, (120, 84, 50)), 0.3)
    for cx, cy, r in ((4, 5, 3), (11, 4, 2.5), (8, 11, 3.5), (2, 13, 2)):
        circulo_lleno(lz, ox + cx, oy + cy, r, PIEDRA, PIEDRA_OSC, PIEDRA_CLA)


def arcilla(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, ARCILLA, (ARCILLA_OSC, (190, 120, 76)), 0.18)


def pared(lz, ox, oy, alta, color, osc, zocalo):
    lz.ruido(ox, oy, ox + 15, oy + 15, color, (osc,), 0.08)
    if alta:
        lz.rect(ox, oy, ox + 15, oy + 3, MADERA_OSC)
        lz.rect(ox, oy + 1, ox + 15, oy + 1, MADERA)
    else:
        lz.rect(ox, oy + 11, ox + 15, oy + 15, zocalo)
        lz.rect(ox, oy + 11, ox + 15, oy + 11, CONTORNO)
        lz.rect(ox, oy + 15, ox + 15, oy + 15, CONTORNO)


def tablon_oscuro(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, MADERA, (MADERA_OSC,), 0.15)
    for x in range(0, 16, 4):
        lz.rect(ox + x + 3, oy, ox + x + 3, oy + 15, MADERA_OSC)
        corte = (x * 7) % 16
        lz.rect(ox + x, oy + corte, ox + x + 2, oy + corte, MADERA_OSC)


def tapete_fique(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, (196, 160, 100), ((170, 134, 80),), 0.2)
    for y in range(2, 14, 3):
        lz.rect(ox + 1, oy + y, ox + 14, oy + y, (170, 134, 80))
    lz.rect(ox + 1, oy + 7, ox + 14, oy + 8, ROJO)


def puente(lz, ox, oy, parte):
    """Puente de piedra que cruza el río de este a oeste."""
    if parte == "tablero":
        lz.ruido(ox, oy, ox + 15, oy + 15, LOSA, (LOSA_OSC, PIEDRA_CLA), 0.12)
        for x in (0, 8):
            lz.rect(ox + x, oy, ox + x, oy + 15, LOSA_OSC)
        return
    agua(lz, ox, oy, N | E | S | O)
    y0 = 6 if parte == "norte" else 0
    lz.rect(ox, oy + y0, ox + 15, oy + y0 + 9, PIEDRA)
    lz.rect(ox, oy + y0, ox + 15, oy + y0 + 1, PIEDRA_CLA)
    for x in range(0, 16, 5):
        lz.rect(ox + x, oy + y0 + 2, ox + x, oy + y0 + 9, PIEDRA_OSC)
    lz.rect(ox, oy + y0 + 5, ox + 15, oy + y0 + 5, PIEDRA_OSC)
    lz.rect(ox, oy + y0 - 1 if y0 else oy + 10, ox + 15, oy + y0 - 1 if y0 else oy + 10, CONTORNO)


def roca_cueva(lz, ox, oy):
    """Pared de roca de la cueva: sólida y oscura, con vetas."""
    lz.ruido(ox, oy, ox + 15, oy + 15, (70, 64, 62), ((58, 52, 52), (84, 78, 74)), 0.35)
    for cx, cy, r in ((4, 4, 3.2), (12, 6, 2.8), (7, 12, 3.4)):
        circulo_lleno(lz, ox + cx, oy + cy, r, (78, 72, 70), (54, 48, 48), (100, 94, 88))
    lz.rect(ox, oy + 15, ox + 15, oy + 15, (36, 32, 32))


def piso_cueva(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, (96, 84, 72), ((84, 72, 62), (110, 98, 86)), 0.25)
    for x, y in ((3, 4), (11, 9), (6, 13)):
        lz.rect(ox + x, oy + y, ox + x + 1, oy + y, (130, 118, 104))


def pajonal(lz, ox, oy):
    """Pasto del páramo: amarillo y alto."""
    lz.ruido(ox, oy, ox + 15, oy + 15, (168, 160, 92), ((150, 140, 80), (190, 180, 110)), 0.25)
    for x in range(1, 16, 3):
        alto = lz.azar.randint(4, 8)
        lz.rect(ox + x, oy + 15 - alto, ox + x, oy + 15, (204, 194, 120))


def musgo(lz, ox, oy):
    """Suelo húmedo del bosque de niebla y del nacimiento."""
    lz.ruido(ox, oy, ox + 15, oy + 15, (86, 144, 60), ((74, 128, 52), (100, 158, 68)), 0.3)
    for x, y in ((3, 4), (11, 2), (7, 10), (13, 12)):
        lz.rect(ox + x, oy + y, ox + x + 1, oy + y, (66, 118, 52))


def puente_colgante(lz, ox, oy, parte):
    """Puente colgante de tablas y cuerdas que cruza una quebrada de oeste a este."""
    agua(lz, ox, oy, N | E | S | O)
    if parte == "tablon":
        lz.ruido(ox, oy, ox + 15, oy + 15, MADERA_CLA, (MADERA,), 0.15)
        for x in range(0, 16, 4):
            lz.rect(ox + x, oy, ox + x, oy + 15, MADERA_OSC)
        return
    y = 10 if parte == "norte" else 3
    lz.rect(ox, oy + y, ox + 15, oy + y + 1, (196, 170, 110))
    lz.rect(ox, oy + y + 2, ox + 15, oy + y + 2, CONTORNO)
    for x in (2, 13):
        lz.rect(ox + x, oy + y - 5, ox + x + 1, oy + y + 2, MADERA_OSC)


def atlas_mundo():
    lz = Lienzo(8 * T, 6 * T, 31)
    for m in range(16):
        empedrado(lz, (m % 8) * 16, (m // 8) * 16, m)
    losas(lz, 0, 32)
    baldosa(lz, 16, 32, (186, 84, 60), (156, 66, 46), False)
    baldosa(lz, 32, 32, (236, 228, 210), (60, 56, 60), True)
    pirca(lz, 48, 32)
    piedras_agua(lz, 64, 32)
    cascajo(lz, 80, 32)
    derrumbe(lz, 96, 32)
    arcilla(lz, 112, 32)
    paredes = (
        (AZUL_CASA, AZUL_CASA_OSC, BLANCO),
        (BLANCO, BLANCO_SOMBRA, VERDE_PUERTA),
        (AMARILLO_CASA, AMARILLO_CASA_OSC, ROJO),
    )
    for i, (c, o, z) in enumerate(paredes):
        pared(lz, i * 32, 48, True, c, o, z)
        pared(lz, i * 32 + 16, 48, False, c, o, z)
    tablon_oscuro(lz, 96, 48)
    tapete_fique(lz, 112, 48)
    puente(lz, 0, 64, "norte")
    puente(lz, 16, 64, "tablero")
    puente(lz, 32, 64, "sur")
    # Fila 5: cueva, páramo, bosque de niebla y puente colgante
    roca_cueva(lz, 0, 80)
    piso_cueva(lz, 16, 80)
    pajonal(lz, 32, 80)
    musgo(lz, 48, 80)
    puente_colgante(lz, 64, 80, "norte")
    puente_colgante(lz, 80, 80, "tablon")
    puente_colgante(lz, 96, 80, "sur")
    return lz


# ---------------------------------------------------------------- edificios
def techo_teja(lz, x0, x1, alto, colores=(TEJA, TEJA_OSC, TEJA_CLA)):
    base, osc, cla = colores
    for y in range(alto):
        margen = max(0, 10 - y // 2)
        for x in range(x0 + margen, x1 - margen + 1):
            fila = y // 5
            desfase = 4 if fila % 2 else 0
            if y % 5 == 4 or (x + desfase) % 8 == 0:
                c = osc
            elif y % 5 == 0:
                c = cla
            else:
                c = base
            lz.p(x, y, c)
    lz.rect(x0 + 10, 0, x1 - 10, 1, tuple(max(0, v - 70) for v in base))
    lz.rect(x0, alto - 2, x1, alto - 1, CONTORNO)


def ventana(lz, vx, vy, postigo, postigo_osc, ancho=16, alto=16):
    lz.rect(vx - 1, vy - 1, vx + ancho, vy + alto, CONTORNO)
    lz.rect(vx, vy, vx + ancho - 1, vy + alto - 1, VIDRIO)
    lz.rect(vx + ancho // 2 - 1, vy, vx + ancho // 2, vy + alto - 1, MADERA)
    lz.rect(vx, vy + alto // 2 - 1, vx + ancho - 1, vy + alto // 2, MADERA)
    lz.rect(vx + 2, vy + 1, vx + 4, vy + 3, VIDRIO_BRILLO)
    if postigo:
        for px_ in (vx - 6, vx + ancho + 1):
            lz.rect(px_, vy - 1, px_ + 4, vy + alto, postigo)
            lz.rect(px_, vy - 1, px_ + 4, vy - 1, CONTORNO)
            for y in range(vy + 1, vy + alto, 3):
                lz.rect(px_ + 1, y, px_ + 3, y, postigo_osc)


def puerta(lz, cx, base, color, osc, ancho=18, alto=40, abierta=False):
    x0 = cx - ancho // 2
    lz.rect(x0 - 1, base - alto - 1, x0 + ancho, base, CONTORNO)
    if abierta:
        lz.rect(x0, base - alto, x0 + ancho - 1, base, (60, 42, 30))
        lz.rect(x0, base - alto, x0 + 3, base, color)
        lz.rect(x0 + ancho - 4, base - alto, x0 + ancho - 1, base, color)
        return
    lz.rect(x0, base - alto, x0 + ancho - 1, base, color)
    lz.rect(cx - 1, base - alto, cx, base, osc)
    for y in range(base - alto + 6, base - 2, 13):
        lz.rect(x0 + 2, y, cx - 3, y, osc)
        lz.rect(cx + 2, y, x0 + ancho - 3, y, osc)
    lz.rect(cx - 3, base - alto // 2, cx - 3, base - alto // 2 + 1, AMARILLO)
    lz.rect(cx + 2, base - alto // 2, cx + 2, base - alto // 2 + 1, AMARILLO)


# Edificio -> x de la chimenea dentro del sprite. El humo lo pone Godot.
CHIMENEAS = {
    "casa_lucia": 18, "casa_efrain": 76, "casa_ruperta": 70, "casa_mateo": 16, "casa_ines": 78,
    "panaderia_mogolla": 90, "casa_julian": 56, "quesera_ruperta": 36, "tienda_tejo": 56,
}


def chimenea(lz, x):
    """Chimenea de ladrillo que sale del techo."""
    lz.rect(x, 0, x + 7, 12, (150, 70, 50))
    lz.rect(x, 0, x + 7, 1, (110, 50, 36))
    for y in (4, 8):
        lz.rect(x, y, x + 7, y, (120, 56, 40))
    lz.rect(x + 1, 2, x + 6, 2, (60, 40, 30))


def balcon(lz, x0, x1, y, color):
    lz.rect(x0, y + 12, x1, y + 14, MADERA_OSC)
    lz.rect(x0, y, x1, y + 1, MADERA)
    lz.rect(x0, y, x1, y, MADERA_CLA)
    for x in range(x0 + 1, x1, 3):
        lz.rect(x, y + 2, x + 1, y + 11, color)
        lz.p(x, y + 2, CONTORNO)
    lz.rect(x0, y + 15, x1, y + 15, CONTORNO)


def matas_colgadas(lz, xs, y):
    for mx in xs:
        lz.rect(mx, y + 5, mx + 4, y + 8, (176, 92, 56))
        lz.rect(mx, y + 8, mx + 4, y + 8, CONTORNO)
        for dx, dy, c in ((0, 2, ROJO), (2, 2, ROSADO), (4, 2, ROJO), (1, 3, ROJO), (3, 3, ROSADO), (2, 4, PASTO_OSC)):
            lz.p(mx + dx, y + dy, c)


def edificio_con_chimenea(nombre, *args, **kwargs):
    return edificio(*args, chimenea_x=CHIMENEAS.get(nombre), **kwargs)


def edificio(ancho, alto_muro, pared_c, pared_osc, zocalo, zocalo_osc, *, puerta_c=AZUL_PUERTA,
             puerta_osc=AZUL_PUERTA_OSC, postigo=VERDE_PUERTA, postigo_osc=VERDE_PUERTA_OSC,
             alto_techo=36, pisos=1, color_balcon=None, letrero_txt=None, letrero_fondo=BLANCO,
             puerta_abierta=False, puerta_ancho=18, puerta_x=None, ventanas=None, flores=True,
             techo_colores=(TEJA, TEJA_OSC, TEJA_CLA), chimenea_x=None, semilla=3):
    """Edificio visto de frente con la base del muro abajo. Devuelve (lienzo, x de la puerta)."""
    alto = alto_techo + alto_muro
    lz = Lienzo(ancho, alto, semilla)
    x0, x1 = 4, ancho - 5
    lz.ruido(x0, alto_techo, x1, alto - 1, pared_c, (pared_osc,), 0.06)
    lz.rect(x0, alto_techo, x1, alto_techo + 3, pared_osc)
    lz.rect(x0, alto - 12, x1, alto - 1, zocalo)
    lz.rect(x0, alto - 12, x1, alto - 12, zocalo_osc)
    cx = ancho // 2 if puerta_x is None else puerta_x

    piso_bajo = alto - 44
    if pisos == 2:
        piso_alto = alto_techo + 8
        xs = list(range(14, ancho - 24, 26))
        for vx in xs:
            ventana(lz, vx, piso_alto, postigo, postigo_osc, 12, 14)
        if color_balcon:
            balcon(lz, x0 + 2, x1 - 2, piso_alto + 15, color_balcon)
        if flores:
            matas_colgadas(lz, xs[::2], piso_alto + 26)
    if ventanas is None:
        ventanas = [v for v in (14, ancho - 30) if abs(v + 8 - cx) > puerta_ancho // 2 + 12]
    for vx in ventanas:
        ventana(lz, vx, piso_bajo + 6, postigo, postigo_osc)
    puerta(lz, cx, alto - 1, puerta_c, puerta_osc, puerta_ancho, 38, puerta_abierta)
    if letrero_txt:
        letrero(lz, cx, alto - 52, letrero_txt, letrero_fondo)
    for x in (x0, x1 - 3):
        lz.rect(x, alto_techo, x + 3, alto - 1, CONTORNO)
        lz.rect(x + 1, alto_techo, x + 2, alto - 1, MADERA)
        lz.rect(x + 1, alto_techo, x + 1, alto - 1, MADERA_CLA)
    techo_teja(lz, 0, ancho - 1, alto_techo, techo_colores)
    if chimenea_x is not None:
        chimenea(lz, chimenea_x)
    if flores and pisos == 1:
        matas_colgadas(lz, [v + 4 for v in ventanas], alto_techo)
    lz.contorno()
    return lz, cx


def iglesia():
    lz = Lienzo(144, 160, 41)
    nave, _ = edificio(144, 80, BLANCO, BLANCO_SOMBRA, BLANCO_SOMBRA, (190, 180, 160),
                       puerta_c=MADERA, puerta_osc=MADERA_OSC, puerta_ancho=26,
                       ventanas=[18, 110], flores=False, semilla=41)
    lz.pegar(nave, 0, 160 - nave.alto)
    # Torre del campanario al centro
    tx0, tx1 = 56, 87
    lz.ruido(tx0, 18, tx1, 70, BLANCO, (BLANCO_SOMBRA,), 0.05)
    lz.rect(tx0, 18, tx1, 20, BLANCO_SOMBRA)
    lz.rect(tx0 + 8, 30, tx1 - 8, 46, (60, 50, 44))
    lz.rect(tx0 + 8, 30, tx1 - 8, 31, CONTORNO)
    circulo_lleno(lz, 71.5, 40, 5, AMARILLO, (196, 150, 36), (255, 230, 120))
    lz.rect(71, 33, 72, 35, (120, 90, 30))
    for y in range(0, 19):
        m = max(0, 16 - y)
        lz.rect(tx0 - 2 + m, y, tx1 + 2 - m, y, TEJA if y % 4 else TEJA_OSC)
    lz.rect(71, 0, 72, 8, AMARILLO)
    lz.rect(68, 2, 75, 3, AMARILLO)
    # Rosetón sobre la puerta
    circulo_lleno(lz, 71.5, 98, 6, (120, 80, 170), (90, 60, 130), (180, 140, 220))
    lz.rect(71, 92, 72, 104, AMARILLO)
    lz.rect(65, 97, 78, 98, AMARILLO)
    lz.contorno()
    return lz


def casa_julian():
    lz, cx = edificio(80, 54, MADERA_CLA, MADERA, MADERA_OSC, CONTORNO,
                      puerta_c=VERDE_PUERTA, puerta_osc=VERDE_PUERTA_OSC,
                      postigo=AZUL_PUERTA, postigo_osc=AZUL_PUERTA_OSC,
                      alto_techo=30, ventanas=[10], flores=False, chimenea_x=CHIMENEAS["casa_julian"],
                      semilla=52)
    # Tablas verticales
    for x in range(8, 74, 6):
        lz.rect(x, 32, x, 76, MADERA)
    lz.contorno()
    return lz, cx


def edificios():
    """Cada edificio: (lienzo, x de la puerta o None si no se entra)."""
    e = {}
    e["casa_comunal"] = edificio(144, 60, BLANCO, BLANCO_SOMBRA, VERDE_PUERTA, VERDE_PUERTA_OSC,
                                 letrero_txt="CASA COMUNAL", puerta_c=MADERA, puerta_osc=MADERA_OSC,
                                 puerta_ancho=24, ventanas=[16, 46, 82, 112], semilla=11)
    e["casa_lucia"] = edificio_con_chimenea("casa_lucia", 96, 56, AMARILLO_CASA, AMARILLO_CASA_OSC, MADERA, MADERA_OSC,
                               puerta_c=VERDE_PUERTA, puerta_osc=VERDE_PUERTA_OSC, semilla=12)
    e["casa_efrain"] = edificio_con_chimenea("casa_efrain", 104, 56, BAHAREQUE, BAHAREQUE_OSC, ROJO, (150, 46, 40),
                                puerta_c=ROJO, puerta_osc=(150, 46, 40), semilla=13)
    e["casa_ruperta"] = edificio_con_chimenea("casa_ruperta", 96, 56, BLANCO, BLANCO_SOMBRA, AZUL_PUERTA, AZUL_PUERTA_OSC,
                                 puerta_c=MADERA, puerta_osc=MADERA_OSC, semilla=14)
    e["quesera_ruperta"] = edificio_con_chimenea("quesera_ruperta", 56, 48, BLANCO, BLANCO_SOMBRA, AZUL_PUERTA, AZUL_PUERTA_OSC,
                                    puerta_c=MADERA, puerta_osc=MADERA_OSC, alto_techo=28,
                                    ventanas=[], flores=False, puerta_ancho=16, semilla=15)
    e["casa_mateo"] = edificio_con_chimenea("casa_mateo", 88, 54, BAHAREQUE, BAHAREQUE_OSC, VERDE_PUERTA, VERDE_PUERTA_OSC,
                               puerta_c=AZUL_PUERTA, puerta_osc=AZUL_PUERTA_OSC, flores=False, semilla=16)
    e["casa_ines"] = edificio_con_chimenea("casa_ines", 104, 58, AZUL_CASA, AZUL_CASA_OSC, BLANCO, BLANCO_SOMBRA,
                              puerta_c=BLANCO, puerta_osc=BLANCO_SOMBRA, postigo=BLANCO,
                              postigo_osc=BLANCO_SOMBRA, semilla=21)
    e["tienda_aurelio"] = edificio(120, 100, AMARILLO_CASA, AMARILLO_CASA_OSC, ROJO, (150, 46, 40),
                                   pisos=2, color_balcon=VERDE_PUERTA, letrero_txt="TIENDA",
                                   puerta_abierta=True, puerta_ancho=24, semilla=22)
    e["panaderia_mogolla"] = edificio_con_chimenea("panaderia_mogolla", 120, 100, SALMON, SALMON_OSC, MADERA, MADERA_OSC,
                                      pisos=2, color_balcon=AZUL_PUERTA, letrero_txt="LA MOGOLLA",
                                      letrero_fondo=(250, 236, 200), puerta_abierta=True,
                                      puerta_ancho=24, semilla=23)
    e["escuela"] = edificio(160, 60, BLANCO, BLANCO_SOMBRA, AZUL_PUERTA, AZUL_PUERTA_OSC,
                            letrero_txt="ESCUELA", ventanas=[16, 44, 104, 132], flores=False, semilla=24)
    e["casa_marleny"] = edificio(72, 52, VERDE_CASA, VERDE_CASA_OSC, BLANCO, BLANCO_SOMBRA,
                                 puerta_c=MADERA, puerta_osc=MADERA_OSC, ventanas=[10], semilla=25)
    e["puesto_salud"] = edificio(112, 100, BLANCO, BLANCO_SOMBRA, VERDE_PUERTA, VERDE_PUERTA_OSC,
                                 pisos=2, color_balcon=BLANCO, letrero_txt="SALUD ANIMAL", flores=False,
                                 semilla=26)
    e["cooperativa"] = edificio(128, 60, VERDE_CASA, VERDE_CASA_OSC, MADERA, MADERA_OSC,
                                letrero_txt="COOPERATIVA", puerta_c=MADERA, puerta_osc=MADERA_OSC,
                                puerta_ancho=24, semilla=27)
    e["casa_yeison"] = edificio(72, 52, SALMON, SALMON_OSC, AZUL_PUERTA, AZUL_PUERTA_OSC,
                                ventanas=[10], flores=False, semilla=28)
    e["tienda_tejo"] = edificio_con_chimenea("tienda_tejo", 80, 52, AMARILLO_CASA, AMARILLO_CASA_OSC, VERDE_PUERTA, VERDE_PUERTA_OSC,
                                letrero_txt="TEJO", puerta_abierta=True, ventanas=[8], flores=False, semilla=29)
    colores = ((ROJO, BLANCO), (VERDE_PUERTA, AMARILLO_CASA), (AZUL_PUERTA, SALMON))
    for i, (bal, muro) in enumerate(colores):
        osc = tuple(int(v * 0.86) for v in muro)
        e[f"casa_balcon_{i + 1}"] = edificio(96, 96, muro, osc, bal, CONTORNO, pisos=2,
                                             color_balcon=bal, puerta_c=MADERA, puerta_osc=MADERA_OSC,
                                             semilla=30 + i)
    e["iglesia"] = (iglesia(), 72)
    e["casa_julian"] = casa_julian()
    return e


# ---------------------------------------------------------------- árboles y arbustos
def arbol_frutal(semilla, colores, fruta, cantidad, forma="redonda"):
    """Árbol de 32x48; devuelve tira de 2 cuadros: con fruta y sin fruta."""
    base, osc, cla = colores
    sin = Lienzo(32, 48, semilla)
    sombra(sin, 15.5, 45, 10, 3)
    if forma == "alta":
        sin.rect(14, 22, 17, 46, MADERA_OSC)
        sin.rect(15, 22, 15, 46, MADERA)
        circulos = ((16, 12, 9), (10, 18, 6), (22, 18, 6))
    else:
        sin.rect(13, 28, 18, 46, MADERA_OSC)
        sin.rect(14, 28, 15, 46, MADERA)
        circulos = ((16, 14, 12), (8, 21, 7.5), (24, 21, 7.5), (16, 24, 8))
    sin.rect(12, 45, 19, 46, MADERA_OSC)
    copa(sin, circulos, base, osc, cla, (16, 16))
    con = Lienzo(32, 48, semilla)
    con.pegar(sin, 0, 0)
    frutas(con, cantidad, (4, 4, 27, 28), fruta)
    sin.contorno()
    con.contorno()
    return tira([con, sin])


def fruta_redonda(color, brillo, sombra_c=None):
    def dibujar(lz, x, y):
        lz.rect(x, y, x + 1, y + 1, color)
        lz.p(x, y, brillo)
        if sombra_c:
            lz.p(x + 1, y + 1, sombra_c)
    return dibujar


def fruta_colgante(color, brillo):
    def dibujar(lz, x, y):
        lz.p(x, y - 1, HOJA_OSC)
        lz.rect(x, y, x + 1, y + 2, color)
        lz.p(x, y, brillo)
    return dibujar


def ceiba():
    """La ceiba vieja de la plaza: 96x112, la base abajo al centro."""
    lz = Lienzo(96, 112, 61)
    sombra(lz, 47.5, 106, 34, 6)
    # Tronco ancho con raíces de tabla
    for y in range(56, 110):
        ancho = 7 + max(0, (y - 88)) // 2
        lz.rect(48 - ancho, y, 47 + ancho, y, (150, 140, 120))
        lz.rect(48 - ancho, y, 44 - ancho + 6, y, (176, 166, 144))
        lz.rect(43 + ancho, y, 47 + ancho, y, (120, 112, 96))
    for x in (30, 66):
        lz.rect(x, 98, x + 2, 109, (120, 112, 96))
    circulos = ((48, 30, 26), (20, 42, 16), (76, 42, 16), (34, 22, 16), (62, 22, 16), (48, 50, 18))
    copa(lz, circulos, (78, 138, 64), (54, 104, 48), (112, 170, 84), (48, 30))
    lz.contorno()
    return lz


def arbusto(semilla, fruta, cantidad, colores=((78, 140, 62), (58, 112, 50), (104, 166, 78))):
    """Arbusto de 16x16; tira de 2 cuadros con y sin fruta."""
    base, osc, cla = colores
    sin = Lienzo(16, 16, semilla)
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + ((y - 9) * 1.25) ** 2) ** 0.5
            if d <= 6.8 + sin.azar.random() * 0.6:
                luz = (x - 7.5) + (y - 9)
                sin.p(x, y, osc if luz > 2 else base if luz > -4 else cla)
    con = Lienzo(16, 16, semilla)
    con.pegar(sin, 0, 0)
    frutas(con, cantidad, (3, 4, 12, 13), fruta)
    sin.contorno()
    con.contorno()
    return tira([con, sin])


def uchuva(lz, x, y):
    lz.rect(x, y, x + 1, y + 1, CAPACHO)
    lz.p(x + 1, y + 1, UCHUVA)
    lz.p(x, y + 1, UCHUVA)


def mora(lz, x, y):
    lz.rect(x, y, x + 1, y + 1, MORA)
    lz.p(x, y, MORA_CLA)


def silvestre(tipo, semilla):
    lz = Lienzo(16, 16, semilla)
    sombra(lz, 7.5, 13.5, 6, 2)
    if tipo == "guascas":
        for x, y in ((4, 9), (7, 7), (10, 9), (6, 11), (9, 11)):
            lz.rect(x, y, x + 2, y + 2, (80, 150, 64))
            lz.p(x, y, PASTO_BRILLO)
        for _ in range(8):
            x, y = lz.azar.randint(3, 12), lz.azar.randint(5, 13)
            lz.rect(x, y, x, y + 2, PASTO_OSC)
            lz.p(x - 1, y, PASTO_CLA)
            lz.p(x + 1, y, PASTO_CLA)
        for x, y in ((4, 5), (10, 5), (7, 3), (12, 8), (2, 8)):
            lz.rect(x, y, x + 1, y + 1, BLANCO)
            lz.p(x + 1, y + 1, AMARILLO)
    elif tipo == "hierbabuena":
        for x, y in ((6, 2), (2, 6), (10, 6), (5, 9), (10, 10), (2, 11)):
            lz.rect(x, y, x + 3, y + 2, (96, 180, 90))
            lz.rect(x, y, x + 3, y, (140, 210, 120))
            lz.p(x + 1, y + 3, (60, 130, 60))
        lz.rect(7, 6, 7, 13, (60, 130, 60))
    elif tipo == "berros":
        for _ in range(14):
            x, y = lz.azar.randint(2, 11), lz.azar.randint(4, 11)
            lz.rect(x, y, x + 2, y + 2, (70, 150, 70))
            lz.p(x, y, (120, 190, 100))
        lz.rect(2, 14, 13, 14, AGUA_CLA)
    lz.contorno()
    return lz


# ---------------------------------------------------------------- decorado
def cascadas():
    """Peña con tres chorros: tira de 3 cuadros de 192x112 para animar el agua."""
    return tira([cascadas_cuadro(f) for f in range(3)])


def cascadas_cuadro(fase):
    lz = Lienzo(192, 112, 71)
    for y in range(0, 96):
        for x in range(192):
            borde = 6 + int(4 * abs(((x / 23.0) % 2) - 1))
            if y >= borde:
                bloque = (x + (y // 11) * 13) // 17 + (y // 11) * 7
                c = ((108, 100, 88), (98, 92, 80), (118, 110, 96))[bloque % 3]
                if y % 11 == 0 or (x + (y // 11) * 13) % 17 == 0:
                    c = (76, 70, 62)
                elif lz.azar.random() < 0.05:
                    c = (130, 122, 108)
                lz.p(x, y, c)
    # Musgo y matas arriba
    for x in range(192):
        for y in range(0, 12):
            if lz.get(x, y)[3] and lz.azar.random() < 0.7:
                lz.p(x, y, lz.azar.choice((PASTO, PASTO_OSC, PASTO_CLA)))
    for cx in (40, 96, 152):
        ancho = 14 if cx == 96 else 10
        for y in range(4, 100):
            for x in range(cx - ancho // 2, cx + ancho // 2):
                yy = y - fase * 3
                c = ESPUMA if (x + yy // 3) % 5 == 0 else AGUA_CLA if (x + yy // 2) % 3 else (170, 210, 236)
                lz.p(x, y, c)
    # Pozo al pie de la peña
    for y in range(92, 112):
        for x in range(8, 184):
            if ((x - 96) / 90) ** 2 + ((y - 100) / 14) ** 2 <= 1:
                lz.p(x, y, AGUA if (x + y + fase * 3) % 9 else AGUA_CLA)
    for cx in (40, 96, 152):
        for dx in range(-9 - fase, 10 + fase):
            lz.p(cx + dx, 96 + (abs(dx) // 4), ESPUMA)
            lz.p(cx + dx // 2, 98 + fase % 2, ESPUMA)
    lz.contorno()
    return lz


def boca_cueva():
    lz = Lienzo(64, 56, 72)
    for y in range(56):
        for x in range(64):
            if ((x - 32) / 32) ** 2 + ((y - 56) / 54) ** 2 <= 1:
                lz.p(x, y, (108, 100, 88) if (x // 6 + y // 8) % 3 else (90, 84, 74))
    for y in range(22, 56):
        for x in range(14, 50):
            if ((x - 32) / 17) ** 2 + ((y - 56) / 32) ** 2 <= 1:
                lz.p(x, y, (24, 20, 22))
    # La reja ya está abierta: queda recostada a un lado de la entrada
    for y in range(30, 55, 5):
        lz.rect(10, y, 15, y, (90, 90, 96))
    lz.rect(10, 30, 10, 54, (90, 90, 96))
    lz.rect(15, 30, 15, 54, (90, 90, 96))
    lz.contorno()
    return lz


def colmena():
    lz = Lienzo(16, 24, 73)
    lz.rect(3, 20, 4, 23, MADERA_OSC)
    lz.rect(11, 20, 12, 23, MADERA_OSC)
    for i, c in enumerate((BLANCO, AMARILLO_CASA, BLANCO)):
        lz.rect(1, 6 + i * 5, 14, 10 + i * 5, c)
        lz.rect(1, 10 + i * 5, 14, 10 + i * 5, BLANCO_SOMBRA)
    lz.rect(0, 3, 15, 5, MADERA)
    lz.rect(6, 18, 9, 18, CONTORNO)
    for x, y in ((3, 1), (12, 0), (8, 2)):
        lz.p(x, y, AMARILLO)
    lz.contorno()
    return lz


def tablero_junta():
    lz = Lienzo(32, 40, 74)
    for x in (4, 26):
        lz.rect(x, 20, x + 2, 39, MADERA_OSC)
    lz.rect(1, 2, 30, 24, MADERA)
    lz.rect(3, 4, 28, 22, (196, 150, 100))
    for x, y, c in ((5, 6, BLANCO), (14, 5, AMARILLO), (21, 7, BLANCO), (8, 14, ROSADO), (18, 14, BLANCO)):
        lz.rect(x, y, x + 6, y + 6, c)
        lz.p(x + 3, y, ROJO)
    lz.contorno()
    return lz


def letrero_madera():
    lz = Lienzo(16, 24, 75)
    lz.rect(7, 10, 8, 23, MADERA_OSC)
    lz.rect(1, 3, 14, 11, MADERA_CLA)
    lz.rect(1, 11, 14, 11, MADERA_OSC)
    lz.rect(3, 6, 12, 6, MADERA_OSC)
    lz.rect(3, 8, 10, 8, MADERA_OSC)
    lz.contorno()
    return lz


def gallinero():
    """Gallinero de la abuela: casita de tablas sobre pilotes, techo de teja,
    ventana de malla y una rampa para que suban las gallinas. 48x48."""
    lz = Lienzo(48, 48, 77)
    lz.rect(6, 45, 41, 47, (60, 96, 50))  # sombra en el pasto
    for x in (7, 18, 29, 39):
        lz.rect(x, 38, x + 1, 46, MADERA_OSC)
    # paredes de tablas verticales
    for x in range(5, 43):
        c = MADERA_CLA if x % 4 == 0 else (MADERA if x % 4 != 3 else MADERA_OSC)
        lz.rect(x, 20, x, 38, c)
    lz.rect(5, 38, 42, 38, CONTORNO)
    # ventana de malla
    lz.rect(26, 24, 38, 32, (52, 40, 32))
    for x in range(27, 38, 2):
        lz.rect(x, 25, x, 31, (170, 170, 160))
    for y in range(26, 32, 2):
        lz.rect(27, y, 37, y, (150, 150, 140))
    lz.rect(25, 23, 39, 23, MADERA_OSC)
    lz.rect(25, 33, 39, 33, MADERA_OSC)
    # puertica y rampa con travesaños
    lz.rect(10, 27, 17, 37, (60, 44, 34))
    lz.rect(10, 27, 17, 27, MADERA_OSC)
    for i in range(9):
        lz.rect(10 - i, 38 + i // 2 * 1, 17 - i, 38 + i // 2 * 1, MADERA if i % 2 else MADERA_CLA)
    # techo de teja a dos aguas
    techo = Lienzo(48, 22, 78)
    techo_teja(techo, 0, 47, 22)
    lz.pegar(techo, 0, 0)
    # una pluma y paja asomada
    lz.p(20, 40, BLANCO)
    lz.p(21, 41, BLANCO_SOMBRA)
    for x in (12, 14, 16):
        lz.p(x, 37, AMARILLO_CASA)
    lz.contorno()
    return lz


def letrero_mapa():
    """Letrero de la finca con el mapa de la vereda pintado. 32x32."""
    lz = Lienzo(32, 32, 79)
    for x in (5, 25):
        lz.rect(x, 18, x + 1, 31, MADERA_OSC)
    lz.rect(1, 2, 30, 21, MADERA)
    lz.rect(1, 2, 30, 2, MADERA_CLA)
    lz.rect(3, 4, 28, 19, (226, 212, 172))  # papel
    # monte arriba, la quebrada y los caminos
    lz.rect(3, 4, 28, 7, (150, 186, 120))
    lz.rect(3, 14, 28, 19, (180, 206, 140))
    for x, y in ((9, 5), (10, 6), (11, 7), (11, 8), (12, 9), (12, 10), (13, 11), (13, 12), (14, 13), (14, 14),
                 (15, 15), (16, 16), (17, 17), (18, 18), (19, 19)):
        lz.p(x, y, AGUA)
    lz.rect(6, 11, 25, 11, TIERRA_OSC)
    lz.rect(21, 8, 21, 17, TIERRA_OSC)
    # casitas y "usted está aquí"
    for x, y, c in ((6, 9, BLANCO), (17, 15, BLANCO), (24, 13, ROJO)):
        lz.rect(x, y, x + 2, y + 1, c)
    lz.p(25, 9, ROJO)
    lz.rect(24, 10, 26, 10, ROJO)
    lz.p(25, 11, ROJO)
    lz.contorno()
    return lz


def banca():
    lz = Lienzo(32, 16, 76)
    lz.rect(1, 2, 30, 5, MADERA)
    lz.rect(1, 2, 30, 2, MADERA_CLA)
    lz.rect(1, 7, 30, 10, MADERA_CLA)
    lz.rect(1, 10, 30, 10, MADERA_OSC)
    for x in (3, 27):
        lz.rect(x, 10, x + 1, 15, CONTORNO)
    lz.contorno()
    return lz


def farol():
    lz = Lienzo(16, 40, 77)
    lz.rect(7, 10, 8, 39, NEGRO_SUAVE)
    lz.rect(5, 37, 10, 39, NEGRO_SUAVE)
    lz.rect(4, 2, 11, 10, NEGRO_SUAVE)
    lz.rect(5, 3, 10, 9, (250, 220, 130))
    lz.rect(3, 1, 12, 1, NEGRO_SUAVE)
    lz.contorno()
    return lz


def chiva():
    """La chiva de Yeison de lado: 96x64, pintada de colores."""
    lz = Lienzo(96, 64, 78)
    sombra(lz, 48, 60, 44, 3)
    lz.rect(4, 8, 91, 50, AMARILLO)
    franjas = (ROJO, VERDE_PUERTA, AZUL_PUERTA, ROJO)
    for i, c in enumerate(franjas):
        lz.rect(4, 36 + i * 3, 91, 37 + i * 3, c)
    for x in range(10, 80, 12):
        lz.rect(x, 14, x + 8, 28, VIDRIO)
        lz.rect(x + 1, 15, x + 2, 16, VIDRIO_BRILLO)
    lz.rect(84, 14, 91, 30, VIDRIO)
    lz.rect(2, 4, 93, 8, ROJO)
    lz.rect(8, 0, 86, 3, MADERA)
    for x in range(10, 84, 9):
        lz.rect(x, -1, x + 6, 2, lz.azar.choice((NARANJA, VERDE_PUERTA, (150, 110, 70))))
    for cx in (20, 76):
        circulo_lleno(lz, cx, 52, 7, NEGRO_SUAVE, (20, 20, 24), (80, 80, 90))
        circulo_lleno(lz, cx, 52, 2.5, PIEDRA_CLA, PIEDRA, BLANCO)
    lz.contorno()
    return lz


def toldo(color):
    lz = Lienzo(48, 40, 79)
    for x in (2, 44):
        lz.rect(x, 10, x + 1, 39, MADERA_OSC)
    for x in range(0, 48):
        c = color if (x // 6) % 2 == 0 else BLANCO
        lz.rect(x, 2, x, 11, c)
        if x % 6 == 3:
            lz.p(x, 12, c)
    lz.rect(4, 26, 43, 30, MADERA_CLA)
    lz.rect(4, 30, 43, 31, MADERA_OSC)
    for x, c in ((8, NARANJA), (14, ROJO), (21, GUAYABA), (28, DURAZNO), (35, UCHUVA)):
        circulo_lleno(lz, x, 24, 3, c, tuple(int(v * 0.8) for v in c), tuple(min(255, v + 40) for v in c))
    lz.contorno()
    return lz


def piedra_lavar():
    lz = Lienzo(32, 20, 80)
    for y in range(20):
        for x in range(32):
            if ((x - 15.5) / 15) ** 2 + ((y - 11) / 8) ** 2 <= 1:
                lz.p(x, y, PIEDRA_CLA if y < 8 else PIEDRA if y < 14 else PIEDRA_OSC)
    lz.rect(6, 6, 14, 8, (120, 170, 220))
    lz.rect(18, 5, 25, 7, ROSADO)
    lz.contorno()
    return lz


def canoa():
    lz = Lienzo(48, 16, 81)
    for x in range(48):
        alto = 5 - int(abs(x - 23.5) / 6)
        if alto > 0:
            lz.rect(x, 8 - alto, x, 8 + alto, MADERA)
            lz.p(x, 8 - alto, MADERA_CLA)
            lz.p(x, 8 + alto, MADERA_OSC)
    lz.rect(10, 7, 37, 9, MADERA_OSC)
    lz.contorno()
    return lz


def redes():
    lz = Lienzo(32, 32, 82)
    for x in (2, 28):
        lz.rect(x, 4, x + 1, 31, MADERA_OSC)
    lz.rect(2, 4, 29, 4, MADERA)
    for y in range(6, 24, 3):
        lz.rect(4, y, 27, y, (210, 200, 170))
    for x in range(5, 27, 3):
        lz.rect(x, 5, x, 23, (210, 200, 170))
    lz.contorno()
    return lz


def pozo_trucha():
    """Ondas en el agua donde pica la trucha. Tira de 2 cuadros para animar."""
    cuadros = []
    for f in range(2):
        lz = Lienzo(16, 16, 83 + f)
        r = 4 + f * 2
        for a in range(40):
            import math
            x = 7.5 + math.cos(a / 40 * 6.283) * r
            y = 8 + math.sin(a / 40 * 6.283) * r * 0.6
            lz.p(int(x), int(y), ESPUMA)
        lz.p(7, 8, BLANCO)
        lz.p(9 - f * 4, 6, BLANCO)
        cuadros.append(lz)
    return tira(cuadros)


def bocin_tejo():
    """Cajón de arcilla del tejo con el bocín y las mechas."""
    lz = Lienzo(32, 32, 84)
    lz.rect(0, 4, 31, 31, MADERA_OSC)
    lz.rect(2, 6, 29, 29, (150, 150, 150))
    lz.ruido(3, 7, 28, 28, (130, 128, 124), ((110, 108, 104),), 0.2)
    circulo_lleno(lz, 15.5, 17, 5, (70, 70, 74), (50, 50, 54), (100, 100, 104))
    for x, y in ((10, 12), (21, 12), (10, 22), (21, 22)):
        lz.rect(x, y, x + 1, y + 1, BLANCO)
        lz.p(x, y, ROJO)
    lz.contorno()
    return lz


def mariposa(color, borde):
    """Tira de 2 cuadros de 8x8: alas abiertas y cerradas."""
    cuadros = []
    for f in range(2):
        lz = Lienzo(8, 8, 120)
        if f == 0:
            for x, y in ((1, 2), (2, 2), (1, 3), (2, 3), (5, 2), (6, 2), (5, 3), (6, 3), (2, 5), (5, 5)):
                lz.p(x, y, color)
            for x, y in ((1, 1), (6, 1), (1, 5), (6, 5)):
                lz.p(x, y, borde)
        else:
            for x, y in ((2, 2), (2, 3), (5, 2), (5, 3)):
                lz.p(x, y, color)
        lz.rect(3, 2, 4, 5, (40, 30, 30))
        cuadros.append(lz)
    return tira(cuadros)


def abeja():
    cuadros = []
    for f in range(2):
        lz = Lienzo(8, 8, 121)
        lz.rect(2, 3, 5, 5, AMARILLO)
        lz.rect(3, 3, 3, 5, (40, 30, 30))
        lz.rect(5, 3, 5, 5, (40, 30, 30))
        alas = ((2, 1), (3, 2), (5, 1), (4, 2)) if f == 0 else ((2, 2), (5, 2))
        for x, y in alas:
            lz.p(x, y, (230, 240, 250))
        cuadros.append(lz)
    return tira(cuadros)


# ---------------------------------------------------------------- muebles
def mostrador():
    lz = Lienzo(64, 32, 91)
    lz.rect(0, 4, 63, 13, MADERA_CLA)
    lz.rect(0, 4, 63, 4, (190, 140, 90))
    lz.rect(0, 14, 63, 31, MADERA)
    for x in range(4, 60, 10):
        lz.rect(x, 17, x + 7, 28, MADERA_OSC)
    # Pesa y frascos encima
    lz.rect(6, 0, 15, 5, PIEDRA_CLA)
    lz.rect(8, 0, 13, 1, ROJO)
    for i, c in enumerate((ROJO, AMARILLO, VERDE_PUERTA)):
        lz.rect(40 + i * 7, 0, 44 + i * 7, 6, VIDRIO_BRILLO)
        lz.rect(41 + i * 7, 2, 43 + i * 7, 5, c)
    lz.contorno()
    return lz


def estante(productos):
    lz = Lienzo(48, 48, 92)
    lz.rect(0, 0, 47, 47, MADERA_OSC)
    lz.rect(2, 2, 45, 45, (96, 60, 34))
    for fila in range(3):
        y = 4 + fila * 14
        lz.rect(2, y + 11, 45, y + 12, MADERA_CLA)
        for i in range(6):
            c = productos[(i + fila) % len(productos)]
            lz.rect(4 + i * 7, y + 3, 8 + i * 7, y + 10, c)
            lz.p(4 + i * 7, y + 3, tuple(min(255, v + 50) for v in c))
    lz.contorno()
    return lz


def horno_barro():
    lz = Lienzo(48, 48, 93)
    for y in range(48):
        for x in range(48):
            if ((x - 23.5) / 22) ** 2 + ((y - 30) / 22) ** 2 <= 1 and y < 44:
                lz.p(x, y, ARCILLA if (x + y) % 7 else ARCILLA_OSC)
    lz.rect(2, 40, 45, 47, PIEDRA)
    lz.rect(2, 40, 45, 40, PIEDRA_CLA)
    for y in range(26, 40):
        for x in range(14, 34):
            if ((x - 23.5) / 10) ** 2 + ((y - 40) / 12) ** 2 <= 1:
                lz.p(x, y, (60, 30, 20) if y < 34 else NARANJA if (x + y) % 3 else AMARILLO)
    lz.contorno()
    return lz


def vitrina_pan():
    lz = Lienzo(48, 32, 94)
    lz.rect(0, 12, 47, 31, MADERA)
    lz.rect(0, 12, 47, 12, MADERA_CLA)
    lz.rect(2, 0, 45, 14, VIDRIO_BRILLO)
    lz.rect(3, 1, 44, 13, (190, 210, 220))
    for x in range(5, 42, 7):
        lz.rect(x, 7, x + 4, 11, (216, 160, 90))
        lz.rect(x + 1, 7, x + 3, 7, (240, 196, 120))
    for x in range(6, 42, 9):
        circulo_lleno(lz, x + 2, 4, 2, (236, 206, 140), (210, 170, 100), (250, 230, 180))
    lz.contorno()
    return lz


def mesa_larga():
    lz = Lienzo(80, 32, 95)
    lz.rect(2, 4, 77, 19, MADERA_CLA)
    for y in (8, 12, 16):
        lz.rect(2, y, 77, y, MADERA)
    lz.rect(2, 20, 77, 22, MADERA_OSC)
    for x in (4, 73):
        lz.rect(x, 22, x + 2, 31, MADERA_OSC)
    lz.rect(20, 8, 33, 15, BLANCO)
    lz.rect(22, 10, 31, 10, CONTORNO)
    lz.rect(22, 12, 29, 12, CONTORNO)
    lz.rect(50, 7, 53, 11, BLANCO)
    lz.rect(50, 7, 53, 7, (110, 70, 40))
    lz.contorno()
    return lz


def silla():
    lz = Lienzo(16, 24, 96)
    lz.rect(3, 0, 12, 10, MADERA)
    lz.rect(4, 2, 11, 3, MADERA_CLA)
    lz.rect(2, 11, 13, 15, MADERA_CLA)
    for x in (2, 12):
        lz.rect(x, 15, x + 1, 23, MADERA_OSC)
    lz.contorno()
    return lz


def tablero_corcho():
    lz = Lienzo(48, 32, 97)
    lz.rect(0, 0, 47, 31, MADERA_OSC)
    lz.rect(2, 2, 45, 29, (196, 150, 100))
    for x, y, c in ((5, 5, BLANCO), (16, 4, AMARILLO), (28, 6, BLANCO), (38, 5, ROSADO), (8, 17, AMARILLO), (22, 16, BLANCO), (34, 18, BLANCO)):
        lz.rect(x, y, x + 7, y + 8, c)
        lz.p(x + 3, y, ROJO)
        lz.rect(x + 1, y + 3, x + 6, y + 3, BLANCO_SOMBRA)
    lz.contorno()
    return lz


def estufa_lena():
    lz = Lienzo(32, 32, 98)
    lz.rect(0, 10, 31, 31, (200, 120, 80))
    lz.rect(0, 10, 31, 12, (220, 150, 110))
    lz.rect(4, 20, 27, 29, (60, 30, 20))
    for x in range(6, 26, 4):
        lz.rect(x, 24, x + 2, 28, NARANJA)
        lz.p(x + 1, 23, AMARILLO)
    lz.rect(4, 2, 13, 9, NEGRO_SUAVE)
    lz.rect(5, 1, 12, 2, (70, 70, 80))
    lz.rect(18, 4, 27, 9, (150, 110, 70))
    lz.contorno()
    return lz


def mesa_con(dibujo):
    """Mesa de 32x24 con algo encima."""
    lz = Lienzo(32, 24, 97)
    lz.rect(1, 8, 30, 15, MADERA_CLA)
    lz.rect(1, 16, 30, 17, MADERA_OSC)
    for x in (2, 27):
        lz.rect(x, 17, x + 2, 23, MADERA_OSC)
    dibujo(lz)
    lz.contorno()
    return lz


def _radio(lz):
    lz.rect(4, 2, 17, 11, NEGRO_SUAVE)
    lz.rect(5, 3, 10, 9, (90, 90, 100))
    for y in (4, 6, 8):
        lz.rect(6, y, 9, y, (60, 60, 70))
    lz.rect(12, 4, 15, 5, ROJO)
    lz.rect(13, 7, 14, 9, AMARILLO)
    lz.rect(22, 3, 23, 11, (90, 90, 100))
    lz.rect(21, 0, 24, 3, NEGRO_SUAVE)


def _equipos(lz):
    lz.rect(3, 0, 16, 9, NEGRO_SUAVE)
    lz.rect(4, 1, 15, 8, (60, 120, 170))
    lz.rect(5, 2, 9, 2, (150, 200, 230))
    lz.rect(8, 10, 11, 11, NEGRO_SUAVE)
    lz.rect(19, 6, 28, 10, BLANCO_SOMBRA)
    for x in (20, 24, 27):
        lz.rect(x, 2, x, 6, NEGRO_SUAVE)
    lz.p(21, 8, VERDE_PUERTA)
    lz.p(23, 8, VERDE_PUERTA)


def camilla():
    lz = Lienzo(48, 24, 98)
    lz.rect(1, 6, 46, 13, (220, 226, 232))
    lz.rect(1, 6, 46, 7, BLANCO)
    lz.rect(1, 14, 46, 15, (140, 150, 160))
    for x in (3, 42):
        lz.rect(x, 15, x + 2, 23, (140, 150, 160))
    lz.rect(36, 3, 46, 7, (200, 230, 240))
    lz.contorno()
    return lz


def cuadro_virgen():
    lz = Lienzo(16, 20, 99)
    lz.rect(0, 0, 15, 19, AMARILLO)
    lz.rect(2, 2, 13, 17, (90, 120, 190))
    lz.rect(6, 4, 9, 7, (230, 190, 150))
    lz.rect(4, 8, 11, 16, BLANCO)
    lz.contorno()
    return lz


# ---------------------------------------------------------------- iconos
def iconos_mundo():
    """Iconos de 16x16 en una fila, en el orden de ICONOS."""
    lz = Lienzo(16 * len(ICONOS), 16, 101)
    for i, nombre in enumerate(ICONOS):
        sub = Lienzo(16, 16, 102 + i)
        DIBUJOS_ICONO[nombre](sub)
        sub.contorno()
        lz.pegar(sub, i * 16, 0)
    return lz


def _icono_mora(lz):
    for x, y in ((6, 6), (8, 6), (5, 8), (7, 8), (9, 8), (6, 10), (8, 10), (7, 12)):
        circulo_lleno(lz, x, y, 1.5, MORA, (60, 20, 50), MORA_CLA)
    lz.rect(7, 2, 8, 4, HOJA)


def _icono_uchuva(lz):
    circulo_lleno(lz, 7.5, 9, 4.5, UCHUVA, (220, 140, 20), (255, 210, 110))
    for x in range(3, 13, 3):
        lz.rect(x, 4, x + 1, 6, CAPACHO)
    lz.rect(7, 2, 8, 3, HOJA_OSC)


def _icono_guayaba(lz):
    circulo_lleno(lz, 7.5, 9, 5, GUAYABA, (160, 180, 70), (220, 236, 140))
    lz.rect(6, 7, 9, 10, GUAYABA_ROSA)
    lz.rect(7, 2, 8, 4, MADERA_OSC)


def _icono_tomate(lz):
    for y in range(3, 15):
        for x in range(3, 13):
            if ((x - 7.5) / 4) ** 2 + ((y - 9) / 5.5) ** 2 <= 1:
                lz.p(x, y, TOMATE_ARBOL if x > 5 else (240, 110, 70))
    lz.rect(7, 1, 8, 3, HOJA_OSC)


def _icono_durazno(lz):
    circulo_lleno(lz, 7.5, 9, 5, DURAZNO, DURAZNO_ROJO, (255, 200, 140))
    lz.rect(7, 4, 7, 13, DURAZNO_ROJO)
    lz.rect(8, 2, 11, 3, HOJA)


def _icono_guascas(lz):
    for x in (5, 8, 11):
        lz.rect(x, 5, x, 14, PASTO_OSC)
        lz.rect(x - 1, 7, x + 1, 9, PASTO_CLA)
        lz.p(x, 4, BLANCO)
        lz.p(x + 1, 4, AMARILLO)


def _icono_hierbabuena(lz):
    lz.rect(7, 4, 8, 14, (60, 130, 60))
    for x, y in ((3, 4), (9, 4), (3, 8), (9, 8)):
        lz.rect(x, y, x + 3, y + 2, (96, 180, 90))


def _icono_berros(lz):
    for x, y in ((4, 5), (8, 4), (11, 6), (6, 8), (10, 9)):
        lz.rect(x, y, x + 2, y + 2, (70, 150, 70))
        lz.p(x, y, (120, 190, 100))
    lz.rect(5, 11, 10, 14, (60, 120, 60))


def _icono_trucha(lz):
    for x in range(2, 13):
        alto = 3 - abs(x - 7) // 2
        lz.rect(x, 8 - alto, x, 8 + alto, (150, 170, 160))
        lz.p(x, 8, (230, 130, 150))
    lz.rect(12, 5, 14, 11, (120, 140, 130))
    lz.p(4, 7, CONTORNO)
    for x, y in ((6, 6), (9, 10), (10, 6)):
        lz.p(x, y, (60, 70, 60))


def _icono_capitan(lz):
    for x in range(1, 14):
        lz.rect(x, 7, x, 10, (120, 100, 70))
        lz.p(x, 7, (150, 130, 90))
    lz.rect(12, 6, 14, 11, (100, 84, 60))
    for x in (1, 2):
        lz.p(x, 5, (100, 84, 60))
        lz.p(x, 12, (100, 84, 60))


def _icono_cana(lz):
    for i in range(12):
        lz.p(3 + i, 13 - i, GUADUA if i % 4 else GUADUA_OSC)
    lz.rect(14, 1, 14, 9, BLANCO_SOMBRA)
    lz.rect(3, 11, 5, 13, MADERA_OSC)


ICONOS = ("mora", "uchuva", "guayaba", "tomate_arbol", "durazno", "guascas",
          "hierbabuena", "berros", "trucha", "capitan", "cana_pesca")
DIBUJOS_ICONO = {
    "mora": _icono_mora, "uchuva": _icono_uchuva, "guayaba": _icono_guayaba,
    "tomate_arbol": _icono_tomate, "durazno": _icono_durazno, "guascas": _icono_guascas,
    "hierbabuena": _icono_hierbabuena, "berros": _icono_berros, "trucha": _icono_trucha,
    "capitan": _icono_capitan, "cana_pesca": _icono_cana,
}


# ---------------------------------------------------------------- main
# ---------------------------------------------------------------- zonas altas
def frailejon(semilla):
    """Frailejón del páramo: tronco cubierto de hojas secas y roseta plateada arriba."""
    lz = Lienzo(20, 32, semilla)
    lz.rect(8, 12, 11, 31, (110, 92, 70))
    for y in range(12, 31, 2):
        lz.rect(7, y, 12, y, (140, 120, 90))
    for i in range(14):
        ang = i / 14 * 6.283
        for r in range(2, 8):
            x = round(10 + math.cos(ang) * r)
            y = round(9 + math.sin(ang) * r * 0.6)
            lz.p(x, y, (176, 190, 160) if r < 6 else (150, 168, 140))
    circulo_lleno(lz, 10, 9, 2.5, (200, 210, 180), (170, 184, 150), (226, 232, 210))
    lz.contorno()
    return lz


def helecho(semilla):
    lz = Lienzo(16, 16, semilla)
    for ang in (-1.2, -0.6, 0.0, 0.6, 1.2):
        for r in range(1, 8):
            x = round(8 + math.sin(ang) * r)
            y = round(15 - math.cos(ang) * r)
            lz.p(x, y, (70, 140, 70) if r % 2 else (96, 166, 84))
            lz.p(x + 1, y, (52, 110, 54))
    lz.contorno((30, 58, 26))
    return lz


def arbol_niebla(semilla):
    """Árbol del bosque de niebla: copa oscura, musgo colgando y orquídeas."""
    lz = Lienzo(36, 56, semilla)
    sombra(lz, 18, 53, 11, 3)
    lz.rect(15, 30, 20, 54, (90, 70, 52))
    lz.rect(15, 30, 16, 54, (116, 96, 70))
    for y in (34, 40, 46):
        lz.rect(14, y, 21, y + 1, (92, 130, 70))
    copa(lz, ((18, 16, 14), (8, 24, 8), (28, 24, 8), (18, 28, 9)), (44, 96, 56), (32, 72, 44), (66, 124, 72), (18, 18))
    for _ in range(10):
        x = lz.azar.randint(4, 31)
        y0 = lz.azar.randint(20, 32)
        if lz.get(x, y0)[3]:
            lz.rect(x, y0, x, y0 + lz.azar.randint(3, 7), (120, 150, 90))
    for x, y in ((21, 38), (13, 44), (22, 48)):
        lz.p(x, y, (214, 110, 200)); lz.p(x + 1, y, (240, 160, 230)); lz.p(x, y + 1, (190, 80, 170))
    lz.contorno()
    return lz


def estalagmita(semilla):
    lz = Lienzo(16, 24, semilla)
    for y in range(4, 24):
        ancho = (y - 4) * 6 // 20 + 1
        for x in range(8 - ancho, 8 + ancho):
            lz.p(x, y, (120, 112, 104) if x < 8 else (96, 88, 82))
    lz.contorno((36, 32, 32))
    return lz


def guacharo():
    """Guácharo, el pájaro nocturno de la cueva: 2 cuadros de 8x8 (alas arriba y abajo)."""
    lz = Lienzo(16, 8, 3)
    for cuadro, alas in ((0, -1), (1, 1)):
        ox = cuadro * 8
        lz.rect(ox + 3, 3, ox + 4, 5, (150, 84, 50))
        lz.p(ox + 4, 3, (240, 220, 160))
        for x in (0, 1, 2, 5, 6, 7):
            lz.p(ox + x, 4 + alas * (1 if x in (0, 7) else 0), (120, 66, 40))
    return lz


def niebla(semilla):
    """Nube baja y blanda para el bosque de niebla y el páramo."""
    lz = Lienzo(96, 32, semilla)
    for y in range(32):
        for x in range(96):
            d = ((x - 48) / 48) ** 2 + ((y - 16) / 16) ** 2
            if d < 1:
                alfa = int((1 - d) * 70 * (0.75 + 0.25 * lz.azar.random()))
                lz.p(x, y, (236, 240, 244, alfa))
    return lz


def ojo_de_agua():
    """El nacimiento: agua que brota entre piedras con musgo."""
    lz = Lienzo(48, 32, 41)
    circulo_lleno(lz, 24, 20, 14, (70, 140, 190), (50, 110, 160), (120, 180, 220))
    for cx, cy, r in ((10, 12, 6), (36, 10, 7), (24, 7, 5), (8, 24, 5), (40, 24, 5)):
        circulo_lleno(lz, cx, cy, r, PIEDRA, PIEDRA_OSC, PIEDRA_CLA)
        lz.rect(cx - 2, cy - r, cx + 2, cy - r + 1, (78, 132, 66))
    for x in (20, 24, 28):
        lz.rect(x, 18, x + 1, 22, (220, 240, 250))
    lz.contorno()
    return lz


def vivero():
    """Vivero de árboles nativos: bolsas negras con plántulas."""
    lz = Lienzo(48, 24, 43)
    lz.rect(2, 20, 45, 23, MADERA)
    for i, x in enumerate(range(4, 44, 6)):
        lz.rect(x, 13, x + 4, 20, (40, 40, 44))
        lz.rect(x + 2, 6 + (i % 2) * 2, x + 2, 13, (70, 130, 60))
        lz.rect(x, 7 + (i % 2) * 2, x + 4, 9 + (i % 2) * 2, (96, 166, 84))
    lz.contorno()
    return lz


def salida_cueva():
    """Claridad de la boca de la cueva vista desde adentro."""
    lz = Lienzo(48, 40, 44)
    for y in range(40):
        for x in range(48):
            d = ((x - 24) / 24) ** 2 + ((y - 40) / 40) ** 2
            if d < 1:
                lz.p(x, y, (250, 240, 200, int((1 - d) * 150)))
    return lz


def zonas_altas():
    return {
        "frailejon": frailejon(301), "frailejon_2": frailejon(302), "helecho": helecho(303),
        "arbol_niebla": arbol_niebla(304), "arbol_niebla_2": arbol_niebla(305),
        "estalagmita": estalagmita(306), "guacharo": guacharo(), "niebla": niebla(307),
        "ojo_de_agua": ojo_de_agua(), "vivero": vivero(), "salida_cueva": salida_cueva(),
    }


def main():
    tiles = SALIDA / "tiles" / "temporal"
    SPRITES.mkdir(parents=True, exist_ok=True)
    atlas_mundo().img.save(tiles / "mundo_temporal.png")
    iconos_mundo().img.save(SALIDA / "sprites" / "temporal" / "iconos_mundo.png")

    puertas = {}
    for nombre, (lz, puerta_x) in edificios().items():
        lz.img.save(SPRITES / f"{nombre}.png")
        puertas[nombre] = (lz.ancho, lz.alto, puerta_x)

    frutales = {
        "durazno": arbol_frutal(201, ((92, 150, 70), (64, 116, 52), (124, 180, 90)),
                                fruta_redonda(DURAZNO, (255, 200, 140), DURAZNO_ROJO), 10),
        "guayabo": arbol_frutal(202, ((96, 140, 60), (70, 108, 46), (130, 170, 80)),
                                fruta_redonda(GUAYABA, (230, 240, 150)), 9),
        "tomate_arbol": arbol_frutal(203, ((60, 120, 70), (40, 90, 50), (90, 150, 90)),
                                     fruta_colgante(TOMATE_ARBOL, (250, 130, 90)), 8, "alta"),
    }
    for nombre, lz in frutales.items():
        lz.img.save(SPRITES / f"arbol_{nombre}.png")
    arbusto(211, mora, 6).img.save(SPRITES / "arbusto_mora.png")
    arbusto(212, uchuva, 5, ((96, 150, 70), (70, 120, 54), (126, 176, 92))).img.save(SPRITES / "arbusto_uchuva.png")
    for i, tipo in enumerate(("guascas", "hierbabuena", "berros")):
        silvestre(tipo, 220 + i).img.save(SPRITES / f"silvestre_{tipo}.png")
    ceiba().img.save(SPRITES / "ceiba.png")

    for nombre, lz in zonas_altas().items():
        lz.img.save(SPRITES / f"{nombre}.png")

    otros = {
        "cascadas": cascadas(), "boca_cueva": boca_cueva(), "colmena": colmena(),
        "tablero_junta": tablero_junta(), "letrero": letrero_madera(), "banca": banca(),
        "farol": farol(), "chiva": chiva(), "toldo_rojo": toldo(ROJO),
        "toldo_verde": toldo(VERDE_PUERTA), "toldo_azul": toldo(AZUL_PUERTA),
        "piedra_lavar": piedra_lavar(), "canoa": canoa(), "redes": redes(),
        "pozo_trucha": pozo_trucha(), "bocin_tejo": bocin_tejo(),
        "mostrador": mostrador(), "estante_tienda": estante((ROJO, AMARILLO, VERDE_PUERTA, AZUL_PUERTA, BLANCO)),
        "estante_miel": estante((AMARILLO, (220, 160, 40), (240, 200, 90))),
        "estante_remedios": estante((BLANCO, VERDE_PUERTA, (120, 170, 220))),
        "horno_barro": horno_barro(), "vitrina_pan": vitrina_pan(), "mesa_larga": mesa_larga(),
        "silla": silla(), "tablero_corcho": tablero_corcho(), "estufa_lena": estufa_lena(),
        "cuadro_virgen": cuadro_virgen(),
        "radio_cabina": mesa_con(_radio), "equipos_antena": mesa_con(_equipos), "camilla": camilla(),
        "mariposa_amarilla": mariposa(AMARILLO, NARANJA), "mariposa_azul": mariposa((80, 140, 230), (40, 70, 160)),
        "mariposa_blanca": mariposa(BLANCO, BLANCO_SOMBRA), "abeja": abeja(),
        "gallinero": gallinero(), "letrero_mapa": letrero_mapa(),
    }
    for nombre, lz in otros.items():
        lz.img.save(SPRITES / f"{nombre}.png")

    print("Arte del mundo generado en", SPRITES)
    print("Puertas de los edificios (ancho, alto, x de la puerta):")
    for nombre, datos in puertas.items():
        print(f"  {nombre}: {datos}")


if __name__ == "__main__":
    main()
