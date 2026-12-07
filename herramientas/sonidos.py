#!/usr/bin/env python3
"""Efectos de sonido de GranjaViva, sintetizados por código.

Solo usa la librería estándar (wave, struct, math, random). Escribe .wav cortos,
mono, 16 bits y 22 050 Hz en granja-viva/assets/audio/. Es determinista: cada
sonido usa su propia semilla, así que correrlo dos veces da los mismos archivos.

Reglas (docs/arte/GUIA_ESTILO.md): volumen moderado (pico en -6 dBFS como
máximo), ataque corto y caída suave para que nada chasquee, y nada de sonidos
descargados.

Uso (desde la raíz del repo):
    python3 herramientas/sonidos.py
Después: cd granja-viva && godot --headless --path . --import
"""

import math
import random
import struct
import wave
from pathlib import Path

FRECUENCIA = 22050
SALIDA = Path(__file__).resolve().parent.parent / "granja-viva" / "assets" / "audio"
PICO_MAXIMO = 0.5  # -6 dBFS


# ---------------------------------------------------------------- piezas
def muestras(segundos):
    return int(segundos * FRECUENCIA)


def silencio(segundos):
    return [0.0] * muestras(segundos)


def ruido(segundos, azar):
    return [azar.uniform(-1.0, 1.0) for _ in range(muestras(segundos))]


def tono(segundos, hz_inicio, hz_fin=None, forma="seno", vibrato=0.0, vel_vibrato=5.0):
    """Un tono que puede deslizarse de hz_inicio a hz_fin. Formas: seno,
    triangulo, sierra, cuadrada."""
    hz_fin = hz_inicio if hz_fin is None else hz_fin
    n = muestras(segundos)
    fase = 0.0
    salida = []
    for i in range(n):
        t = i / max(n - 1, 1)
        hz = hz_inicio + (hz_fin - hz_inicio) * t
        hz *= 1.0 + vibrato * math.sin(2 * math.pi * vel_vibrato * i / FRECUENCIA)
        fase = (fase + hz / FRECUENCIA) % 1.0
        if forma == "seno":
            v = math.sin(2 * math.pi * fase)
        elif forma == "triangulo":
            v = 4 * abs(fase - 0.5) - 1
        elif forma == "sierra":
            v = 2 * fase - 1
        else:
            v = 1.0 if fase < 0.5 else -1.0
        salida.append(v)
    return salida


def paso_bajo(senal, hz):
    """Filtro de un polo: deja pasar lo grave, apaga lo agudo."""
    a = 1 - math.exp(-2 * math.pi * hz / FRECUENCIA)
    y, salida = 0.0, []
    for x in senal:
        y += a * (x - y)
        salida.append(y)
    return salida


def paso_alto(senal, hz):
    grave = paso_bajo(senal, hz)
    return [x - g for x, g in zip(senal, grave)]


def barrido_bajo(senal, hz_inicio, hz_fin):
    """Paso bajo cuyo corte cambia en el tiempo (como abrir y cerrar la boca)."""
    y, salida, n = 0.0, [], len(senal)
    for i, x in enumerate(senal):
        hz = hz_inicio + (hz_fin - hz_inicio) * i / max(n - 1, 1)
        a = 1 - math.exp(-2 * math.pi * hz / FRECUENCIA)
        y += a * (x - y)
        salida.append(y)
    return salida


def envolvente(senal, ataque=0.005, caida=None, sostener=0.0):
    """Sube en [ataque] segundos y luego cae (exponencial) hasta cero al final.
    [sostener] es la parte (0 a 1) de lo que queda que se mantiene antes de caer."""
    n = len(senal)
    n_ataque = max(1, muestras(ataque))
    salida = []
    for i, x in enumerate(senal):
        if i < n_ataque:
            g = i / n_ataque
        else:
            t = (i - n_ataque) / max(n - n_ataque, 1)
            if t < sostener:
                g = 1.0
            else:
                t = (t - sostener) / max(1 - sostener, 1e-6)
                g = (1 - t) ** (caida if caida else 2.0)
        salida.append(x * g)
    return salida


def mezclar(*partes):
    """Suma señales (pares (señal, volumen)) que empiezan a la vez."""
    largo = max(len(s) for s, _ in partes)
    salida = [0.0] * largo
    for senal, vol in partes:
        for i, x in enumerate(senal):
            salida[i] += x * vol
    return salida


def seguidas(*partes):
    salida = []
    for p in partes:
        salida.extend(p)
    return salida


