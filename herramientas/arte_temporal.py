#!/usr/bin/env python3
"""Arte temporal de GranjaViva, dibujado por código.

Genera los tiles, el sprite de Diana y los objetos (casa, árboles, muebles)
en pixel art de 16x16 con la paleta del documento de diseño: verdes, terracota
y colores cálidos. Es arte provisional: en la Fase 4 se cambia por arte hecho
a mano.

Uso (desde la raíz del repo):
    python3 herramientas/arte_temporal.py

Después hay que correr herramientas/importar_arte_temporal.gd para que Godot
arme el TileSet y las animaciones.
"""

import colorsys
import random
from pathlib import Path

from PIL import Image

T = 16
SALIDA = Path(__file__).resolve().parent.parent / "granja-viva" / "assets"

# ---------------------------------------------------------------- paleta
CONTORNO = (42, 29, 20)
# Verdes andinos: la luz tira al amarillo (sol de páramo) y la sombra al azul.
PASTO = (98, 156, 60)
PASTO_OSC = (62, 124, 62)
PASTO_CLA = (138, 186, 64)
PASTO_BRILLO = (184, 212, 92)
PASTO_SOMBRA = (44, 98, 70)  # matas hondas y sombra fresca debajo de lo alto
# Tierra cálida, como el barro de la cordillera
TIERRA = (186, 140, 90)
TIERRA_OSC = (150, 106, 70)
TIERRA_CLA = (212, 172, 116)
ARADA = (110, 72, 50)
ARADA_OSC = (82, 52, 38)
ARADA_CLA = (136, 92, 62)
MOJADA = (72, 46, 38)
MOJADA_OSC = (52, 33, 30)
MOJADA_CLA = (96, 64, 52)
AGUA = (56, 132, 190)
AGUA_OSC = (40, 96, 156)
AGUA_CLA = (104, 180, 220)
ESPUMA = (216, 240, 248)
ORILLA = (124, 94, 56)
BLANCO = (241, 235, 218)
BLANCO_SOMBRA = (214, 204, 186)
TEJA = (190, 72, 44)
TEJA_OSC = (140, 48, 34)
TEJA_CLA = (220, 106, 62)
MADERA = (142, 90, 50)
MADERA_OSC = (104, 62, 38)
MADERA_CLA = (176, 120, 64)
VERDE_PUERTA = (50, 132, 98)
VERDE_PUERTA_OSC = (34, 98, 74)
AZUL_PUERTA = (52, 112, 178)
AZUL_PUERTA_OSC = (38, 82, 140)
VIDRIO = (50, 64, 86)
VIDRIO_BRILLO = (124, 158, 188)
GUADUA = (200, 188, 100)
GUADUA_OSC = (152, 140, 66)
GUADUA_NUDO = (120, 108, 50)
GUADUA_CLA = (226, 216, 138)
ROJO = (212, 56, 52)
ROSADO = (238, 116, 156)
AMARILLO = (246, 208, 66)
LILA = (172, 124, 222)
NARANJA = (244, 138, 36)
PARED_INT = (214, 190, 150)
PARED_INT_OSC = (190, 164, 124)
SOMBRA_SUELO = (20, 42, 46, 100)  # sombra semitransparente en el suelo, fresca y azulada
BELLOTA = (122, 42, 72)  # flor morada del plátano (con brillo TEJA_OSC)


_VIVOS = {}


def vivo(c):
    """La curva de color del juego: todo lo que se pinta pasa por aquí.

    Sube un poco el contraste y la saturación (más a lo que ya tiene color; los
    blancos, grises y el contorno casi no cambian) y corre el matiz según la luz:
    en los verdes lo claro se va al amarillo y lo oscuro al azul, en las tierras y
    maderas lo claro se dora y lo oscuro se enrojece, y el agua clara tira a
    turquesa. Así cada rampa de tres tonos tiene temperatura y no solo brillo.
    """
    clave = c[:3]
    if clave not in _VIVOS:
        r, g, b = (v / 255 for v in clave)
        h, l, s = colorsys.rgb_to_hls(r, g, b)
        grados = h * 360
        luz = 0.5 + (l - 0.5) * 1.08
        peso = min(1.0, max(0.0, (s - 0.06) / 0.25))
        # Las tierras y maderas suben menos: si no, el camino se vuelve naranja.
        sat = min(1.0, s * (1.0 + (0.12 if 5 <= grados < 55 else 0.25) * peso))
        if 55 <= grados <= 170:
            grados -= max(-1.0, min(1.0, (l - 0.42) / 0.16)) * 12 * peso
        elif 5 <= grados < 55:
            grados += max(-1.0, min(1.0, (l - 0.45) / 0.2)) * 5 * peso
        elif 185 <= grados <= 240:
            grados -= max(-1.0, min(1.0, (l - 0.5) / 0.2)) * 6 * peso
        r, g, b = colorsys.hls_to_rgb((grados % 360) / 360, max(0.0, min(1.0, luz)), sat)
        _VIVOS[clave] = (round(r * 255), round(g * 255), round(b * 255))
    return _VIVOS[clave] + tuple(c[3:])


class Lienzo:
    """Imagen RGBA con ayudas para dibujar píxel a píxel."""

    def __init__(self, ancho, alto, semilla=1):
        self.img = Image.new("RGBA", (ancho, alto), (0, 0, 0, 0))
        self.px = self.img.load()
        self.ancho, self.alto = ancho, alto
        self.azar = random.Random(semilla)

    def p(self, x, y, c):
        """Pinta un píxel; el color pasa por vivo() (ver arriba)."""
        if 0 <= x < self.ancho and 0 <= y < self.alto:
            c = vivo(c)
            self.px[x, y] = c if len(c) == 4 else c + (255,)

    def get(self, x, y):
        return self.px[x, y]

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.p(x, y, c)

    def ruido(self, x0, y0, x1, y1, base, motas, prob):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.p(x, y, self.azar.choice(motas) if self.azar.random() < prob else base)

    def contorno(self, color=CONTORNO):
        """Dibuja un borde de 1 px alrededor de todo lo que no es transparente."""
        lleno = {(x, y) for y in range(self.alto) for x in range(self.ancho) if self.px[x, y][3] > 200}
        for x, y in list(lleno):
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                v = (x + dx, y + dy)
                if v not in lleno and 0 <= v[0] < self.ancho and 0 <= v[1] < self.alto and self.px[v][3] == 0:
                    self.p(v[0], v[1], color)

    def contorno_tenido(self, color=CONTORNO, mezcla=0.45):
        """Como contorno(), pero cada píxel del borde toma algo del color de adentro
        (oscurecido): el follaje queda con borde verde oscuro y no café."""
        lleno = {(x, y) for y in range(self.alto) for x in range(self.ancho) if self.px[x, y][3] > 200}
        borde = {}
        for x, y in lleno:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                v = (x + dx, y + dy)
                if v not in lleno and 0 <= v[0] < self.ancho and 0 <= v[1] < self.alto and self.px[v][3] == 0:
                    borde.setdefault(v, []).append(self.px[x, y][:3])
        for (x, y), adentro in borde.items():
            media = [sum(c[i] for c in adentro) / len(adentro) for i in range(3)]
            c = tuple(round(color[i] * (1 - mezcla) + media[i] * 0.4 * mezcla) for i in range(3))
            self.px[x, y] = c + (255,)

    def pegar(self, otro, x, y):
        self.img.alpha_composite(otro.img, (x, y))


# ---------------------------------------------------------------- tiles
def pasto(lz, ox, oy, variante):
    """Pasto de 16x16. Las tres variantes tienen el mismo brillo medio (cambian de
    sitio las matas, no cuántas hay) para que el suelo no se vea a cuadros."""
    lz.ruido(ox, oy, ox + 15, oy + 15, PASTO, (PASTO_OSC, PASTO_CLA, PASTO), 0.1)
    # Matitas oscuras en forma de "v" (sombra fresca) y briznas con luz
    for _ in range(2):
        x, y = ox + lz.azar.randint(1, 14), oy + lz.azar.randint(2, 14)
        c = lz.azar.choice((PASTO_OSC, PASTO_OSC, PASTO_SOMBRA))
        lz.p(x, y, c)
        lz.p(x - 1, y - 1, c)
        lz.p(x + 1, y - 1, c)
        lz.p(x, y - 1, PASTO_CLA)
    for _ in range(2 + variante % 2):
        x, y = ox + lz.azar.randint(0, 15), oy + lz.azar.randint(1, 15)
        lz.p(x, y, PASTO_BRILLO)
        lz.p(x, y - 1, PASTO_CLA)


def pasto_variado(lz, ox, oy, cual):
    """Casillas de pasto para romper la repetición (fila 9 del atlas). Se pueden
    arar como el pasto normal. [cual]: 0 margaritas, 1 botoncillos, 2 trébol,
    3 piedritas, 4 parche de sol, 5 hojarasca, 6 pasto alto (se mece), 7 flores
    de monte lila y rosadas."""
    pasto(lz, ox, oy, cual)
    az = lz.azar

    def sitio(margen=2):
        return ox + az.randint(margen, 15 - margen), oy + az.randint(margen, 15 - margen)

    if cual == 0:
        for _ in range(3):
            x, y = sitio()
            lz.p(x - 1, y, BLANCO)
            lz.p(x + 1, y, BLANCO_SOMBRA)
            lz.p(x, y - 1, BLANCO)
            lz.p(x, y, AMARILLO)
            lz.p(x, y + 1, PASTO_SOMBRA)
    elif cual == 1:
        for _ in range(4):
            x, y = sitio()
            lz.p(x, y, AMARILLO)
            lz.p(x + 1, y, NARANJA)
            lz.p(x, y + 1, PASTO_OSC)
    elif cual == 2:
        for _ in range(3):
            x, y = sitio(3)
            for dx, dy in ((0, 0), (-1, -1), (1, -1), (0, -2)):
                lz.p(x + dx, y + dy, PASTO_SOMBRA)
            lz.p(x - 1, y - 2, PASTO_OSC)
            lz.p(x + 1, y - 2, PASTO_OSC)
            lz.p(x, y - 1, PASTO_CLA)
    elif cual == 3:
        for i in range(3):
            x, y = sitio(3)
            ancho = 2 if i else 3
            lz.rect(x, y, x + ancho - 1, y, (178, 172, 160))
            lz.rect(x, y + 1, x + ancho - 1, y + 1, (130, 124, 116))
            lz.p(x, y, (206, 200, 188))
            lz.p(x + ancho, y + 1, PASTO_SOMBRA)
    elif cual == 4:
        # Parche de sol: briznas claras sueltas, más juntas al centro
        for _ in range(14):
            x = ox + round(7.5 + az.gauss(0, 3.2))
            y = oy + round(8 + az.gauss(0, 3.0))
            if ox <= x <= ox + 15 and oy + 1 <= y <= oy + 15:
                lz.p(x, y, PASTO_CLA)
                lz.p(x, y - 1, PASTO_BRILLO if az.random() < 0.4 else PASTO_CLA)
    elif cual == 5:
        for _ in range(4):
            x, y = sitio()
            c = az.choice((TIERRA_CLA, (214, 150, 70), MADERA_CLA))
            lz.p(x, y, c)
            lz.p(x + 1, y, c)
            lz.p(x + 1, y + 1, MADERA)
    elif cual == 6:
        # Dos matas de pasto alto: briznas de distinto alto, abiertas hacia los lados
        for mx, my in ((4, 12), (11, 15)):
            for inclina in (-2, -1, 0, 1, 2):
                alto = az.randint(5, 8) - abs(inclina)
                for j in range(alto + 1):
                    x = ox + mx + round(inclina * (j / alto) ** 1.5 * 2)
                    c = PASTO_SOMBRA if j < 2 else (PASTO_OSC if j < alto * 0.6 else PASTO_CLA)
                    lz.p(x, oy + my - j, c)
    elif cual == 7:
        for _ in range(4):
            x, y = sitio()
            c = az.choice((LILA, ROSADO))
            lz.p(x, y, c)
            lz.p(x + 1, y - 1, c)
            lz.p(x - 1, y - 1, c)
            lz.p(x, y + 1, PASTO_SOMBRA)


def flores(lz, ox, oy):
    pasto(lz, ox, oy, 1)
    for _ in range(4):
        x, y = ox + lz.azar.randint(2, 13), oy + lz.azar.randint(2, 13)
        c = lz.azar.choice((ROJO, AMARILLO, LILA, ESPUMA, ROSADO))
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            lz.p(x + dx, y + dy, c)
        lz.p(x, y, AMARILLO if c != AMARILLO else NARANJA)


