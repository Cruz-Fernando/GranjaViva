#!/usr/bin/env python3
"""Música de GranjaViva, sintetizada por código (como los sonidos).

Una pieza corta en bucle para el día en la finca: aire de pasillo lento en 3/4
y mi menor, con bajo de guitarra en el primer tiempo, el tiple rasgueando en el
segundo y el tercero, y una flauta que lleva la melodía. La melodía y los
acordes son de aquí, no de ninguna canción.

Solo usa la librería estándar. El tiple y la guitarra son cuerdas pulsadas
(Karplus-Strong: un ruidito que se repite y se apaga, como una cuerda). La
flauta es un seno con vibrato y un poco de soplo. Es determinista.

El final empata con el principio: la cola que sobra se suma al comienzo, así
que el archivo suena en bucle sin salto. El bucle se activa en el .import
(edit/loop_mode = 2, Forward).

Uso (desde la raíz del repo):
    python3 herramientas/musica.py
Después: cd granja-viva && godot --headless --path . --import
"""

import math
import random

from sonidos import FRECUENCIA, SALIDA, guardar, muestras, paso_bajo

PULSO = 60 / 88  # segundos por tiempo (88 por minuto, tranquilo)
TIEMPOS = 3  # 3/4

# Un acorde por compás: (nombre, bajo, notas del tiple). Números MIDI.
ACORDES = {
    "Em": (40, (64, 67, 71, 76)),
    "Am": (45, (64, 69, 72, 76)),
    "B7": (47, (63, 66, 69, 71)),
    "C": (48, (64, 67, 72, 76)),
    "D": (50, (66, 69, 74, 78)),
    "G": (43, (67, 71, 74, 79)),
}
COMPASES = ("Em", "Em", "Am", "B7", "Em", "C", "D", "G",
            "C", "D", "G", "Em", "Am", "B7", "Em", "Em")

# La melodía de la flauta, compás por compás: (duración en tiempos, nota o None).
MELODIA = (
    ((1.5, 71), (0.5, 69), (1, 67)),
    ((2, 64), (1, 67)),
    ((1, 69), (1, 72), (0.5, 71), (0.5, 69)),
    ((2, 66), (1, 69)),
    ((1.5, 67), (0.5, 66), (1, 64)),
    ((1, 67), (1.5, 72), (0.5, 71)),
    ((1, 69), (1, 66), (1, 74)),
    ((3, 71),),
    ((1.5, 76), (0.5, 74), (1, 72)),
    ((1, 74), (1, 69), (1, 66)),
    ((1, 67), (1, 71), (1, 74)),
    ((2, 76), (1, 71)),
    ((1, 72), (0.5, 71), (0.5, 69), (1, 64)),
    ((1, 66), (1, 69), (1, 75)),
    ((1.5, 76), (0.5, 71), (1, 67)),
    ((2.5, 64), (0.5, None)),
)


def hz(nota):
    return 440.0 * 2 ** ((nota - 69) / 12)


def cuerda(nota, segundos, azar, brillo=0.5, caida=0.996):
    """Cuerda pulsada (Karplus-Strong). brillo alto = más metálica (tiple);
    bajo = más redonda (guitarra)."""
    largo = max(2, int(FRECUENCIA / hz(nota)))
    linea = [azar.uniform(-1, 1) for _ in range(largo)]
    linea = paso_bajo(linea, 2000 + 6000 * brillo)
    salida = []
    i = 0
    for _ in range(muestras(segundos)):
        a = linea[i % largo]
        b = linea[(i + 1) % largo]
        nueva = caida * 0.5 * (a + b)
        linea[i % largo] = nueva
        salida.append(a)
        i += 1
    return salida


def flauta(nota, segundos, azar):
    """Flauta de caña: seno con un poco de octava, vibrato que entra tarde y soplo."""
    n = muestras(segundos)
    f = hz(nota)
    fase = 0.0
    soplo = paso_bajo([azar.uniform(-1, 1) for _ in range(n)], 2500)
    salida = []
    ataque, final = muestras(0.05), muestras(0.12)
    for i in range(n):
        t = i / FRECUENCIA
        vib = 0.006 * min(1.0, t / 0.35) * math.sin(2 * math.pi * 5.2 * t)
        fase = (fase + f * (1 + vib) / FRECUENCIA) % 1.0
        v = math.sin(2 * math.pi * fase) + 0.18 * math.sin(4 * math.pi * fase) + 0.05 * soplo[i]
        g = min(1.0, i / ataque) * min(1.0, (n - i) / final)
        salida.append(v * g)
    return salida


def sumar(pista, senal, inicio, volumen):
    """Suma la señal en la pista desde [inicio] (segundos); lo que se pasa del
    final da la vuelta al principio, para que el bucle empate."""
    desde = muestras(inicio)
    total = len(pista)
    for k, x in enumerate(senal):
        pista[(desde + k) % total] += x * volumen


def finca_dia():
    azar = random.Random(301)
    compas = PULSO * TIEMPOS
    pista = [0.0] * muestras(compas * len(COMPASES))
    for c, nombre in enumerate(COMPASES):
        bajo, tiple = ACORDES[nombre]
        t0 = c * compas
        sumar(pista, cuerda(bajo, compas * 1.2, azar, brillo=0.1, caida=0.998), t0, 0.5)
        for tiempo, fuerza in ((1, 0.32), (2, 0.24)):
            for k, nota in enumerate(tiple):
                rasgueo = cuerda(nota, PULSO * 1.4, azar, brillo=0.8, caida=0.994)
                sumar(pista, rasgueo, t0 + tiempo * PULSO + k * 0.014, fuerza)
        t = t0
        for dura, nota in MELODIA[c]:
            if nota is not None:
                sumar(pista, flauta(nota, dura * PULSO * 0.95, azar), t, 0.3)
            t += dura * PULSO
    return paso_bajo(pista, 6000)


def main():
    (SALIDA / "musica").mkdir(parents=True, exist_ok=True)
    pista = finca_dia()
    # guardar() suaviza los bordes; en un bucle eso haría un bache, así que se
    # deja el principio y el final tal cual (empatan por la vuelta de sumar()).
    guardar("musica/finca_dia", pista, pico=0.45, suavizar=False)
    print(f"Música en {SALIDA / 'musica'} ({len(pista) / FRECUENCIA:.1f} s)")


if __name__ == "__main__":
    main()