def con_retraso(senal, segundos):
    return silencio(segundos) + senal


def normalizar(senal, pico=PICO_MAXIMO):
    alto = max((abs(x) for x in senal), default=0.0)
    if alto == 0:
        return senal
    return [x * pico / alto for x in senal]


def suavizar_bordes(senal, segundos=0.004):
    """Rampa corta al principio y al final: nunca un chasquido."""
    n = min(muestras(segundos), len(senal) // 2)
    salida = list(senal)
    for i in range(n):
        g = i / n
        salida[i] *= g
        salida[-1 - i] *= g
    return salida


def guardar(nombre, senal, pico=PICO_MAXIMO, suavizar=True):
    """[suavizar] en False para lo que va en bucle (la música): sus bordes empatan."""
    senal = normalizar(senal, pico)
    if suavizar:
        senal = suavizar_bordes(senal)
    SALIDA.mkdir(parents=True, exist_ok=True)
    with wave.open(str(SALIDA / f"{nombre}.wav"), "wb") as archivo:
        archivo.setnchannels(1)
        archivo.setsampwidth(2)
        archivo.setframerate(FRECUENCIA)
        datos = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, x)) * 32767)) for x in senal)
        archivo.writeframes(datos)


# ---------------------------------------------------------------- sonidos
def pasos():
    """Pisada suave sobre tierra: un golpecito grave y un poco de roce."""
    azar = random.Random(101)
    golpe = envolvente(tono(0.06, 120, 70), 0.002, 3)
    roce = envolvente(paso_bajo(ruido(0.07, azar), 900), 0.003, 2.5)
    return mezclar((golpe, 0.6), (roce, 0.8))


def azadon():
    """El azadón entra en la tierra: golpe sordo y terrones que se sueltan."""
    azar = random.Random(102)
    golpe = envolvente(tono(0.12, 140, 60), 0.002, 3)
    tierra = envolvente(paso_bajo(ruido(0.18, azar), 1400), 0.002, 2)
    terrones = con_retraso(envolvente(paso_bajo(ruido(0.08, azar), 2200), 0.003, 2), 0.06)
    return mezclar((golpe, 0.8), (tierra, 0.7), (terrones, 0.35))


def hacha():
    """Hachazo en madera: un "toc" con cuerpo y astillas agudas."""
    azar = random.Random(103)
    toc = envolvente(mezclar((tono(0.16, 240, 200), 1.0), (tono(0.16, 410, 380, "triangulo"), 0.4)), 0.001, 4)
    astillas = envolvente(paso_alto(ruido(0.09, azar), 1800), 0.001, 3)
    return mezclar((toc, 0.8), (astillas, 0.5))


def pico():
    """Pico contra piedra: clin metálico que se apaga rápido y un poco de polvo."""
    azar = random.Random(104)
    clin = mezclar(*[(envolvente(tono(0.22, hz), 0.001, c), v)
                     for hz, c, v in ((1760, 4, 0.6), (2630, 5, 0.4), (3950, 7, 0.25))])
    golpe = envolvente(paso_bajo(ruido(0.05, azar), 2500), 0.001, 3)
    polvo = con_retraso(envolvente(paso_bajo(ruido(0.12, azar), 1200), 0.01, 2), 0.03)
    return mezclar((clin, 0.6), (golpe, 0.6), (polvo, 0.25))


def regar():
    """Agua que cae de la regadera: chorrito con burbujas, entra y sale suave."""
    azar = random.Random(105)
    chorro = paso_bajo(paso_alto(ruido(0.45, azar), 900), 5000)
    burbujas = []
    for i in range(muestras(0.45)):
        burbujas.append(0.6 + 0.4 * math.sin(2 * math.pi * (14 + 5 * math.sin(i / 900)) * i / FRECUENCIA))
    chorro = [c * b for c, b in zip(chorro, burbujas)]
    return envolvente(chorro, 0.06, 1.5, sostener=0.5)


def sembrar():
    """Se abre un huequito en la tierra y cae la semilla: roce corto y suave."""
    azar = random.Random(106)
    roce = envolvente(paso_bajo(ruido(0.1, azar), 1600), 0.005, 2)
    semilla = con_retraso(envolvente(tono(0.05, 520, 380, "triangulo"), 0.002, 3), 0.08)
    return mezclar((roce, 0.8), (semilla, 0.35))