def arada(lz, ox, oy, base, osc, cla):
    lz.ruido(ox, oy, ox + 15, oy + 15, base, (osc, cla), 0.1)
    for fila in range(0, 16, 4):
        lz.rect(ox, oy + fila, ox + 15, oy + fila, cla)
        lz.rect(ox, oy + fila + 3, ox + 15, oy + fila + 3, osc)


def guadua_h(lz, ox, y, x0=0, x1=15):
    lz.rect(ox + x0, y, ox + x1, y + 2, GUADUA)
    lz.rect(ox + x0, y, ox + x1, y, GUADUA_CLA)
    lz.rect(ox + x0, y + 2, ox + x1, y + 2, GUADUA_OSC)
    lz.rect(ox + x0, y - 1, ox + x1, y - 1, CONTORNO)
    lz.rect(ox + x0, y + 3, ox + x1, y + 3, CONTORNO)
    for x in range(x0 + 2, x1 + 1, 6):
        lz.rect(ox + x, y, ox + x, y + 2, GUADUA_NUDO)


def poste(lz, ox, oy, x, y0, y1):
    lz.rect(ox + x - 1, oy + y0, ox + x + 2, oy + y1, CONTORNO)
    lz.rect(ox + x, oy + y0 + 1, ox + x + 1, oy + y1, MADERA)
    lz.rect(ox + x, oy + y0 + 1, ox + x, oy + y1, MADERA_CLA)


def cerca_h(lz, ox, oy):
    guadua_h(lz, ox, oy + 6)
    guadua_h(lz, ox, oy + 11)
    poste(lz, ox, oy, 7, 3, 15)


def cerca_v(lz, ox, oy):
    lz.rect(ox + 6, oy, ox + 9, oy + 15, CONTORNO)
    lz.rect(ox + 7, oy, ox + 8, oy + 15, GUADUA)
    lz.rect(ox + 7, oy, ox + 7, oy + 15, GUADUA_CLA)
    for y in (3, 9, 15):
        lz.rect(ox + 7, oy + y, ox + 8, oy + y, GUADUA_NUDO)


def cerca_poste(lz, ox, oy):
    poste(lz, ox, oy, 7, 3, 15)


def arbusto(lz, ox, oy):
    sub = Lienzo(16, 16, 11)
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + ((y - 9) * 1.25) ** 2) ** 0.5
            if d <= 6.5:
                luz = (x - 7.5) + (y - 9)
                c = (58, 112, 50) if luz > 2 else (78, 140, 62) if luz > -4 else (104, 166, 78)
                sub.p(x, y, c)
    for x, y in ((5, 8), (9, 10), (7, 12), (10, 7)):
        sub.p(x, y, ROJO)
    sub.contorno()
    lz.pegar(sub, ox, oy)


def piso_madera(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, MADERA_CLA, (MADERA,), 0.15)
    for fila in range(0, 16, 4):
        lz.rect(ox, oy + fila + 3, ox + 15, oy + fila + 3, MADERA_OSC)
        corte = (fila * 5) % 16
        lz.rect(ox + corte, oy + fila, ox + corte, oy + fila + 2, MADERA_OSC)


def pared_interior(lz, ox, oy, alta):
    lz.ruido(ox, oy, ox + 15, oy + 15, PARED_INT, (PARED_INT_OSC,), 0.08)
    if alta:
        lz.rect(ox, oy, ox + 15, oy + 3, MADERA_OSC)
        lz.rect(ox, oy + 1, ox + 15, oy + 1, MADERA)
    else:
        lz.rect(ox, oy + 11, ox + 15, oy + 15, VERDE_PUERTA)
        lz.rect(ox, oy + 11, ox + 15, oy + 11, VERDE_PUERTA_OSC)
        lz.rect(ox, oy + 15, ox + 15, oy + 15, CONTORNO)


def tapete(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, (170, 60, 56), ((158, 52, 50),), 0.1)
    for y in (1, 14):
        lz.rect(ox, oy + y, ox + 15, oy + y, AMARILLO)
    for x in range(1, 16, 5):
        lz.rect(ox + x, oy + 5, ox + x + 2, oy + 10, AMARILLO)
        lz.rect(ox + x + 1, oy + 6, ox + x + 1, oy + 9, (60, 110, 160))


def roca(lz, ox, oy):
    sub = Lienzo(16, 16, 5)
    for y in range(16):
        for x in range(16):
            d = (((x - 7.5) / 6.5) ** 2 + ((y - 10) / 4.5) ** 2) ** 0.5
            if d <= 1:
                sub.p(x, y, (150, 146, 136) if (x + y) > 18 else (178, 174, 162))
    sub.contorno()
    lz.pegar(sub, ox, oy)


def arada_rica(lz, ox, oy, mojada):
    """Tierra arada con mucho compost: más oscura, con raicillas y un brillo."""
    base, surco = (MOJADA_OSC, MOJADA) if mojada else (ARADA_OSC, ARADA)
    lz.ruido(ox, oy, ox + 15, oy + 15, base, (surco,), 0.1)
    for fila in range(0, 16, 4):
        lz.rect(ox, oy + fila, ox + 15, oy + fila, surco)
    for _ in range(5):
        x, y = ox + lz.azar.randint(0, 14), oy + lz.azar.randint(1, 15)
        if (y - oy) % 4:
            lz.p(x, y, PASTO_OSC)
            if lz.azar.random() < 0.5:
                lz.p(x + 1, y, PASTO_OSC)
    for _ in range(2):
        x, y = ox + lz.azar.randint(1, 14), oy + lz.azar.randint(0, 3) * 4
        lz.p(x, y, MOJADA_CLA if mojada else ARADA_CLA)


