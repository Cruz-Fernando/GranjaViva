#!/usr/bin/env python3
"""Pone el arte de la ronda 3 en las escenas hechas a mano (las que no salen de
generar_mapas.py): sombras bajo Diana, los vecinos, los animales y los objetos
de la finca.

Edita el texto de los .tscn sin pasar por Godot, para que el cambio en git sea
pequeño (unas líneas por escena) y no choque con lo que otros tocan. Se puede
correr las veces que se quiera: si el nodo ya está, lo deja como está.

Uso (desde la raíz del repo):
    python3 herramientas/vida_escenas.py
"""

import base64
import random
import re
import struct
import zlib
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent / "granja-viva"
SOMBRAS = "res://assets/sprites/temporal/sombras/"


# ---------------------------------------------------------------- ayudas de texto
def agregar_recurso(texto, tipo, ruta):
    """Agrega un ext_resource (si no está) y devuelve (texto, id)."""
    m = re.search(r'\[ext_resource type="%s"[^\]]*path="%s" id="([^"]+)"\]' % (tipo, re.escape(ruta)), texto)
    if m:
        return texto, m.group(1)
    ident = "r3_" + Path(ruta).stem
    linea = f'[ext_resource type="{tipo}" path="{ruta}" id="{ident}"]'
    ultimos = list(re.finditer(r"^\[ext_resource [^\n]*\]$", texto, re.M))
    if ultimos:
        fin = ultimos[-1].end()
        texto = texto[:fin] + "\n" + linea + texto[fin:]
    else:
        fin = texto.index("\n") + 1
        texto = texto[:fin] + "\n" + linea + "\n" + texto[fin:]
    return texto, ident


def bloque_nodo(nombre, tipo, padre, props):
    lineas = [f'[node name="{nombre}" type="{tipo}" parent="{padre}"]']
    lineas += [f"{k} = {v}" for k, v in props.items()]
    return "\n".join(lineas) + "\n"


def insertar_primer_hijo(texto, bloque):
    """Pone el bloque justo después del nodo raíz: así se dibuja antes que sus hermanos."""
    raiz = re.search(r'^\[node name="[^"]+" type="[^"]+"[^\n]*\]$', texto, re.M)
    if raiz is None or "parent=" in raiz.group(0):
        raise ValueError("no encontré el nodo raíz")
    siguiente = texto.find("\n[", raiz.end())
    if siguiente == -1:
        return texto.rstrip("\n") + "\n\n" + bloque
    return texto[:siguiente + 1] + bloque + "\n" + texto[siguiente + 1:]


def tiene_nodo(texto, nombre, padre="."):
    return re.search(r'^\[node name="%s"[^\n]*parent="%s"' % (re.escape(nombre), re.escape(padre)), texto, re.M) is not None


# ---------------------------------------------------------------- sombras
# escena: (sombra, posición, escala)
SOMBRAS_ESCENAS = {
    "scenes/player/jugador.tscn": ("persona", (0, -1), None),
    "scenes/personajes/vecino.tscn": ("persona", (0, -1), None),
    "scenes/animals/gallina.tscn": ("gallina", (0, -1), None),
    "scenes/animals/vaca.tscn": ("vaca", (0, -1), None),
    "scenes/world/objetos/cajon_envio.tscn": ("objeto", (1, -1), None),
    "scenes/world/objetos/compostera.tscn": ("edificio", (2, -1), (1.1, 1.0)),
    "scenes/world/objetos/casa_abuela_exterior.tscn": ("edificio", (5, 1), (3.7, 1.0)),
}


def poner_sombra(ruta, cual, pos, escala):
    archivo = RAIZ / ruta
    texto = archivo.read_text()
    if tiene_nodo(texto, "Sombra"):
        return False
    texto, ident = agregar_recurso(texto, "Texture2D", f"{SOMBRAS}{cual}.png")
    props = {"position": f"Vector2({pos[0]}, {pos[1]})", "texture": f'ExtResource("{ident}")'}
    if escala:
        props["scale"] = f"Vector2({escala[0]}, {escala[1]})"
    texto = insertar_primer_hijo(texto, bloque_nodo("Sombra", "Sprite2D", ".", props))
    archivo.write_text(texto)
    return True


# ---------------------------------------------------------------- suelo de la finca
FINCA = "scenes/world/finca.tscn"


def leer_capa(texto, capa):
    """Devuelve (match, {(x, y): (fuente, ax, ay, alt)}) del tile_map_data de una capa."""
    m = re.search(r'(\[node name="%s"[^\n]*\]\n(?:[^\[\n][^\n]*\n)*?tile_map_data = PackedByteArray\(")([^"]*)("\))' % capa, texto)
    if m is None:
        return None, {}
    datos = base64.b64decode(m.group(2))
    celdas = {}
    for i in range(2, len(datos) - 11, 12):
        x, y, fuente, ax, ay, alt = struct.unpack("<hhHhhH", datos[i:i + 12])
        celdas[(x, y)] = (fuente, ax, ay, alt)
    return m, celdas


def escribir_capa(texto, m, celdas):
    datos = bytearray(base64.b64decode(m.group(2))[:2])
    for (x, y), (fuente, ax, ay, alt) in celdas.items():
        datos += struct.pack("<hhHhhH", x, y, fuente, ax, ay, alt)
    return texto[:m.start(2)] + base64.b64encode(bytes(datos)).decode() + texto[m.end(2):]


def variar_pasto_finca(proporcion=0.13):
    """Lo mismo que Mapa.variar_pasto() de generar_mapas.py, para la finca: algunas
    casillas de pasto liso pasan a ser de la fila 9 del atlas (pasto variado)."""
    archivo = RAIZ / FINCA
    texto = archivo.read_text()
    m, celdas = leer_capa(texto, "Suelo")
    if m is None or any(ay == 9 for _, _, ay, _ in celdas.values()):
        return False
    azar = random.Random(zlib.crc32(b"finca"))
    variantes = (0, 1, 2, 3, 4, 4, 5, 6, 6, 6, 7)
    for celda in sorted(celdas, key=lambda c: (c[1], c[0])):
        fuente, ax, ay, alt = celdas[celda]
        if fuente == 0 and ay == 0 and ax in (0, 1, 2) and azar.random() < proporcion:
            celdas[celda] = (0, azar.choice(variantes), 9, 0)
    archivo.write_text(escribir_capa(texto, m, celdas))
    return True


def main():
    for ruta, (cual, pos, escala) in SOMBRAS_ESCENAS.items():
        if poner_sombra(ruta, cual, pos, escala):
            print("Sombra en", ruta)
    if variar_pasto_finca():
        print("Pasto variado en la finca")


if __name__ == "__main__":
    main()