def cosechar():
    """Recoger algo: un "pop" y dos notas que suben (alegre, corto)."""
    pop = envolvente(tono(0.05, 300, 600), 0.002, 2)
    nota1 = envolvente(tono(0.12, 660, forma="triangulo"), 0.004, 2)
    nota2 = con_retraso(envolvente(tono(0.18, 990, forma="triangulo"), 0.004, 2), 0.08)
    return mezclar((pop, 0.5), (nota1, 0.6), (nota2, 0.6))


def cacareo():
    """Gallina criolla: "co-co-coooc", tres golpes de voz que suben de tono."""
    azar = random.Random(107)
    partes = []
    for dura, hz0, hz1, pausa in ((0.06, 620, 700, 0.05), (0.06, 640, 740, 0.05), (0.16, 700, 980, 0.0)):
        voz = mezclar((tono(dura, hz0, hz1, "sierra"), 1.0), (ruido(dura, azar), 0.15))
        voz = paso_bajo(paso_alto(voz, 400), 2600)
        partes.append(envolvente(voz, 0.004, 1.8))
        partes.append(silencio(pausa))
    return seguidas(*partes)


def mugido():
    """Mugido de Lucero: sierra grave con vibrato y la "boca" que se abre y cierra."""
    voz = tono(1.1, 118, 96, "sierra", vibrato=0.012, vel_vibrato=5.5)
    voz = barrido_bajo(voz, 350, 1100)
    voz = paso_bajo(voz, 900)
    return envolvente(voz, 0.09, 1.6, sostener=0.45)


def monedas():
    """Dos moneditas que tintinean."""
    def tin(hz):
        return mezclar((envolvente(tono(0.25, hz), 0.001, 4), 0.7), (envolvente(tono(0.25, hz * 1.5), 0.001, 6), 0.35))
    return mezclar((tin(1320), 0.8), (con_retraso(tin(1760), 0.07), 0.7))


def mochila_abrir():
    """Se abre la mochila: roce de tela que sube y un broche."""
    azar = random.Random(108)
    tela = envolvente(barrido_bajo(paso_alto(ruido(0.16, azar), 300), 800, 4000), 0.02, 2)
    broche = con_retraso(envolvente(tono(0.03, 1400, forma="triangulo"), 0.001, 3), 0.12)
    return mezclar((tela, 0.8), (broche, 0.3))


def mochila_cerrar():
    """Se cierra la mochila: el broche primero y la tela que baja."""
    azar = random.Random(109)
    broche = envolvente(tono(0.03, 1100, forma="triangulo"), 0.001, 3)
    tela = con_retraso(envolvente(barrido_bajo(paso_alto(ruido(0.14, azar), 300), 3500, 700), 0.01, 2), 0.02)
    return mezclar((broche, 0.3), (tela, 0.8))


def dialogo():
    """Blip de las letras del diálogo: cortico y redondo para que no canse."""
    return envolvente(tono(0.035, 560, 520, "triangulo"), 0.003, 2)


def puerta():
    """Puerta de madera: un crujido corto y el golpe al cerrar."""
    azar = random.Random(110)
    crujido = tono(0.22, 190, 150, "sierra", vibrato=0.08, vel_vibrato=28)
    crujido = envolvente(paso_bajo(crujido, 1200), 0.02, 1.5)
    golpe = con_retraso(envolvente(mezclar((tono(0.14, 95, 60), 1.0), (paso_bajo(ruido(0.14, azar), 700), 0.6)), 0.002, 3), 0.2)
    return mezclar((crujido, 0.5), (golpe, 0.9))


def dormir():
    """Tres notas que bajan, despacio, como para cerrar los ojos."""
    notas = []
    for i, hz in enumerate((784, 659, 523)):
        nota = envolvente(mezclar((tono(0.45, hz), 0.8), (tono(0.45, hz * 2, forma="triangulo"), 0.1)), 0.03, 2)
        notas.append((con_retraso(nota, i * 0.32), 1.0))
    return mezclar(*notas)


# ---------------------------------------------------------------- ronda 2 (fichas de docs/diseno/)
def machete():
    """Machetazo a la mata de plátano: silbido del aire y un corte seco y jugoso."""
    azar = random.Random(111)
    silbido = barrido_bajo(paso_alto(ruido(0.12, azar), 1500), 2500, 7000)
    silbido = envolvente(silbido, 0.06, 1.2, sostener=0.3)
    corte = envolvente(mezclar((paso_alto(ruido(0.14, azar), 1200), 1.0), (tono(0.14, 2300, 1900), 0.25)), 0.001, 6)
    golpe = envolvente(mezclar((tono(0.14, 170, 90), 1.0), (paso_bajo(ruido(0.14, azar), 600), 0.5)), 0.002, 4)
    return mezclar((silbido, 0.35), (con_retraso(corte, 0.11), 0.8), (con_retraso(golpe, 0.11), 0.7))