def arada_cansada(lz, ox, oy, mojada):
    """Tierra arada gastada: clara y polvosa, con grietas finas."""
    if mojada:
        base, motas, surco, grieta = ORILLA, (ARADA_CLA,), TIERRA_OSC, ARADA_OSC
    else:
        base, motas, surco, grieta = TIERRA_OSC, (TIERRA,), TIERRA, ORILLA
    lz.ruido(ox, oy, ox + 15, oy + 15, base, motas, 0.1)
    for fila in range(0, 16, 4):
        lz.rect(ox, oy + fila, ox + 15, oy + fila, surco)
    for _ in range(3):
        x, y = ox + lz.azar.randint(1, 11), oy + lz.azar.randint(1, 14)
        for i in range(lz.azar.randint(3, 5)):
            lz.p(x + i, y + (i % 2) - (i // 3), grieta)


# Bits de vecinos iguales: N=1, E=2, S=4, O=8 (coinciden con los terrains de Godot)
N, E, S, O = 1, 2, 4, 8


def agua(lz, ox, oy, mascara):
    lz.ruido(ox, oy, ox + 15, oy + 15, AGUA, (AGUA_OSC,), 0.08)
    for x, y in ((3, 4), (10, 9), (5, 13)):
        lz.rect(ox + x, oy + y, ox + x + 2, oy + y, AGUA_CLA)
    # Orillas: pasto, borde de tierra y espuma donde el vecino no es agua
    for lado, abierto in ((N, not mascara & N), (S, not mascara & S), (E, not mascara & E), (O, not mascara & O)):
        if not abierto:
            continue
        for i in range(16):
            capas = [PASTO, PASTO_OSC, ORILLA, ESPUMA]
            for prof, c in enumerate(capas):
                x, y = {N: (i, prof), S: (i, 15 - prof), E: (15 - prof, i), O: (prof, i)}[lado]
                lz.p(ox + x, oy + y, c)
    # Esquinas redondeadas donde se abren dos lados seguidos
    for (a, b), (cx, cy) in (((N, O), (0, 0)), ((N, E), (15, 0)), ((S, O), (0, 15)), ((S, E), (15, 15))):
        if not mascara & a and not mascara & b:
            for dy in range(6):
                for dx in range(6):
                    if dx + dy < 6:
                        x = cx + dx if cx == 0 else cx - dx
                        y = cy + dy if cy == 0 else cy - dy
                        lz.p(ox + x, oy + y, PASTO if dx + dy < 4 else ORILLA)


def camino(lz, ox, oy, mascara):
    lz.ruido(ox, oy, ox + 15, oy + 15, TIERRA, (TIERRA_OSC, TIERRA_CLA), 0.15)
    for _ in range(2):
        x, y = ox + lz.azar.randint(2, 12), oy + lz.azar.randint(2, 12)
        lz.rect(x, y, x + 1, y, (160, 150, 140))
        lz.p(x, y + 1, TIERRA_OSC)
    for lado in (N, S, E, O):
        if mascara & lado:
            continue
        for i in range(16):
            prof = lz.azar.choice((1, 2, 2, 3))
            for d in range(prof + 1):
                x, y = {N: (i, d), S: (i, 15 - d), E: (15 - d, i), O: (d, i)}[lado]
                lz.p(ox + x, oy + y, TIERRA_OSC if d == prof else lz.azar.choice((PASTO, PASTO, PASTO_OSC)))


def muro(lz, ox, oy):
    """Muro visto desde arriba: viga de madera oscura con borde claro."""
    lz.ruido(ox, oy, ox + 15, oy + 15, MADERA_OSC, ((96, 58, 32),), 0.15)
    lz.rect(ox + 2, oy + 2, ox + 13, oy + 13, (86, 54, 30))
    lz.rect(ox + 2, oy + 2, ox + 13, oy + 2, MADERA)


def umbral(lz, ox, oy):
    """Piso de la puerta con un tapete de fique."""
    piso_madera(lz, ox, oy)
    lz.rect(ox + 1, oy + 3, ox + 14, oy + 14, (196, 160, 100))
    for y in range(4, 14, 2):
        lz.rect(ox + 2, oy + y, ox + 13, oy + y, (170, 134, 80))


def maleza(lz, ox, oy):
    """Maleza alta sobre pasto: no estorba al caminar pero no deja arar."""
    pasto(lz, ox, oy, 2)
    colores = ((128, 146, 52), (150, 160, 64), (104, 128, 44), (176, 170, 84))
    for x in range(0, 16):
        if lz.azar.random() < 0.25:
            continue
        alto = lz.azar.randint(7, 14)
        c = lz.azar.choice(colores)
        inclina = lz.azar.choice((-1, 0, 0, 1))
        for i in range(alto):
            y = 15 - i
            lz.p(ox + x + (inclina if i > alto * 2 // 3 else 0), oy + y, c if i > 1 else (70, 88, 34))
        if lz.azar.random() < 0.35:
            lz.p(ox + x + inclina, oy + 15 - alto, (214, 200, 130))


def camino_piedra(lz, ox, oy):
    lz.ruido(ox, oy, ox + 15, oy + 15, TIERRA, (TIERRA_OSC,), 0.15)
    for x0, y0, w, h in ((0, 0, 7, 6), (8, 1, 7, 5), (1, 8, 6, 7), (9, 8, 6, 6)):
        lz.rect(ox + x0, oy + y0, ox + x0 + w - 1, oy + y0 + h - 1, (176, 172, 160))
        lz.rect(ox + x0, oy + y0, ox + x0 + w - 1, oy + y0, (204, 200, 188))
        lz.rect(ox + x0, oy + y0 + h - 1, ox + x0 + w - 1, oy + y0 + h - 1, (136, 130, 120))


def cerca_union(lz, ox, oy, mascara):
    """Cerca de madera que se une con sus vecinas: poste al centro y travesaños hacia cada lado unido."""
    if mascara & O:
        for y in (6, 10):
            lz.rect(ox, oy + y, ox + 7, oy + y + 1, GUADUA)
            lz.rect(ox, oy + y, ox + 7, oy + y, GUADUA_CLA)
            lz.rect(ox, oy + y + 2, ox + 7, oy + y + 2, CONTORNO)
    if mascara & E:
        for y in (6, 10):
            lz.rect(ox + 8, oy + y, ox + 15, oy + y + 1, GUADUA)
            lz.rect(ox + 8, oy + y, ox + 15, oy + y, GUADUA_CLA)
            lz.rect(ox + 8, oy + y + 2, ox + 15, oy + y + 2, CONTORNO)
    if mascara & N:
        lz.rect(ox + 7, oy, ox + 8, oy + 6, GUADUA)
        lz.rect(ox + 7, oy, ox + 7, oy + 6, GUADUA_CLA)
    if mascara & S:
        lz.rect(ox + 7, oy + 9, ox + 8, oy + 15, GUADUA)
        lz.rect(ox + 7, oy + 9, ox + 7, oy + 15, GUADUA_CLA)
    lz.rect(ox + 6, oy + 3, ox + 9, oy + 13, CONTORNO)
    lz.rect(ox + 7, oy + 4, ox + 8, oy + 13, MADERA)
    lz.rect(ox + 7, oy + 4, ox + 7, oy + 13, MADERA_CLA)
    lz.rect(ox + 6, oy + 13, ox + 9, oy + 13, CONTORNO)


def atlas_tiles():
    lz = Lienzo(8 * T, 10 * T, 7)
    pasto(lz, 0, 0, 0)
    pasto(lz, 16, 0, 1)
    pasto(lz, 32, 0, 2)
    flores(lz, 48, 0)
    flores(lz, 64, 0)
    arada(lz, 80, 0, ARADA, ARADA_OSC, ARADA_CLA)
    arada(lz, 96, 0, MOJADA, MOJADA_OSC, MOJADA_CLA)
    pasto(lz, 112, 0, 0)
    roca(lz, 112, 0)

    for i, f in enumerate((cerca_h, cerca_v, cerca_poste)):
        pasto(lz, i * 16, 16, i)
        f(lz, i * 16, 16)
    pasto(lz, 48, 16, 2)
    arbusto(lz, 48, 16)
    piso_madera(lz, 64, 16)
    pared_interior(lz, 80, 16, True)
    pared_interior(lz, 96, 16, False)
    tapete(lz, 112, 16)

    for m in range(16):
        agua(lz, (m % 8) * 16, 32 + (m // 8) * 16, m)
        camino(lz, (m % 8) * 16, 64 + (m // 8) * 16, m)
    muro(lz, 0, 96)
    umbral(lz, 16, 96)
    maleza(lz, 32, 96)
    camino_piedra(lz, 48, 96)
    # Cercas: transparentes, se dibujan en la capa de objetos encima del suelo
    for m in range(16):
        cerca_union(lz, (m % 8) * 16, 112 + (m // 8) * 16, m)
    # Suelo vivo (fila 6, columnas 4 a 7): tierra rica y cansada, seca y mojada.
    # Van al final para no cambiar el azar de los tiles de antes.
    arada_rica(lz, 64, 96, False)
    arada_rica(lz, 80, 96, True)
    arada_cansada(lz, 96, 96, False)
    arada_cansada(lz, 112, 96, True)
    # Fila 9 (ronda 3): pasto variado para romper la repetición
    for i in range(8):
        pasto_variado(lz, i * 16, 144, i)
    return lz


# ---------------------------------------------------------------- Diana
PALETA_DIANA = {
    "K": CONTORNO, "W": (232, 220, 176), "w": (200, 186, 140), "B": (40, 32, 28),
    "H": (70, 42, 28), "S": (224, 168, 120), "s": (192, 132, 88),
    "R": (178, 64, 46), "r": (140, 46, 34), "Y": AMARILLO,
    "P": (61, 90, 138), "p": (46, 68, 108), "O": (110, 70, 40),
}

CUERPO_ABAJO = """
................
......KKKK......
.....KWWWWK.....
.....KWWWWK.....
....KBBBBBBK....
..KKWWWWWWWWKK..
.KwwwwwwwwwwwwK.
..KKHHHHHHHHKK..
...KHSSSSSSHK...
...KHKSSSSKHK...
...KHSSSSSSHK...
....KKSssSKK....
...KRRKKKKRRK...
..KRRRRYYRRRRK..
.KRRRRRYYRRRRRK.
.KSRYYYYYYYYRSK.
.KKRRRRRRRRRRKK.
..KrrrrrrrrrrK..
"""

CUERPO_ARRIBA = """
................
......KKKK......
.....KWWWWK.....
.....KWWWWK.....
....KBBBBBBK....
..KKWWWWWWWWKK..
.KwwwwwwwwwwwwK.
..KKHHHHHHHHKK..
...KHHHHHHHHK...
...KHHHHHHHHK...
...KHHHHHHHHK...
....KKHHHHKK....
...KRRKHHKRRK...
..KRRRRKHKRRRK..
.KRRRRRHHRRRRRK.
.KSRYYYYHYYYRSK.
.KKRRRRKHKRRRKK.
..KrrrrrrrrrrK..
"""

CUERPO_LADO = """
................
......KKKK......
.....KWWWWK.....
.....KWWWWK.....
....KBBBBBBK....
..KKWWWWWWWWKK..
.KwwwwwwwwwwwwK.
..KKHHHSSSKKKK..
....KHHSSSSK....
....KHHSSKSK....
....KHHSSSSSK...
.....KHSSsSK....
.....KRRKKRK....
....KHRRRYRRK...
....KHRRRYRRRK..
....KRRRRYRSSK..
....KRRRRRRRRK..
.....KrrrrrrK...
"""

PIERNAS = {
    "frente_quieta": """
...KPPPPPPPPK...
...KPPPKKPPPK...
...KPPK..KPPK...
...KppK..KppK...
...KOOK..KOOK...
...KKKK..KKKK...
""",
    "frente_paso_a": """
...KPPPPPPPPK...
...KPPPKKPPPK...
...KPPK..KPPK...
...KppK..KOOK...
...KOOK..KKKK...
...KKKK.........
""",
    "frente_paso_b": """
...KPPPPPPPPK...
...KPPPKKPPPK...
...KPPK..KPPK...
...KOOK..KppK...
...KKKK..KOOK...
.........KKKK...
""",
    "lado_quieta": """
.....KPPPPPK....
.....KPPPPPK....
.....KPPKPPK....
.....KppKppK....
.....KOOKOOK....
.....KKKKKKKK...
""",
    "lado_paso": """
.....KPPPPPK....
....KPPPKPPPK...
...KPPK...KPPK..
...KppK...KppK..
..KOOK.....KOOK.
..KKKK.....KKKK.
""",
}


def dibujar_texto(lz, ox, oy, texto, paleta):
    filas = [f for f in texto.strip("\n").split("\n")]
    for y, fila in enumerate(filas):
        for x, ch in enumerate(fila):
            if ch in paleta:
                lz.p(ox + x, oy + y, paleta[ch])


# Ojos de cada cuerpo (fila 9): al parpadear se pintan de piel en sombra
OJOS = {"abajo": ((5, 9), (10, 9)), "arriba": (), "lado": ((9, 9),)}
# Manos que se balancean al caminar: (cuadro de paso A, cuadro de paso B), cada uno
# con los píxeles que pasan a ser mano (S) o ruana (R) respecto al cuerpo quieto.
BRAZOS = {
    "abajo": ({(2, 16): "S", (2, 15): "R", (13, 14): "S", (13, 15): "R"},
              {(13, 16): "S", (13, 15): "R", (2, 14): "S", (2, 15): "R"}),
    "arriba": ({}, {}),
    "lado": ({(13, 15): "S", (11, 15): "R"}, {(10, 15): "S", (12, 15): "R"}),
}


def cerrar_ojos(lz, ox, oy, lado, paleta=None):
    for x, y in OJOS[lado]:
        lz.p(ox + x, oy + y, (paleta or PALETA_DIANA)["s"])


def mover_brazos(lz, ox, oy, lado, paso, paleta=None):
    """En los pasos las manos asoman por delante o por detrás de la ruana."""
    pal = paleta or PALETA_DIANA
    for (x, y), ch in BRAZOS[lado][paso].items():
        lz.p(ox + x, oy + y, pal[ch])
    for (x, y), ch in BRAZOS[lado][paso].items():
        if ch == "S" and lz.get(ox + x, oy + y + 1)[3] == 0:
            lz.p(ox + x, oy + y + 1, CONTORNO)


def diana():
    """Hoja de 6 columnas x 3 filas (abajo, arriba, lado) de 16x24. Columnas 0 a 3:
    caminar (quieta, paso, quieta, paso), con las manos que se balancean. Columna 4:
    respirar (el cuerpo baja 1 px con las piernas quietas); con la 0 hace la
    animación de quieta. Columna 5: parpadeo (como la 0 con los ojos cerrados)."""
    lz = Lienzo(6 * 16, 3 * 24)
    filas = (
        ("abajo", CUERPO_ABAJO, ("frente_quieta", "frente_paso_a", "frente_quieta", "frente_paso_b", "frente_quieta", "frente_quieta")),
        ("arriba", CUERPO_ARRIBA, ("frente_quieta", "frente_paso_b", "frente_quieta", "frente_paso_a", "frente_quieta", "frente_quieta")),
        ("lado", CUERPO_LADO, ("lado_quieta", "lado_paso", "lado_quieta", "lado_paso", "lado_quieta", "lado_quieta")),
    )
    for fila, (lado, cuerpo, piernas) in enumerate(filas):
        for cuadro, nombre in enumerate(piernas):
            ox, oy = cuadro * 16, fila * 24
            # En los pasos (y al respirar) el cuerpo baja 1 px: se ve el rebote
            rebote = 1 if "paso" in nombre or cuadro == 4 else 0
            dibujar_texto(lz, ox, oy + rebote, cuerpo, PALETA_DIANA)
            dibujar_texto(lz, ox, oy + 18, PIERNAS[nombre], PALETA_DIANA)
            if cuadro in (1, 3):
                mover_brazos(lz, ox, oy + rebote, lado, cuadro // 2)
            if cuadro == 5:
                cerrar_ojos(lz, ox, oy, lado)
    return lz


# ---------------------------------------------------------------- Diana trabajando
# Cuadros de 32x32 con Diana (16x24) en el mismo sitio que en su hoja de caminar:
# x de 8 a 23 y los pies en y = 27. Así, centrados, los pies no saltan al cambiar
# de animación. Lo que sobra alrededor es para la herramienta.
ACCION = 32
DIANA_X, DIANA_Y = 8, 4
METAL = (170, 176, 184)
METAL_OSC = (140, 146, 156)
METAL_CLA = (220, 224, 230)
REGADERA = (70, 130, 176)
REGADERA_OSC = (52, 100, 140)
REGADERA_CLA = (110, 168, 210)
PIEL = PALETA_DIANA["S"]
RUANA = PALETA_DIANA["R"]

# Filas de las piernas que se quitan al bajar el cuerpo (dobla las rodillas)
PIERNAS_DOBLADAS = {0: (), 1: (2,), 2: (2, 3), 3: (1, 2, 3)}

# Dónde caen las manos en cada cuerpo: se pintan de ruana cuando agarran algo
MANOS = {"abajo": ((2, 15), (13, 15)), "arriba": (), "lado": ((11, 15), (12, 15))}


def cuerpo_diana(lz, ox, oy, lado, baja=0, manos_libres=True):
    """Diana quieta mirando a [lado], con el cuerpo [baja] px más abajo y las
    piernas dobladas para que los pies sigan en el suelo."""
    cuerpo = {"abajo": CUERPO_ABAJO, "arriba": CUERPO_ARRIBA, "lado": CUERPO_LADO}[lado]
    piernas = PIERNAS["lado_quieta" if lado == "lado" else "frente_quieta"].strip("\n").split("\n")
    piernas = [f for i, f in enumerate(piernas) if i not in PIERNAS_DOBLADAS[baja]]
    if baja >= 2 and lado != "lado":
        piernas[0] = "..KPPPPPPPPPPK.."  # rodillas abiertas, en cuclillas
    x, y = ox + DIANA_X, oy + DIANA_Y
    dibujar_texto(lz, x, y + baja, cuerpo, PALETA_DIANA)
    dibujar_texto(lz, x, y + 24 - len(piernas), "\n".join(piernas), PALETA_DIANA)
    if not manos_libres:
        for mx, my in MANOS[lado]:
            lz.p(x + mx, y + baja + my, RUANA)


def mano(lz, x, y):
    lz.p(x, y, PIEL)
    lz.p(x + 1, y, PALETA_DIANA["s"])


def cabo(lz, x0, y0, x1, y1):
    """El palo de la herramienta, de la mano a la punta."""
    linea(lz, x0, y0, x1, y1, MADERA)
    if abs(x1 - x0) >= abs(y1 - y0):
        linea(lz, x0, y0 - 1, x1, y1 - 1, MADERA_CLA)
    else:
        linea(lz, x0 - 1, y0, x1 - 1, y1, MADERA_CLA)


def cabeza_herramienta(lz, herramienta, x, y, hacia):
    """La parte de metal en la punta (x, y). [hacia] es para dónde mira el filo:
    'abajo', 'arriba', 'adelante' (a la derecha) o 'atras'."""
    if herramienta == "azadon":
        # Hoja ancha y plana, de canto al palo
        if hacia in ("abajo", "arriba"):
            d = 1 if hacia == "abajo" else -1
            lz.rect(x - 2, y, x + 2, y + d, METAL)
            lz.rect(x - 2, y + 2 * d, x + 2, y + 2 * d, METAL_OSC)
            lz.p(x - 2, y, METAL_CLA)
        else:
            d = 1 if hacia == "adelante" else -1
            for i in range(4):
                lz.p(x + d, y + i, METAL if i < 3 else METAL_OSC)
                lz.p(x + 2 * d, y + i, METAL_OSC if i < 3 else METAL_CLA)
            lz.p(x, y, METAL_CLA)
    elif herramienta == "hacha":
        # Cuña de un solo lado con el filo claro
        if hacia in ("abajo", "arriba"):
            d = 1 if hacia == "abajo" else -1
            lz.rect(x, y - d, x + 3, y + d, METAL)
            lz.rect(x + 3, y - d, x + 3, y + d, METAL_CLA)
            lz.p(x + 1, y + d, METAL_OSC)
        else:
            d = 1 if hacia == "adelante" else -1
            lz.rect(min(x, x + 3 * d), y - 1, max(x, x + 3 * d), y + 2, METAL)
            lz.rect(x + 3 * d, y - 2, x + 3 * d, y + 3, METAL_CLA)
            lz.p(x + d, y + 2, METAL_OSC)
    else:
        # Pico: dos puntas curvas a lado y lado del palo
        if hacia in ("abajo", "arriba"):
            d = 1 if hacia == "abajo" else -1
            lz.rect(x - 3, y, x + 3, y, METAL)
            lz.p(x - 4, y + d, METAL_OSC)
            lz.p(x + 4, y + d, METAL_OSC)
            lz.p(x - 1, y, METAL_CLA)
        else:
            d = 1 if hacia == "adelante" else -1
            lz.rect(x, y - 3, x, y + 3, METAL)
            lz.p(x - d, y - 4, METAL_OSC)
            lz.p(x - d, y + 4, METAL_OSC)
            lz.p(x, y - 1, METAL_CLA)


def herramienta_suelta(herramienta, mano_xy, punta, hacia):
    """Palo y metal en su propio lienzo, con contorno, para pegarlo sobre o bajo Diana."""
    sub = Lienzo(ACCION, ACCION)
    cabo(sub, *mano_xy, *punta)
    cabeza_herramienta(sub, herramienta, *punta, hacia)
    sub.contorno()
    return sub


# Golpe con azadón, hacha o pico. Por cuadro: (lado, baja, mano, punta, filo, ¿delante de Diana?)
# Cuadro 0 levanta, 1 golpea, 2 apoya (aún en el suelo), 3 vuelve.
GOLPES = {
    "abajo": (
        (0, (15, 15), (15, 1), "abajo", False),
        (1, (15, 20), (15, 29), "abajo", True),
        (1, (15, 20), (15, 29), "abajo", True),
        (0, (12, 19), (6, 10), "atras", True),
    ),
    "arriba": (
        (0, (15, 16), (15, 0), "arriba", True),
        (1, (15, 14), (15, 3), "abajo", False),
        (1, (15, 14), (15, 4), "abajo", False),
        (0, (19, 16), (25, 7), "arriba", False),
    ),
    "lado": (
        (0, (15, 15), (8, 2), "atras", False),
        (1, (20, 19), (28, 26), "abajo", True),
        (1, (20, 19), (28, 26), "abajo", True),
        (0, (19, 17), (26, 9), "adelante", True),
    ),
}


def golpe(lz, ox, oy, herramienta, lado, cuadro):
    baja, mano_xy, punta, hacia, delante = GOLPES[lado][cuadro]
    hta = herramienta_suelta(herramienta, mano_xy, punta, hacia)
    sub = Lienzo(ACCION, ACCION)
    if not delante:
        sub.pegar(hta, 0, 0)
    cuerpo_diana(sub, 0, 0, lado, baja, manos_libres=False)
    if delante:
        sub.pegar(hta, 0, 0)
        mano(sub, mano_xy[0] - 1 if lado != "lado" else mano_xy[0], mano_xy[1])
    lz.pegar(sub, ox, oy)


def regadera_suelta(x, y, inclinada):
    """Regadera de 6x4 con la boca a la derecha; inclinada, la boca baja."""
    sub = Lienzo(ACCION, ACCION)
    sub.rect(x, y, x + 5, y + 3, REGADERA)
    sub.rect(x, y, x + 5, y, REGADERA_CLA)
    sub.rect(x + 1, y - 2, x + 4, y - 2, REGADERA_OSC)  # asa
    sub.p(x + 1, y - 1, REGADERA_OSC)
    sub.p(x + 4, y - 1, REGADERA_OSC)
    pico = ((6, 2), (7, 3), (8, 4)) if inclinada else ((6, 1), (7, 0), (8, -1))
    for dx, dy in pico:
        sub.p(x + dx, y + dy, REGADERA)
    sub.contorno()
    return sub


def gotas(lz, x, y, cuantas, semilla):
    azar = random.Random(semilla)
    for i in range(cuantas):
        gx, gy = x + azar.randint(-1, 1), y + i * 2 + azar.randint(0, 1)
        lz.p(gx, gy, AGUA_CLA if i % 2 else ESPUMA)


# Regar. Por cuadro: (lado, baja, (x, y) de la regadera, inclinada, cuántas gotas)
RIEGOS = {
    "abajo": ((0, (12, 18), False, 0), (0, (12, 19), True, 2), (1, (12, 19), True, 4), (0, (12, 19), True, 3)),
    "arriba": ((0, (20, 13), False, 0), (0, (20, 14), True, 1), (1, (20, 14), True, 2), (0, (20, 14), True, 2)),
    "lado": ((0, (18, 16), False, 0), (0, (19, 17), True, 2), (1, (19, 17), True, 4), (0, (19, 17), True, 3)),
}


def regar(lz, ox, oy, lado, cuadro):
    baja, (rx, ry), inclinada, cuantas = RIEGOS[lado][cuadro]
    sub = Lienzo(ACCION, ACCION)
    lata = regadera_suelta(rx, ry + baja, inclinada)
    if lado == "arriba":
        sub.pegar(lata, 0, 0)  # de espaldas la regadera queda detrás de Diana
    cuerpo_diana(sub, 0, 0, lado, baja, manos_libres=lado == "arriba")
    if lado != "arriba":
        sub.pegar(lata, 0, 0)
        mano(sub, rx + 1, ry + baja - 1)
    if cuantas:
        gotas(sub, rx + 9, ry + baja + 6, cuantas, cuadro + len(lado))
    lz.pegar(sub, ox, oy)


# Agacharse a sembrar o a recoger. Por cuadro: cuánto baja y dónde toca la mano (o None)
AGACHADAS = {
    "abajo": ((1, None), (3, (14, 28)), (2, None)),
    "arriba": ((1, None), (3, None), (2, None)),
    "lado": ((1, None), (3, (22, 27)), (2, None)),
}


def agacharse(lz, ox, oy, lado, cuadro):
    baja, toca = AGACHADAS[lado][cuadro]
    sub = Lienzo(ACCION, ACCION)
    cuerpo_diana(sub, 0, 0, lado, baja, manos_libres=toca is None)
    if toca:
        # El brazo baja por delante de la ruana hasta el suelo
        bx, by = toca
        for y in range(by - 3, by):
            sub.p(bx - 1, y, CONTORNO)
            manga = y == by - 3
            sub.p(bx, y, RUANA if manga else PIEL)
            sub.p(bx + 1, y, PALETA_DIANA["r"] if manga else PALETA_DIANA["s"])
            sub.p(bx + 2, y, CONTORNO)
        mano(sub, bx, by)
        sub.p(bx - 1, by, CONTORNO)
        sub.p(bx + 2, by, CONTORNO)
        sub.rect(bx - 1, by + 1, bx + 2, by + 1, CONTORNO)
    lz.pegar(sub, ox, oy)


ACCIONES_DIANA = ("azadon", "hacha", "pico", "regar", "agacharse")
LADOS_DIANA = ("abajo", "arriba", "lado")


def diana_acciones():
    """Hoja de 32x32: 4 columnas (cuadros) x 15 filas. Las filas van de a tres
    (abajo, arriba, lado) por acción: azadón, hacha, pico, regar y agacharse.
    Agacharse tiene 3 cuadros; su cuarta columna queda vacía."""
    lz = Lienzo(4 * ACCION, len(ACCIONES_DIANA) * 3 * ACCION)
    for a, accion in enumerate(ACCIONES_DIANA):
        for l, lado in enumerate(LADOS_DIANA):
            oy = (a * 3 + l) * ACCION
            for cuadro in range(3 if accion == "agacharse" else 4):
                ox = cuadro * ACCION
                if accion == "regar":
                    regar(lz, ox, oy, lado, cuadro)
                elif accion == "agacharse":
                    agacharse(lz, ox, oy, lado, cuadro)
                else:
                    golpe(lz, ox, oy, accion, lado, cuadro)
    return lz


# ---------------------------------------------------------------- Diana herida y desmayada
def _diana_suelta(lado="abajo", baja=0, ojos_cerrados=False, sin_sombrero=False):
    """Diana sola en un cuadro de 32x32 (igual que en diana_acciones.png)."""
    sub = Lienzo(ACCION, ACCION)
    cuerpo_diana(sub, 0, 0, lado, baja)
    if ojos_cerrados:
        cerrar_ojos(sub, DIANA_X, DIANA_Y + baja, lado)
    if sin_sombrero:
        # Se le cae el sombrero: queda el pelo
        for y in range(0, 7):
            for x in range(16):
                if sub.get(DIANA_X + x, DIANA_Y + baja + y)[3]:
                    sub.px[DIANA_X + x, DIANA_Y + baja + y] = (0, 0, 0, 0)
        for x in range(4, 12):
            sub.p(DIANA_X + x, DIANA_Y + baja + 6, PALETA_DIANA["H"])
        for x in (3, 12):
            sub.p(DIANA_X + x, DIANA_Y + baja + 6, CONTORNO)
        sub.rect(DIANA_X + 4, DIANA_Y + baja + 5, DIANA_X + 11, DIANA_Y + baja + 5, CONTORNO)
    return sub


def _sombrero_caido(lz, x, y):
    """El sombrero aguadeño tirado en el suelo, de lado."""
    lz.rect(x, y + 2, x + 9, y + 3, PALETA_DIANA["W"])
    lz.rect(x + 1, y + 3, x + 8, y + 3, PALETA_DIANA["w"])
    lz.rect(x + 3, y, x + 6, y + 1, PALETA_DIANA["W"])
    lz.rect(x + 3, y + 1, x + 6, y + 1, PALETA_DIANA["B"])
    lz.contorno()


def diana_herida():
    """Hoja de 7 cuadros de 32x32 (Diana en el mismo sitio que en diana_acciones):
    0-2 herida (se encoge con los ojos apretados, se dobla, se repone) y 3-6
    desmayo (se tambalea, cae de rodillas, se va de lado y queda tendida con el
    sombrero al lado). Mira hacia abajo."""
    lz = Lienzo(7 * ACCION, ACCION)
    # Herida: el golpe la echa 1 px atrás (arriba) con los ojos apretados...
    a = _diana_suelta("abajo", 0, ojos_cerrados=True)
    golpe_ = Lienzo(ACCION, ACCION)
    golpe_.pegar(a, 0, -1)
    lz.pegar(golpe_, 0, 0)
    # ...se dobla (baja 2) y se repone (baja 1, ojos abiertos)
    lz.pegar(_diana_suelta("abajo", 2, ojos_cerrados=True), ACCION, 0)
    # Chispitas de dolor junto a la cabeza en los dos primeros cuadros
    for cx, cy in ((4, 6), (26, 8), (ACCION + 5, 8), (ACCION + 26, 6)):
        lz.p(cx, cy, BLANCO)
        lz.p(cx - 1, cy + 1, AMARILLO)
        lz.p(cx + 1, cy + 1, AMARILLO)
        lz.p(cx, cy + 2, BLANCO)
    lz.pegar(_diana_suelta("abajo", 1), 2 * ACCION, 0)
    # Desmayo 0: se tambalea, la parte de arriba corrida a un lado
    tambalea = _diana_suelta("abajo", 1, ojos_cerrados=True)
    corrida = Lienzo(ACCION, ACCION)
    corrida.img.paste(tambalea.img.crop((0, 0, ACCION, 18)), (-1, 0))
    corrida.img.paste(tambalea.img.crop((0, 18, ACCION, ACCION)), (0, 18))
    lz.pegar(corrida, 3 * ACCION, 0)
    # Desmayo 1: de rodillas
    lz.pegar(_diana_suelta("abajo", 3, ojos_cerrados=True), 4 * ACCION, 0)
    # Desmayo 2: se va de lado (girada con los pies como eje)
    from PIL import Image
    rodillas = _diana_suelta("abajo", 3, ojos_cerrados=True, sin_sombrero=True).img
    cae = rodillas.rotate(-50, resample=Image.NEAREST, center=(16, 27))
    lz.img.alpha_composite(cae, (5 * ACCION, 0))
    _sombrero_caido(sub_s := Lienzo(ACCION, ACCION), 20, 22)
    lz.pegar(sub_s, 5 * ACCION, 0)
    # Desmayo 3: tendida en el suelo, la cabeza a la izquierda
    tendida = _diana_suelta("abajo", 0, ojos_cerrados=True, sin_sombrero=True).img
    tendida = tendida.crop((DIANA_X, DIANA_Y + 5, DIANA_X + 16, DIANA_Y + 24)).rotate(90, expand=True, resample=Image.NEAREST)
    lz.img.alpha_composite(tendida, (6 * ACCION + 3, 28 - tendida.height))
    _sombrero_caido(sub_t := Lienzo(ACCION, ACCION), 21, 22)
    lz.pegar(sub_t, 6 * ACCION, 0)
    return lz


# ---------------------------------------------------------------- objetos
def casa_abuela():
    """Casa de la abuela vista de frente: 112x96, la base de la pared abajo."""
    lz = Lienzo(112, 96, 3)
    # Pared encalada con zócalo verde
    lz.ruido(6, 38, 105, 95, BLANCO, (BLANCO_SOMBRA,), 0.06)
    lz.rect(6, 38, 105, 41, BLANCO_SOMBRA)  # sombra del alero
    lz.rect(6, 84, 105, 95, VERDE_PUERTA)
    lz.rect(6, 84, 105, 84, VERDE_PUERTA_OSC)
    # Ventanas con postigos verdes
    for vx in (18, 78):
        lz.rect(vx - 1, 50, vx + 16, 67, CONTORNO)
        lz.rect(vx, 51, vx + 15, 66, VIDRIO)
        lz.rect(vx + 7, 51, vx + 8, 66, MADERA)
        lz.rect(vx, 58, vx + 15, 59, MADERA)
        lz.rect(vx + 2, 52, vx + 4, 54, VIDRIO_BRILLO)
        for px_ in (vx - 6, vx + 17):
            lz.rect(px_, 50, px_ + 4, 67, VERDE_PUERTA)
            lz.rect(px_, 50, px_ + 4, 50, CONTORNO)
            for y in range(52, 67, 3):
                lz.rect(px_ + 1, y, px_ + 3, y, VERDE_PUERTA_OSC)
    # Puerta azul de dos hojas
    lz.rect(46, 52, 65, 95, CONTORNO)
    lz.rect(47, 53, 64, 95, AZUL_PUERTA)
    lz.rect(55, 53, 56, 95, AZUL_PUERTA_OSC)
    for y in (60, 74, 88):
        lz.rect(49, y, 53, y, AZUL_PUERTA_OSC)
        lz.rect(58, y, 62, y, AZUL_PUERTA_OSC)
    lz.rect(53, 76, 53, 77, AMARILLO)
    lz.rect(58, 76, 58, 77, AMARILLO)
    # Chambrana de colores a los lados de la puerta
    colores = (ROJO, AMARILLO, VERDE_PUERTA, AZUL_PUERTA)
    for x0, x1 in ((8, 43), (68, 103)):
        lz.rect(x0, 72, x1, 73, MADERA)
        lz.rect(x0, 72, x1, 72, MADERA_CLA)
        lz.rect(x0, 83, x1, 83, MADERA_OSC)
        for i, x in enumerate(range(x0 + 1, x1, 4)):
            lz.rect(x, 74, x + 1, 82, colores[i % 4])
            lz.p(x, 74, CONTORNO)
    # Pilares de madera del corredor
    for x in (4, 104):
        lz.rect(x, 36, x + 3, 95, CONTORNO)
        lz.rect(x + 1, 36, x + 2, 95, MADERA)
        lz.rect(x + 1, 36, x + 1, 95, MADERA_CLA)
    # Techo de teja de barro con alero
    for y in range(0, 38):
        margen = max(0, 10 - y // 2)
        for x in range(margen, 112 - margen):
            fila = y // 5
            desfase = 4 if fila % 2 else 0
            if y % 5 == 4:
                c = TEJA_OSC
            elif (x + desfase) % 8 == 0:
                c = TEJA_OSC
            elif y % 5 == 0:
                c = TEJA_CLA
            else:
                c = TEJA
            lz.p(x, y, c)
    lz.rect(10, 0, 101, 1, (110, 40, 28))  # caballete
    # Chimenea de ladrillo del fogón de leña (de ahí sale el humo)
    lz.rect(83, 0, 91, 15, CONTORNO)
    lz.rect(84, 2, 90, 14, (164, 92, 60))
    lz.rect(84, 2, 85, 14, (190, 116, 74))
    lz.rect(89, 2, 90, 14, (128, 70, 48))
    for y in range(4, 14, 3):
        lz.rect(84, y, 90, y, (128, 70, 48))
        lz.p(87 if y % 2 else 86, y + 1, (128, 70, 48))
    lz.rect(83, 0, 91, 1, (106, 60, 42))
    lz.rect(85, 0, 89, 0, (30, 22, 20))  # la boca, tiznada
    lz.rect(0, 36, 111, 37, CONTORNO)  # borde del alero
    # Macetas de geranios colgadas del alero
    for mx in (14, 36, 72, 94):
        lz.p(mx + 2, 38, CONTORNO)
        lz.p(mx + 2, 39, CONTORNO)
        lz.rect(mx, 43, mx + 4, 46, (176, 92, 56))
        lz.rect(mx, 46, mx + 4, 46, CONTORNO)
        for dx, dy, c in ((0, 40, ROJO), (2, 40, ROSADO), (4, 40, ROJO), (1, 41, ROJO), (3, 41, ROSADO), (2, 42, PASTO_OSC)):
            lz.p(mx + dx, dy, c)
    lz.contorno()
    return lz


def copa_frondosa(lz, circulos, base, osc, cla, centro, honda=None, tam_mata=3.2):
    """Copa de árbol hecha de matas de hojas: cada mata tiene su luz arriba a la
    izquierda y la copa entera también, así se ve tupida y no como una bola lisa.
    [honda] es la sombra más profunda (verde azulado) entre mata y mata."""
    cx0, cy0 = centro
    dentro = [(x, y) for y in range(lz.alto) for x in range(lz.ancho)
              if any(((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 <= r for cx, cy, r in circulos)]
    if not dentro:
        return
    radio = max(r for _, _, r in circulos)
    tam_mata = max(tam_mata, radio / 4.5)
    # Centros de las matas: una rejilla movida al azar sobre la copa
    matas = []
    paso = tam_mata * 1.6
    xs = [x for x, _ in dentro]
    ys = [y for _, y in dentro]
    y = min(ys)
    while y <= max(ys):
        x = min(xs) + (paso / 2 if int(y / paso) % 2 else 0)
        while x <= max(xs):
            matas.append((x + lz.azar.uniform(-1, 1), y + lz.azar.uniform(-1, 1)))
            x += paso
        y += paso
    for x, y in dentro:
        mx, my = min(matas, key=lambda m: (m[0] - x) ** 2 + (m[1] - y) ** 2)
        local = ((x - mx) * 0.8 + (y - my)) / tam_mata  # -1 arriba-izq de la mata, +1 abajo-der
        general = ((x - cx0) * 0.6 + (y - cy0)) / radio
        luz = general * 0.9 + local * 0.55 + lz.azar.uniform(-0.12, 0.12)
        if luz < -0.75:
            c = cla
        elif luz < 0.15:
            c = base
        elif luz < 0.85 or honda is None:
            c = osc
        else:
            c = honda
        lz.p(x, y, c)


def arbol(tipo, semilla):
    """Árbol de 32x48 con la base del tronco abajo al centro."""
    lz = Lienzo(32, 48, semilla)
    colores = {
        "guayacan": ((240, 192, 44), (206, 140, 34), (255, 232, 116)),
        "verde": ((62, 134, 60), (36, 94, 68), (122, 174, 66)),
        "naranjo": ((54, 122, 58), (32, 86, 64), (104, 158, 62)),
    }[tipo]
    base, osc, cla = colores
    # Sombra en el suelo
    for y in range(42, 48):
        for x in range(6, 26):
            if ((x - 15.5) / 10) ** 2 + ((y - 45) / 3) ** 2 <= 1:
                lz.p(x, y, SOMBRA_SUELO)
    # Tronco
    lz.rect(13, 28, 18, 46, MADERA_OSC)
    lz.rect(14, 28, 15, 46, MADERA)
    lz.rect(12, 45, 19, 46, MADERA_OSC)
    # Copa: matas de hojas con luz arriba a la izquierda
    circulos = ((16, 14, 12), (8, 21, 7.5), (24, 21, 7.5), (16, 24, 8))
    honda = {"guayacan": (176, 108, 40), "verde": (26, 70, 64), "naranjo": (24, 66, 60)}[tipo]
    copa_frondosa(lz, circulos, base, osc, cla, (16, 16), honda)
    if tipo == "guayacan":
        for _ in range(14):
            x, y = lz.azar.randint(4, 27), lz.azar.randint(4, 28)
            if lz.get(x, y)[3]:
                lz.p(x, y, (110, 150, 60))
    if tipo == "naranjo":
        for _ in range(9):
            x, y = lz.azar.randint(5, 26), lz.azar.randint(6, 27)
            if lz.get(x, y)[3] and lz.get(x + 1, y + 1)[3]:
                lz.rect(x, y, x + 1, y + 1, NARANJA)
                lz.p(x, y, (255, 190, 90))
    lz.contorno_tenido()
    return lz


def cama():
    """Cama de 16x24 vista desde arriba, la base abajo."""
    lz = Lienzo(16, 24, 2)
    lz.rect(1, 0, 14, 23, MADERA_OSC)
    lz.rect(2, 1, 13, 3, MADERA)
    lz.rect(2, 4, 13, 8, (240, 236, 226))
    lz.rect(3, 5, 12, 7, (250, 248, 240))
    lz.rect(2, 9, 13, 21, (178, 64, 46))
    for y in (11, 15, 19):
        lz.rect(2, y, 13, y, AMARILLO)
    lz.rect(2, 9, 13, 9, (140, 46, 34))
    lz.rect(1, 22, 14, 23, MADERA)
    lz.contorno()
    return lz


def mesa():
    """Mesa de 32x24 con un pocillo y una arepa."""
    lz = Lienzo(32, 24, 4)
    lz.rect(2, 4, 29, 15, MADERA_CLA)
    for y in (7, 10, 13):
        lz.rect(2, y, 29, y, MADERA)
    lz.rect(2, 16, 29, 18, MADERA_OSC)
    for x in (3, 26):
        lz.rect(x, 18, x + 2, 23, MADERA_OSC)
    lz.rect(8, 6, 11, 9, BLANCO)
    lz.rect(8, 6, 11, 6, (110, 70, 40))
    lz.rect(19, 7, 24, 10, (236, 210, 150))
    lz.rect(20, 8, 23, 9, (220, 190, 120))
    lz.contorno()
    return lz


def matera():
    """Matera con helecho de 16x24."""
    lz = Lienzo(16, 24, 9)
    lz.rect(4, 16, 11, 23, (176, 92, 56))
    lz.rect(3, 16, 12, 17, (150, 76, 46))
    for _ in range(40):
        x, y = lz.azar.randint(1, 14), lz.azar.randint(2, 15)
        if ((x - 7.5) / 7) ** 2 + ((y - 10) / 8) ** 2 <= 1:
            lz.p(x, y, lz.azar.choice((PASTO, PASTO_OSC, PASTO_CLA)))
    lz.contorno()
    return lz


# ---------------------------------------------------------------- íconos y cultivos
def icono_azadon(lz, ox, oy):
    for i in range(10):
        lz.p(ox + 3 + i, oy + 13 - i, MADERA_CLA)
        lz.p(ox + 4 + i, oy + 13 - i, MADERA)
    lz.rect(ox + 10, oy + 1, ox + 14, oy + 3, (170, 176, 184))
    lz.rect(ox + 12, oy + 3, ox + 14, oy + 6, (140, 146, 156))
    lz.rect(ox + 10, oy + 1, ox + 14, oy + 1, (220, 224, 230))


def icono_regadera(lz, ox, oy, llena=True):
    """Regadera de lata. Llena, le brilla una gota de agua en la boca."""
    lz.rect(ox + 3, oy + 6, ox + 10, oy + 13, (70, 130, 176))
    lz.rect(ox + 3, oy + 6, ox + 10, oy + 7, (110, 168, 210))
    lz.rect(ox + 4, oy + 3, ox + 9, oy + 4, (52, 100, 140))
    lz.rect(ox + 4, oy + 3, ox + 4, oy + 6, (52, 100, 140))
    lz.rect(ox + 9, oy + 3, ox + 9, oy + 6, (52, 100, 140))
    for i in range(4):
        lz.p(ox + 11 + i, oy + 9 - i, (70, 130, 176))
    lz.rect(ox + 14, oy + 4, ox + 15, oy + 5, (52, 100, 140))
    if llena:
        lz.p(ox + 15, oy + 6, AGUA_CLA)
        lz.p(ox + 15, oy + 7, ESPUMA)


def icono_bolsa(lz, ox, oy, semilla):
    lz.rect(ox + 3, oy + 5, ox + 12, oy + 14, (214, 190, 140))
    lz.rect(ox + 4, oy + 3, ox + 11, oy + 5, (190, 164, 112))
    lz.rect(ox + 5, oy + 4, ox + 10, oy + 4, (150, 120, 80))
    lz.rect(ox + 5, oy + 8, ox + 10, oy + 12, (240, 230, 200))
    for x, y in ((6, 9), (8, 10), (9, 9), (7, 11)):
        lz.p(ox + x, oy + y, semilla)


def icono_frijol(lz, ox, oy):
    for cx, cy in ((5, 6), (10, 7), (7, 11)):
        lz.rect(ox + cx - 2, oy + cy - 1, ox + cx + 2, oy + cy + 1, (150, 50, 60))
        lz.rect(ox + cx - 1, oy + cy - 2, ox + cx + 1, oy + cy + 2, (150, 50, 60))
        lz.p(ox + cx - 1, oy + cy - 1, (210, 120, 120))


def icono_mazorca(lz, ox, oy):
    lz.rect(ox + 5, oy + 2, ox + 10, oy + 12, AMARILLO)
    for y in range(3, 12, 2):
        lz.rect(ox + 5, oy + y, ox + 10, oy + y, (214, 170, 40))
    lz.rect(ox + 3, oy + 8, ox + 5, oy + 14, (120, 170, 70))
    lz.rect(ox + 10, oy + 8, ox + 12, oy + 14, (100, 150, 60))


def icono_pasto(lz, ox, oy):
    for i, x in enumerate(range(3, 13, 2)):
        lz.rect(ox + x, oy + 2 + (i % 2) * 2, ox + x, oy + 13, PASTO_CLA if i % 2 else PASTO)
    lz.rect(ox + 3, oy + 9, ox + 12, oy + 10, (176, 140, 80))


def icono_hacha(lz, ox, oy):
    for i in range(11):
        lz.p(ox + 3 + i, oy + 14 - i, MADERA_CLA)
        lz.p(ox + 4 + i, oy + 14 - i, MADERA)
    lz.rect(ox + 8, oy + 1, ox + 11, oy + 7, (170, 176, 184))
    lz.rect(ox + 7, oy + 2, ox + 7, oy + 6, (210, 214, 222))
    lz.rect(ox + 11, oy + 3, ox + 13, oy + 5, (140, 146, 156))


def icono_pico(lz, ox, oy):
    for i in range(11):
        lz.p(ox + 7, oy + 4 + i, MADERA_CLA)
        lz.p(ox + 8, oy + 4 + i, MADERA)
    for x in range(2, 14):
        y = 3 + abs(x - 7) // 3
        lz.rect(ox + x, oy + y, ox + x, oy + y + 1, (160, 166, 176))
    lz.rect(ox + 6, oy + 2, ox + 9, oy + 4, (120, 126, 136))


def icono_lena(lz, ox, oy):
    for y0 in (4, 8):
        lz.rect(ox + 2, oy + y0, ox + 13, oy + y0 + 3, MADERA)
        lz.rect(ox + 2, oy + y0, ox + 13, oy + y0, MADERA_CLA)
        lz.rect(ox + 13, oy + y0, ox + 14, oy + y0 + 3, (214, 176, 120))
        lz.p(ox + 13, oy + y0 + 1, MADERA_OSC)


def icono_piedra(lz, ox, oy):
    elipse_simple(lz, ox + 8, oy + 9, 5.5, 4.5, (150, 146, 136), (178, 174, 162))


def icono_fibra(lz, ox, oy):
    for i, x in enumerate(range(3, 13, 2)):
        lz.rect(ox + x, oy + 3 + (i % 2), ox + x, oy + 13, (196, 186, 120) if i % 2 else (170, 160, 96))
    lz.rect(ox + 3, oy + 8, ox + 12, oy + 8, MADERA)


def icono_cerca(lz, ox, oy):
    for x in (3, 11):
        lz.rect(ox + x, oy + 3, ox + x + 1, oy + 14, MADERA)
        lz.rect(ox + x, oy + 3, ox + x, oy + 14, MADERA_CLA)
    for y in (5, 10):
        lz.rect(ox + 1, oy + y, ox + 14, oy + y + 1, GUADUA)
        lz.rect(ox + 1, oy + y, ox + 14, oy + y, GUADUA_CLA)


def icono_porton(lz, ox, oy):
    lz.rect(ox + 2, oy + 3, ox + 13, oy + 13, MADERA_CLA)
    for y in (3, 8, 13):
        lz.rect(ox + 2, oy + y, ox + 13, oy + y, MADERA_OSC)
    for i in range(10):
        lz.p(ox + 3 + i, oy + 12 - i, MADERA_OSC)


def icono_camino_piedra(lz, ox, oy):
    lz.rect(ox + 1, oy + 1, ox + 14, oy + 14, TIERRA)
    for x0, y0 in ((2, 2), (9, 3), (3, 9), (9, 9)):
        lz.rect(ox + x0, oy + y0, ox + x0 + 4, oy + y0 + 3, (176, 172, 160))
        lz.rect(ox + x0, oy + y0, ox + x0 + 4, oy + y0, (204, 200, 188))


PAPA = (196, 160, 104)
PAPA_OSC = (160, 124, 76)
PAPA_CLA = (222, 190, 136)
FRESA = (214, 52, 60)
FRESA_OSC = (166, 34, 46)
FRESA_CLA = (240, 104, 104)


def icono_papa(lz, ox, oy):
    for cx, cy, rx, ry in ((6, 6, 3.5, 2.8), (10, 10, 3.8, 3), (5, 11.5, 2.8, 2.3)):
        elipse_simple(lz, ox + cx, oy + cy, rx, ry, PAPA_OSC, PAPA_CLA)
    for x, y in ((5, 6), (10, 9), (5, 12), (11, 11)):
        lz.p(ox + x, oy + y, PAPA_OSC)


def icono_fresa(lz, ox, oy):
    for y in range(5, 15):
        medio = (14 - y) * 0.55 if y > 7 else 4.5
        lz.rect(ox + round(8 - medio), oy + y, ox + round(7 + medio), oy + y, FRESA if y > 6 else FRESA_CLA)
    for x, y in ((6, 8), (9, 9), (7, 11), (10, 7), (8, 13)):
        lz.p(ox + x, oy + y, (250, 214, 120))
    for x0, x1, y in ((4, 11, 4), (6, 9, 3), (7, 8, 2)):
        lz.rect(ox + x0, oy + y, ox + x1, oy + y, HOJA_CLA if y == 4 else HOJA)


def icono_cajon(lz, ox, oy):
    lz.rect(ox + 1, oy + 5, ox + 14, oy + 14, MADERA)
    for y in (5, 9, 14):
        lz.rect(ox + 1, oy + y, ox + 14, oy + y, MADERA_OSC)
    lz.rect(ox + 1, oy + 6, ox + 14, oy + 6, MADERA_CLA)
    lz.rect(ox + 3, oy + 2, ox + 12, oy + 4, PAPA)
    elipse_simple(lz, ox + 6, oy + 3, 2.5, 1.6, PAPA_OSC, PAPA_CLA)
    elipse_simple(lz, ox + 10, oy + 3, 2.2, 1.6, FRESA_OSC, FRESA_CLA)


HUEVO = (236, 222, 196)
HUEVO_OSC = (204, 184, 150)
HUEVO_CLA = (250, 244, 230)


def icono_huevo(lz, ox, oy):
    for cx, cy in ((5.5, 9.5), (10.5, 10.5)):
        elipse_simple(lz, ox + cx, oy + cy, 2.8, 3.6, HUEVO_OSC, HUEVO)
        lz.p(ox + int(cx) - 1, oy + int(cy) - 2, HUEVO_CLA)


def icono_concentrado(lz, ox, oy):
    """Bulto de concentrado de postura: costal amarrado con etiqueta verde."""
    lz.rect(ox + 3, oy + 5, ox + 12, oy + 14, (214, 200, 170))
    lz.rect(ox + 3, oy + 5, ox + 4, oy + 14, (190, 174, 140))
    lz.rect(ox + 5, oy + 2, ox + 10, oy + 4, (190, 174, 140))
    lz.rect(ox + 6, oy + 4, ox + 9, oy + 4, MADERA_OSC)
    lz.rect(ox + 5, oy + 8, ox + 10, oy + 12, VERDE_PUERTA)
    lz.rect(ox + 6, oy + 9, ox + 9, oy + 9, AMARILLO)
    lz.rect(ox + 6, oy + 11, ox + 8, oy + 11, AMARILLO)


GALLINAS = (
    # cuerpo, sombra, luz, cola
    ((176, 92, 46), (138, 66, 32), (212, 132, 70), (70, 52, 40)),     # colorada
    ((64, 60, 66), (42, 40, 46), (100, 96, 104), (30, 34, 40)),       # negra
    ((236, 230, 214), (200, 190, 170), (250, 248, 240), (190, 180, 160)),  # blanca
)
CRESTA = (214, 46, 46)
PICO = (240, 190, 60)


# Por cuadro: (patas, cabeza, cuánto baja el cuerpo, ojo abierto)
# patas = x de cada pata (None: echada, no se ven); cabeza = centro de la cabeza
POSES_GALLINA = (
    ((6, 8), (11, 6), 0, True),    # 0 quieta
    ((5, 9), (11, 6), 0, True),    # 1 paso, patas abiertas
    ((6, 8), (12, 10), 0, True),   # 2 picotea, pico al suelo
    ((7, 8), (11, 5), 1, True),    # 3 paso, patas juntas (sube un poco)
    ((6, 8), (12, 8), 0, True),    # 4 picotea, cabeza a medio bajar
    (None, (10, 10), 2, False),    # 5 echada dormida, cabeza recogida
)


def dibujar_gallina(lz, ox, oy, colores, cuadro):
    """Gallina criolla de lado, mirando a la derecha. Cuadros: ver POSES_GALLINA."""
    cuerpo, sombra, luz, cola = colores
    patas, (hx, hy), baja, ojo = POSES_GALLINA[cuadro]
    if cuadro == 3:
        baja = -1
    # patas
    if patas:
        for x in patas:
            lz.rect(ox + x, oy + 13, ox + x, oy + 15, PICO)
    # cola levantada (echada, más baja)
    cy = 1 if baja > 0 else 0
    for x0, y0, y1 in ((2, 5, 9), (3, 4, 9), (4, 6, 9)):
        lz.rect(ox + x0, oy + y0 + baja + cy, ox + x0, oy + y1 + baja, cola)
    # cuerpo (echada se ensancha sobre el suelo)
    rx = 5 if patas is None else 4.5
    elipse_simple(lz, ox + 7.5, oy + 10 + baja, rx, 3.2, sombra, cuerpo)
    lz.rect(ox + 6, oy + 9 + baja, ox + 9, oy + 9 + baja, luz)
    # cabeza
    elipse_simple(lz, ox + hx, oy + hy, 1.8, 1.8, cuerpo, luz)
    if hy <= 7:
        lz.rect(ox + 10, oy + hy + 1, ox + 11, oy + 9 + baja, cuerpo)  # cuello
    elif hy == 8:
        lz.rect(ox + 10, oy + 8, ox + 11, oy + 9, cuerpo)
    lz.p(ox + hx, oy + hy - 2, CRESTA)
    lz.p(ox + hx + 1, oy + hy - 2, CRESTA)
    lz.p(ox + hx - 1, oy + hy - 2, CRESTA)
    lz.p(ox + hx + 1, oy + hy + 2, CRESTA)
    lz.p(ox + hx + 1, oy + hy - 1, CONTORNO if ojo else sombra)  # ojo (dormida: cerrado)
    lz.p(ox + hx + 2, oy + hy, PICO)
    lz.p(ox + hx + 3, oy + hy, PICO)


def gallinas():
    """Hoja de gallinas de 16x16: 6 columnas (quieta, paso, picotea, paso con las
    patas juntas, picotea a medio bajar, echada dormida); filas colorada, negra y
    blanca. Las columnas 0 a 2 son las de siempre."""
    lz = Lienzo(len(POSES_GALLINA) * T, len(GALLINAS) * T, 31)
    for fila, colores in enumerate(GALLINAS):
        for cuadro in range(len(POSES_GALLINA)):
            sub = Lienzo(T, T)
            dibujar_gallina(sub, 0, 0, colores, cuadro)
            sub.contorno()
            lz.pegar(sub, cuadro * T, fila * T)
    return lz


def comedero():
    """Comedero de tabla de 16x16, dos cuadros: vacío y con alimento."""
    lz = Lienzo(2 * T, T, 32)
    for c in range(2):
        sub = Lienzo(T, T)
        sub.rect(1, 8, 14, 14, MADERA)
        sub.rect(1, 8, 14, 8, MADERA_CLA)
        sub.rect(2, 9, 13, 10, MADERA_OSC)
        sub.rect(1, 14, 14, 14, MADERA_OSC)
        for x in (2, 13):
            sub.rect(x, 14, x, 15, MADERA_OSC)
        if c == 1:
            for x in range(2, 14):
                sub.p(x, 9, AMARILLO if x % 3 else (214, 170, 40))
                sub.p(x, 8, (214, 170, 40) if x % 2 else AMARILLO)
        sub.contorno()
        lz.pegar(sub, c * T, 0)
    return lz


def bebedero():
    """Bebedero de barro de 16x16, dos cuadros: seco y con agua."""
    lz = Lienzo(2 * T, T, 33)
    for c in range(2):
        sub = Lienzo(T, T)
        elipse_simple(sub, 7.5, 11.5, 6.5, 3.5, TEJA_OSC, TEJA)
        elipse_simple(sub, 7.5, 10.5, 5, 2, (110, 70, 48), (128, 84, 58))
        if c == 1:
            elipse_simple(sub, 7.5, 10.5, 4.5, 1.6, AGUA_OSC, AGUA)
            sub.p(6, 10, ESPUMA)
        sub.contorno()
        lz.pegar(sub, c * T, 0)
    return lz


def huevo():
    """Un huevo puesto sobre un poquito de paja, 16x16 con la base abajo."""
    lz = Lienzo(T, T, 34)
    for x, y in ((4, 14), (5, 13), (10, 14), (11, 13), (6, 14), (9, 14)):
        lz.p(x, y, GUADUA)
    elipse_simple(lz, 7.5, 11, 2.6, 3.2, HUEVO_OSC, HUEVO)
    lz.p(6, 9, HUEVO_CLA)
    lz.contorno()
    return lz


# Blanco Orejinegro: pelo blanco, piel y orejas negras, hocico oscuro.
VACA = (236, 232, 220)
VACA_OSC = (198, 192, 178)
VACA_CLA = (250, 248, 242)
VACA_NEGRO = (40, 36, 38)
VACA_HOCICO = (64, 58, 60)
CUERNO = (222, 210, 176)
PEZUNA = (52, 44, 40)
UBRE = (226, 168, 160)


# Por cuadro: (paso de las patas, cabeza (x, y) o None si come, cola al lado,
# cuánto baja el cuerpo, ¿echada?)
POSES_VACA = (
    ((0, 0), (27, 12), False, 0, False),    # 0 quieta
    ((1, -1), (27, 12), False, 0, False),   # 1 paso
    ((0, 0), (28, 22), False, 0, False),    # 2 come pasto (cabeza abajo)
    ((-1, 1), (27, 12), False, 0, False),   # 3 paso, la otra pata
    ((0, 0), (27, 12), True, 0, False),     # 4 quieta, mueve la cola
    ((0, 0), (28, 21), True, 0, False),     # 5 come mascando, cola al lado
    ((0, 0), (27, 17), False, 5, True),     # 6 echada
    ((0, 0), (27, 16), True, 5, True),      # 7 echada rumiando, cola al lado
    ((0, 0), (28, 14), False, 0, False),    # 8 come en el pesebre (cabeza al frente)
    ((0, 0), (28, 13), True, 0, False),     # 9 come en el pesebre mascando
)


def dibujar_vaca(lz, ox, oy, cuadro):
    """Vaca Blanco Orejinegro de lado mirando a la derecha, en 32x32 con las patas
    abajo. Cuadros: ver POSES_VACA."""
    adelante, (hx, hy), cola_lado, baja, echada = POSES_VACA[cuadro]
    come = hy >= 20
    # patas: traseras en 8 y 11, delanteras en 20 y 23. Echada, solo asoman dobladas
    for i, x in enumerate((8, 11, 20, 23)):
        dx = adelante[i % 2]
        if echada:
            lz.rect(ox + x - 1, oy + 28, ox + x + 2, oy + 29, VACA_OSC if i % 2 else VACA)
            lz.rect(ox + x + 2, oy + 29, ox + x + 2, oy + 29, PEZUNA)
            continue
        lz.rect(ox + x + dx, oy + 22, ox + x + dx + 1, oy + 29, VACA_OSC if i % 2 else VACA)
        lz.rect(ox + x + dx, oy + 30, ox + x + dx + 1, oy + 30, PEZUNA)
    # cola: colgando o espantando moscas hacia atrás
    if cola_lado:
        linea(lz, ox + 4, oy + 13 + baja, ox + 1, oy + 21 + baja, VACA_OSC)
        lz.rect(ox + 0, oy + 21 + baja, ox + 2, oy + 23 + baja, VACA_NEGRO)
    else:
        largo = 23 if not echada else 26
        lz.rect(ox + 4, oy + 13 + baja, ox + 4, oy + min(largo, 23 + baja), VACA_OSC)
        lz.rect(ox + 3, oy + min(largo, 23 + baja), ox + 5, oy + min(largo, 23 + baja) + 2, VACA_NEGRO)
    # cuerpo
    elipse_simple(lz, ox + 15.5, oy + 17.5 + baja, 10.5, 6, VACA_OSC, VACA)
    lz.rect(ox + 9, oy + 13 + baja, ox + 22, oy + 13 + baja, VACA_CLA)
    # ubre (echada no se ve)
    if not echada:
        lz.rect(ox + 12, oy + 23, ox + 16, oy + 24, UBRE)
        lz.p(ox + 13, oy + 25, UBRE)
        lz.p(ox + 15, oy + 25, UBRE)
    # cabeza
    if not come:
        lz.rect(ox + 23, oy + hy - 1, ox + 26, oy + hy + 6, VACA)  # cuello
    else:
        lz.rect(ox + 23, oy + 14, ox + 27, oy + hy - 1, VACA)
    elipse_simple(lz, ox + hx, oy + hy, 2.6, 3.2, VACA_OSC, VACA)
    lz.rect(ox + hx, oy + hy + 2, ox + hx + 3, oy + hy + 4, VACA_HOCICO)
    lz.p(ox + hx + 3, oy + hy + 3, VACA_NEGRO)
    lz.p(ox + hx + 1, oy + hy - 1, VACA_NEGRO)  # ojo
    # orejas negras y cuernos cortos
    lz.rect(ox + hx - 4, oy + hy - 2, ox + hx - 2, oy + hy - 1, VACA_NEGRO)
    lz.p(ox + hx - 1, oy + hy - 4, CUERNO)
    lz.p(ox + hx, oy + hy - 4, CUERNO)
    lz.p(ox + hx, oy + hy - 5, CUERNO)
    if cuadro == 2:
        for x, y in ((29, 27), (31, 26), (30, 27)):
            lz.p(ox + x, oy + y, PASTO_CLA)
    elif cuadro == 5:
        for x, y in ((31, 25), (30, 26), (31, 27)):
            lz.p(ox + x, oy + y, PASTO_CLA)
    elif cuadro in (8, 9):
        for dx, dy in ((1, 5), (2, 6), (3, 5), (0, 6)):
            lz.p(ox + hx + dx, oy + hy + dy, PASTO_CLA if dx != 2 else PASTO_OSC)


def vaca():
    """Hoja de la vaca de 32x32: 10 columnas (quieta, paso, come pasto, paso con la
    otra pata, quieta moviendo la cola, come mascando, echada, echada rumiando,
    come en el pesebre y come en el pesebre mascando). Las 3 primeras son las de siempre."""
    lz = Lienzo(len(POSES_VACA) * 32, 32, 35)
    for cuadro in range(len(POSES_VACA)):
        sub = Lienzo(32, 32)
        dibujar_vaca(sub, 0, 0, cuadro)
        sub.contorno()
        lz.pegar(sub, cuadro * 32, 0)
    return lz


def pesebre():
    """Pesebre de tabla para el pasto de corte, 32x16, dos cuadros: vacío y con pasto."""
    lz = Lienzo(2 * 32, T, 36)
    for c in range(2):
        sub = Lienzo(32, T)
        sub.rect(1, 7, 30, 13, MADERA)
        sub.rect(1, 7, 30, 7, MADERA_CLA)
        sub.rect(2, 8, 29, 9, MADERA_OSC)
        sub.rect(1, 13, 30, 13, MADERA_OSC)
        for x in (2, 15, 29):
            sub.rect(x, 13, x + 1, 15, MADERA_OSC)
        if c == 1:
            for x in range(2, 30):
                alto = 4 + (x * 7) % 3
                for y in range(8 - alto + 2, 9):
                    sub.p(x, y, PASTO_CLA if (x + y) % 3 else PASTO_OSC)
        sub.contorno()
        lz.pegar(sub, c * 32, 0)
    return lz


def iconos_leche():
    """Íconos de la leche, 16x16 cada uno: corriente, buena (cinta azul) y excelente
    (cinta dorada con estrella). Un cántaro de aluminio con la leche asomada."""
    lz = Lienzo(3 * T, T, 37)
    aluminio, aluminio_osc, aluminio_cla = (176, 184, 192), (130, 138, 148), (214, 220, 226)
    cintas = (None, AZUL_PUERTA, AMARILLO)
    for i, cinta in enumerate(cintas):
        sub = Lienzo(T, T)
        sub.rect(4, 6, 11, 14, aluminio)
        sub.rect(4, 6, 5, 14, aluminio_osc)
        sub.rect(9, 7, 9, 13, aluminio_cla)
        sub.rect(5, 3, 10, 5, aluminio_osc)
        sub.rect(6, 2, 9, 3, BLANCO)
        sub.rect(3, 8, 3, 10, aluminio_osc)
        sub.rect(12, 8, 12, 10, aluminio_osc)
        if cinta:
            sub.rect(4, 10, 11, 11, cinta)
        if i == 2:
            for x, y in ((13, 2), (12, 3), (13, 3), (14, 3), (13, 4)):
                sub.p(x, y, AMARILLO)
        sub.contorno()
        lz.pegar(sub, i * T, 0)
    return lz


def elipse_simple(lz, cx, cy, rx, ry, osc, cla):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                lz.p(x, y, cla if (x - cx) + (y - cy) < 0 else osc)


def iconos():
    """Atlas de íconos de 16x16. Fila 0: azadón, regadera, semillas y productos.
    Fila 1: hacha, pico, leña, piedra, fibra, cerca, portón y camino de piedra.
    Fila 2: semillas de papa y de fresa, papa, fresa, cajón de envío, huevo,
    concentrado y gallina."""
    lz = Lienzo(8 * T, 3 * T, 13)
    icono_azadon(lz, 0, 0)
    icono_regadera(lz, 16, 0)
    icono_bolsa(lz, 32, 0, (150, 50, 60))
    icono_bolsa(lz, 48, 0, AMARILLO)
    icono_bolsa(lz, 64, 0, PASTO)
    icono_frijol(lz, 80, 0)
    icono_mazorca(lz, 96, 0)
    icono_pasto(lz, 112, 0)
    for i, f in enumerate((icono_hacha, icono_pico, icono_lena, icono_piedra, icono_fibra, icono_cerca, icono_porton, icono_camino_piedra)):
        f(lz, i * 16, 16)
    icono_bolsa(lz, 0, 32, PAPA_OSC)
    icono_bolsa(lz, 16, 32, FRESA)
    icono_papa(lz, 32, 32)
    icono_fresa(lz, 48, 32)
    icono_cajon(lz, 64, 32)
    icono_huevo(lz, 80, 32)
    icono_concentrado(lz, 96, 32)
    dibujar_gallina(lz, 112, 32, GALLINAS[0], 0)
    for fila in range(3):
        for i in range(8):
            sub = Lienzo(16, 16)
            sub.img.paste(lz.img.crop((i * 16, fila * 16, i * 16 + 16, fila * 16 + 16)))
            sub.px = sub.img.load()
            sub.contorno()
            lz.img.paste(sub.img, (i * 16, fila * 16))
    return lz


HOJA = (96, 160, 64)
HOJA_OSC = (68, 122, 46)
HOJA_CLA = (142, 198, 92)
CONTORNO_PLANTA = (30, 58, 26)


def elipse(lz, cx, cy, rx, ry, base, osc, cla):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                luz = (x - cx) / rx + (y - cy) / ry
                lz.p(x, y, cla if luz < -0.7 else osc if luz > 0.6 else base)


def linea(lz, x0, y0, x1, y1, c, grosor=1):
    pasos = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(pasos + 1):
        x = round(x0 + (x1 - x0) * i / pasos)
        y = round(y0 + (y1 - y0) * i / pasos)
        for g in range(grosor):
            lz.p(x, y + g, c)


def semilla(lz):
    elipse(lz, 7.5, 28.5, 3.5, 1.6, ARADA_CLA, ARADA_OSC, (150, 108, 72))
    lz.p(7, 28, (214, 186, 130))


def frijol(lz, etapa):
    if etapa == 1:
        linea(lz, 7, 29, 7, 25, HOJA_OSC, 1); linea(lz, 8, 29, 8, 25, HOJA, 1)
        elipse(lz, 5, 24.5, 2.6, 1.6, HOJA, HOJA_OSC, HOJA_CLA)
        elipse(lz, 10.5, 24, 2.6, 1.6, HOJA, HOJA_OSC, HOJA_CLA)
    elif etapa == 2:
        linea(lz, 7, 29, 7, 24, HOJA_OSC); linea(lz, 8, 29, 8, 24, HOJA)
        elipse(lz, 7.5, 21.5, 5, 4, HOJA, HOJA_OSC, HOJA_CLA)
        elipse(lz, 4.5, 24.5, 2.5, 2, HOJA, HOJA_OSC, HOJA_CLA)
    else:
        linea(lz, 7, 3, 7, 29, MADERA_OSC); linea(lz, 8, 3, 8, 29, MADERA_CLA)
        for cy, cx, rx in ((8, 8, 3.5), (13, 6.5, 4.5), (18, 9, 4.5), (23, 7, 5)):
            elipse(lz, cx, cy, rx, 3.2, HOJA, HOJA_OSC, HOJA_CLA)
        if etapa == 3:
            for x, y in ((4, 12), (11, 17), (5, 22), (10, 8)):
                lz.p(x, y, ROSADO); lz.p(x + 1, y, (250, 190, 210))
        else:
            for x, y in ((3, 12), (11, 16), (4, 21), (11, 7), (8, 25)):
                lz.rect(x, y, x + 1, y + 3, (170, 200, 90))
                lz.rect(x, y + 1, x + 1, y + 2, (150, 70, 90))


def maiz(lz, etapa):
    tallo, tallo_osc = (126, 176, 72), (96, 146, 56)
    if etapa == 1:
        linea(lz, 7, 29, 5, 23, HOJA, 2); linea(lz, 8, 29, 10, 22, HOJA_CLA, 2)
    elif etapa == 2:
        linea(lz, 7, 29, 7, 18, tallo_osc); linea(lz, 8, 29, 8, 18, tallo)
        linea(lz, 7, 25, 2, 21, HOJA, 2); linea(lz, 8, 22, 13, 18, HOJA_CLA, 2)
        linea(lz, 7, 19, 5, 14, HOJA, 2); linea(lz, 8, 19, 10, 14, HOJA_CLA, 2)
    else:
        linea(lz, 7, 29, 7, 6, tallo_osc); linea(lz, 8, 29, 8, 6, tallo)
        for y, lado in ((26, -1), (22, 1), (18, -1), (14, 1), (10, -1)):
            linea(lz, 8 if lado > 0 else 7, y, (14 if lado > 0 else 1), y - 4, HOJA_CLA if lado > 0 else HOJA, 2)
        elipse(lz, 7.5, 4, 2.5, 2.5, (220, 196, 124), (186, 160, 92), (240, 222, 160))
        if etapa == 4:
            for cx in (4.5, 10.5):
                elipse(lz, cx, 17, 1.8, 3.6, AMARILLO, (214, 170, 40), (250, 230, 120))
                lz.rect(int(cx) - 1, 20, int(cx) + 1, 21, HOJA_OSC)


def pasto_corte(lz, etapa):
    alto = {1: 5, 2: 10, 3: 17, 4: 24}[etapa]
    for i, x in enumerate((2, 4, 6, 8, 10, 12)):
        h = alto - (i % 3) * max(1, alto // 6)
        inclinacion = (x - 7) // 3
        linea(lz, x, 29, x + inclinacion, 29 - h, HOJA if i % 2 else HOJA_CLA, 1)
        linea(lz, x + 1, 29, x + 1 + inclinacion, 29 - h + 1, HOJA_OSC, 1)
    if etapa == 4:
        for x in (3, 7, 11):
            lz.p(x + (x - 7) // 3, 29 - alto - 1, (214, 200, 130))


def papa(lz, etapa):
    """Mata baja y tupida. Florece en lila y al final asoman las papas en la tierra."""
    if etapa == 1:
        linea(lz, 7, 29, 7, 26, HOJA_OSC); linea(lz, 8, 29, 8, 26, HOJA)
        elipse(lz, 7.5, 24.5, 3.2, 2.2, HOJA, HOJA_OSC, HOJA_CLA)
        return
    rx, ry, cy = (4.5, 3.5, 23.5) if etapa == 2 else (6.5, 5, 21)
    for dx in (-2.5, 2.5):
        elipse(lz, 7.5 + dx, cy + 1.5, rx * 0.7, ry * 0.8, HOJA, HOJA_OSC, HOJA_CLA)
    elipse(lz, 7.5, cy - 1.5, rx * 0.8, ry * 0.8, HOJA, HOJA_OSC, HOJA_CLA)
    if etapa >= 3:
        for x, y in ((4, 16), (9, 15), (12, 19), (6, 20)):
            lz.p(x, y, LILA); lz.p(x + 1, y, (226, 206, 240)); lz.p(x, y + 1, LILA)
    if etapa == 4:
        for cx in (3.5, 11.5):
            elipse(lz, cx, 28.5, 2.4, 1.6, PAPA, PAPA_OSC, PAPA_CLA)


def fresa(lz, etapa):
    """Roseta de hojas de tres en tres. Da flores blancas y después fresas rojas."""
    def hoja(cx, cy, r):
        elipse(lz, cx, cy, r, r * 0.8, HOJA, HOJA_OSC, HOJA_CLA)

    if etapa == 1:
        linea(lz, 7, 29, 7, 27, HOJA_OSC)
        hoja(5.5, 26, 1.8); hoja(9.5, 26, 1.8)
        return
    tam = 2.4 if etapa == 2 else 3.2
    for cx, cy in ((3.5, 26), (11.5, 26), (7.5, 22.5), (4.5, 21.5 if etapa > 2 else 23), (10.5, 21.5 if etapa > 2 else 23)):
        linea(lz, 7, 29, round(cx), round(cy), HOJA_OSC)
        hoja(cx, cy, tam)
    if etapa == 3:
        for x, y in ((2, 22), (12, 21), (7, 18)):
            lz.rect(x, y, x + 1, y + 1, BLANCO); lz.p(x, y, AMARILLO)
    elif etapa == 4:
        for x, y in ((1, 25), (12, 24), (6, 27), (9, 19)):
            lz.rect(x, y, x + 2, y + 2, FRESA); lz.p(x + 1, y + 3, FRESA_OSC); lz.p(x, y, FRESA_CLA)
            lz.p(x + 1, y - 1, HOJA_CLA)


def cultivos():
    """5 etapas de 16x32 por fila: fríjol, maíz, pasto de corte, papa y fresa. La base va abajo."""
    lz = Lienzo(5 * 16, 5 * 32, 17)
    for fila, dibujar in enumerate((frijol, maiz, pasto_corte, papa, fresa)):
        for etapa in range(5):
            sub = Lienzo(16, 32, 3)
            if etapa == 0:
                semilla(sub)
                sub.contorno((70, 46, 30))
            else:
                dibujar(sub, etapa)
                sub.contorno(CONTORNO_PLANTA)
            lz.pegar(sub, etapa * 16, fila * 32)
    return lz


def porton(abierto):
    """Portón de madera de 16x24 (la base abajo). Abierto se ve plegado a un lado."""
    lz = Lienzo(16, 24, 6)
    if abierto:
        lz.rect(0, 8, 3, 23, MADERA_CLA)
        for y in (8, 15, 22):
            lz.rect(0, y, 3, y, MADERA_OSC)
    else:
        lz.rect(1, 9, 14, 22, MADERA_CLA)
        for y in (9, 15, 21):
            lz.rect(1, y, 14, y + 1, MADERA)
        for i in range(12):
            lz.p(2 + i, 20 - i, MADERA_OSC)
    lz.contorno()
    return lz


def cerca_rota():
    """Tramo de cerca caído, 16x16: un poste partido, otro ladeado y la guadua en el suelo."""
    lz = Lienzo(T, T, 35)
    # guadua caída en diagonal, entre la maleza
    for i in range(13):
        x, y = 1 + i, 9 + i // 3
        lz.p(x, y, GUADUA if i % 5 else GUADUA_NUDO)
        lz.p(x, y + 1, GUADUA_OSC)
    # poste partido a la izquierda
    lz.rect(2, 10, 3, 14, MADERA)
    lz.rect(2, 10, 2, 14, MADERA_CLA)
    lz.p(3, 9, MADERA_CLA)
    # poste ladeado a la derecha
    for i in range(8):
        lz.p(12 - i // 3, 14 - i, MADERA)
        lz.p(13 - i // 3, 14 - i, MADERA_OSC)
    # matas de pasto alrededor
    for x, y in ((6, 13), (7, 12), (9, 14), (5, 15), (14, 15)):
        lz.p(x, y, PASTO_OSC)
    lz.contorno()
    return lz


def letrero():
    """Letrero de madera de 16x24 para los linderos."""
    lz = Lienzo(16, 24, 8)
    lz.rect(7, 12, 8, 23, MADERA)
    lz.rect(1, 3, 14, 12, MADERA_CLA)
    lz.rect(1, 12, 14, 12, MADERA_OSC)
    for y in (6, 9):
        lz.rect(3, y, 12, y, MADERA_OSC)
    lz.contorno()
    return lz


def cajon_envio():
    """Cajón de madera de 16x24 (la base abajo) donde se deja lo que se va a vender."""
    lz = Lienzo(16, 24, 9)
    lz.rect(1, 10, 14, 22, MADERA)
    for y in (10, 16, 22):
        lz.rect(1, y, 14, y, MADERA_OSC)
    for x in (1, 14):
        lz.rect(x, 10, x, 22, MADERA_OSC)
    lz.rect(2, 11, 13, 11, MADERA_CLA)
    lz.rect(0, 7, 15, 9, MADERA_CLA)
    lz.rect(0, 9, 15, 9, MADERA_OSC)
    lz.rect(6, 12, 9, 14, (214, 190, 140))
    lz.rect(7, 13, 8, 13, MADERA_OSC)
    lz.contorno()
    return lz


def cursor():
    lz = Lienzo(16, 16)
    blanco = (255, 255, 255, 230)
    for x, y in ((0, 0), (15, 0), (0, 15), (15, 15)):
        dx = 1 if x == 0 else -1
        dy = 1 if y == 0 else -1
        for i in range(4):
            lz.p(x + dx * i, y, blanco)
            lz.p(x, y + dy * i, blanco)
    return lz


def main():
    tiles = SALIDA / "tiles" / "temporal"
    sprites = SALIDA / "sprites" / "temporal"
    tiles.mkdir(parents=True, exist_ok=True)
    sprites.mkdir(parents=True, exist_ok=True)

    atlas_tiles().img.save(tiles / "finca_temporal.png")
    diana().img.save(sprites / "diana.png")
    diana_acciones().img.save(sprites / "diana_acciones.png")
    diana_herida().img.save(sprites / "diana_herida.png")
    casa_abuela().img.save(sprites / "casa_abuela.png")
    for i, tipo in enumerate(("guayacan", "verde", "naranjo")):
        arbol(tipo, 20 + i).img.save(sprites / f"arbol_{tipo}.png")
    cama().img.save(sprites / "cama.png")
    mesa().img.save(sprites / "mesa.png")
    matera().img.save(sprites / "matera.png")
    iconos().img.save(sprites / "iconos.png")
    cultivos().img.save(sprites / "cultivos.png")
    cursor().img.save(sprites / "cursor.png")
    porton(False).img.save(sprites / "porton_cerrado.png")
    porton(True).img.save(sprites / "porton_abierto.png")
    letrero().img.save(sprites / "letrero.png")
    cajon_envio().img.save(sprites / "cajon_envio.png")
    gallinas().img.save(sprites / "gallinas.png")
    comedero().img.save(sprites / "comedero.png")
    bebedero().img.save(sprites / "bebedero.png")
    huevo().img.save(sprites / "huevo.png")
    vaca().img.save(sprites / "vaca.png")
    pesebre().img.save(sprites / "pesebre.png")
    iconos_leche().img.save(sprites / "leche.png")
    cerca_rota().img.save(sprites / "cerca_rota.png")
    print("Arte temporal generado en", SALIDA)
    # Lo nuevo de las fichas de diseño, y las filas de íconos que agrega a iconos.png
    import arte_objetos
    arte_objetos.main()
    # Lo de la ronda 3 (sombras, ambiente, enemigos, HUD) y sus íconos en iconos.png
    import arte_vida
    arte_vida.main()


if __name__ == "__main__":
    main()