def burbuja(segundos, hz0, hz1):
    """Una burbujita: seno que sube rápido de tono y se apaga."""
    return envolvente(tono(segundos, hz0, hz1), 0.002, 3)


def llenar_regadera():
    """Se llena la regadera: chorro que entra y gorgoteo que sube de tono a
    medida que se llena (la lata "suena" más agudo con menos aire)."""
    azar = random.Random(112)
    largo = 0.4
    chorro = barrido_bajo(paso_alto(ruido(largo, azar), 500), 900, 2600)
    chorro = envolvente(chorro, 0.03, 1.5, sostener=0.6)
    partes = [(chorro, 0.5)]
    t = 0.02
    while t < largo - 0.06:
        sube = t / largo
        hz = 380 + 700 * sube + azar.uniform(-40, 40)
        partes.append((con_retraso(burbuja(0.04, hz, hz * 1.6), t), 0.5))
        t += azar.uniform(0.025, 0.045)
    return mezclar(*partes)


def regadera_vacia():
    """Ya no hay agua: una sola gota que cae."""
    gota = burbuja(0.09, 700, 1500)
    eco = con_retraso(envolvente(tono(0.06, 1100, 1500), 0.002, 4), 0.06)
    return mezclar((gota, 0.8), (eco, 0.2), (silencio(0.15), 0.0))


def echar_compost():
    """Un puñado de compost cae en la tierra: "pff" suave de tierra suelta."""
    azar = random.Random(113)
    pff = envolvente(barrido_bajo(ruido(0.2, azar), 2200, 500), 0.01, 2)
    granitos = con_retraso(envolvente(paso_bajo(ruido(0.1, azar), 3000), 0.004, 3), 0.05)
    return mezclar((pff, 0.9), (granitos, 0.25))


def voltear_compost():
    """La pala entra en el montón húmedo y lo voltea: "chof" y tierra que cae."""
    azar = random.Random(114)
    entra = envolvente(mezclar((paso_bajo(ruido(0.12, azar), 900), 1.0), (tono(0.12, 110, 70), 0.6)), 0.004, 3)
    cae = con_retraso(envolvente(barrido_bajo(ruido(0.18, azar), 1800, 500), 0.02, 2), 0.12)
    return mezclar((entra, 0.9), (cae, 0.6))


def recoger_boniga():
    """Golpe blando y húmedo al levantar la boñiga con la pala."""
    azar = random.Random(115)
    plaf = envolvente(mezclar((tono(0.15, 140, 80), 1.0), (paso_bajo(ruido(0.15, azar), 700), 0.7)), 0.003, 3)
    return plaf


def grano():
    """Maíz que cae en el comedero: muchos granitos que golpean la madera."""
    azar = random.Random(116)
    largo = 0.4
    partes = [(envolvente(paso_alto(ruido(largo, azar), 2500), 0.03, 1.5, sostener=0.4), 0.15)]
    t = 0.0
    while t < largo - 0.03:
        hz = azar.uniform(1800, 3200)
        golpe = envolvente(mezclar((tono(0.025, hz), 0.6), (paso_alto(ruido(0.025, azar), 3000), 0.6)), 0.001, 4)
        partes.append((con_retraso(golpe, t), azar.uniform(0.3, 0.7) * (1 - t / largo * 0.5)))
        t += azar.uniform(0.008, 0.022)
    return mezclar(*partes)


def cacareo_huevo():
    """La gallina avisa que puso: "co-co-co-cooo-ec", más largo y orgulloso."""
    azar = random.Random(117)
    partes = []
    for dura, hz0, hz1, pausa in ((0.05, 600, 660, 0.04), (0.05, 610, 680, 0.04), (0.05, 620, 690, 0.05),
                                  (0.2, 700, 1050, 0.0)):
        voz = mezclar((tono(dura, hz0, hz1, "sierra"), 1.0), (ruido(dura, azar), 0.15))
        voz = paso_bajo(paso_alto(voz, 400), 2600)
        partes.append(envolvente(voz, 0.004, 1.6))
        partes.append(silencio(pausa))
    return seguidas(*partes)


def recoger_huevos():
    """Toc-toc suave: dos huevos que se tocan en la mano."""
    def toc(hz):
        return envolvente(mezclar((tono(0.06, hz), 1.0), (tono(0.06, hz * 2.7), 0.3)), 0.001, 5)
    return mezclar((toc(1250), 0.8), (con_retraso(toc(1350), 0.09), 0.6))


def chorrito():
    """Chorrito de manguera que llena el bebedero y se corta cuando sube el flotador."""
    azar = random.Random(118)
    chorro = paso_bajo(paso_alto(ruido(0.5, azar), 700), 3500)
    burbujas = [0.7 + 0.3 * math.sin(2 * math.pi * 11 * i / FRECUENCIA) for i in range(muestras(0.5))]
    chorro = [c * b for c, b in zip(chorro, burbujas)]
    chorro = barrido_bajo(chorro, 1400, 3200)
    return envolvente(chorro, 0.04, 6, sostener=0.75)


def chapoteo():
    """Al cuajar la leche: la mano en la olla, un chapoteo corto."""
    azar = random.Random(119)
    agua = envolvente(barrido_bajo(paso_alto(ruido(0.3, azar), 300), 3000, 900), 0.005, 2.5)
    gotas = [(con_retraso(burbuja(0.04, hz, hz * 1.5), t), 0.4) for t, hz in ((0.06, 600), (0.13, 820), (0.19, 700))]
    return mezclar((agua, 0.8), *gotas)


def abrir_libreta():
    """La tapa de cuero que se abre y cae suave sobre la mesa."""
    azar = random.Random(120)
    roce = envolvente(barrido_bajo(paso_alto(ruido(0.12, azar), 400), 900, 2600), 0.02, 2)
    golpe = con_retraso(envolvente(mezclar((tono(0.1, 150, 95), 1.0), (paso_bajo(ruido(0.1, azar), 500), 0.8)), 0.003, 3), 0.09)
    return mezclar((roce, 0.5), (golpe, 0.9))


def pasar_pagina():
    """Roce de papel: la hoja que se levanta y se asienta."""
    azar = random.Random(121)
    papel = paso_alto(ruido(0.2, azar), 1500)
    papel = barrido_bajo(papel, 3000, 7000)
    vaiven = [0.5 + 0.5 * math.sin(math.pi * i / muestras(0.2)) ** 2 for i in range(muestras(0.2))]
    return envolvente([p * v for p, v in zip(papel, vaiven)], 0.02, 1.5, sostener=0.3)


def lapiz():
    """Garabato de lápiz: tres trazos cortos que raspan el papel."""
    azar = random.Random(122)
    partes = []
    for inicio, largo, hz in ((0.0, 0.09, 4200), (0.1, 0.07, 5200), (0.19, 0.1, 4600)):
        trazo = paso_alto(ruido(largo, azar), 2500)
        trazo = paso_bajo(trazo, hz)
        rasp = [0.6 + 0.4 * math.sin(2 * math.pi * 38 * i / FRECUENCIA) for i in range(len(trazo))]
        partes.append((con_retraso(envolvente([t * r for t, r in zip(trazo, rasp)], 0.008, 1.5, sostener=0.4), inicio), 0.8))
    return mezclar(*partes)


SONIDOS = {
    "pasos": pasos, "azadon": azadon, "hacha": hacha, "pico": pico, "regar": regar,
    "sembrar": sembrar, "cosechar": cosechar, "cacareo": cacareo, "mugido": mugido,
    "monedas": monedas, "mochila_abrir": mochila_abrir, "mochila_cerrar": mochila_cerrar,
    "dialogo": dialogo, "puerta": puerta, "dormir": dormir,
    "machete": machete, "llenar_regadera": llenar_regadera, "regadera_vacia": regadera_vacia,
    "echar_compost": echar_compost, "voltear_compost": voltear_compost, "recoger_boniga": recoger_boniga,
    "grano": grano, "cacareo_huevo": cacareo_huevo, "recoger_huevos": recoger_huevos, "chorrito": chorrito,
    "chapoteo": chapoteo, "abrir_libreta": abrir_libreta, "pasar_pagina": pasar_pagina, "lapiz": lapiz,
}


def main():
    for nombre, hacer in SONIDOS.items():
        guardar(nombre, hacer())
    print(f"{len(SONIDOS)} sonidos en {SALIDA}")


if __name__ == "__main__":
    main()
