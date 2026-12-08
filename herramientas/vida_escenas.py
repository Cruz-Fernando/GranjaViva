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


def poner_propiedad(texto, nombre, padre, propiedad, valor):
    """Agrega 'propiedad = valor' al nodo (si no la tiene ya)."""
    patron = r'^\[node name="%s"[^\n]*\]$' % re.escape(nombre)
    if padre is not None:
        patron = r'^\[node name="%s"[^\n]*parent="%s"[^\n]*\]$' % (re.escape(nombre), re.escape(padre))
    m = re.search(patron, texto, re.M)
    if m is None:
        raise ValueError(f"no encontré el nodo {nombre}")
    fin = texto.find("\n[", m.end())
    fin = len(texto) if fin == -1 else fin
    bloque = texto[m.end():fin]
    if re.search(r"^%s = " % re.escape(propiedad), bloque, re.M):
        return texto
    return texto[:m.end()] + bloque.rstrip("\n") + f"\n{propiedad} = {valor}\n" + texto[fin:]


# ---------------------------------------------------------------- viento y suelo vivo
VIDA = "res://scenes/efectos/vida/"
# escena: [(nodo, padre, propiedad, tipo de recurso, ruta)]
MATERIALES = {
    "scenes/world/objetos/arbol.tscn": [("Sprite2D", ".", "material", "Material", VIDA + "viento_arbol.tres")],
    # No es un material, pero va igual: el script que hace respirar y parpadear a los vecinos
    "scenes/personajes/vecino.tscn": [("Sprite2D", ".", "script", "Script", "res://scenes/personajes/vecino_respira.gd")],
    "scenes/world/campo.tscn": [
        ("Plantas", ".", "material", "Material", VIDA + "viento_mata.tres"),
        ("Plantas", ".", "script", "Script", VIDA + "hereda_material.gd"),
    ],
    "scenes/world/finca.tscn": [
        ("Suelo", ".", "material", "Material", VIDA + "suelo_vivo.tres"),
        ("Objetos", ".", "material", "Material", VIDA + "suelo_vivo.tres"),
    ],
}


def poner_materiales():
    for ruta, cambios in MATERIALES.items():
        archivo = RAIZ / ruta
        texto = archivo.read_text()
        antes = texto
        for nodo, padre, propiedad, tipo, recurso in cambios:
            texto, ident = agregar_recurso(texto, tipo, recurso)
            texto = poner_propiedad(texto, nodo, padre, propiedad, f'ExtResource("{ident}")')
        if texto != antes:
            archivo.write_text(texto)
            print("Viento / suelo vivo en", ruta)


# ---------------------------------------------------------------- humo y ambiente
HUMO = """[sub_resource type="Gradient" id="r3_humo_rampa"]
offsets = PackedFloat32Array(0, 0.25, 1)
colors = PackedColorArray(0.85, 0.84, 0.82, 0, 0.92, 0.91, 0.89, 0.7, 0.95, 0.95, 0.94, 0)
"""

NODO_HUMO = """[node name="Humo" type="CPUParticles2D" parent="."]
position = Vector2(31, -97)
amount = 7
lifetime = 2.8
direction = Vector2(0, -1)
spread = 12.0
gravity = Vector2(6, -2)
initial_velocity_min = 5.0
initial_velocity_max = 9.0
scale_amount_min = 2.0
scale_amount_max = 4.0
color_ramp = SubResource("r3_humo_rampa")
"""


def poner_humo_casa():
    """Humo del fogón de leña saliendo de la chimenea de la casa de la abuela."""
    archivo = RAIZ / "scenes/world/objetos/casa_abuela_exterior.tscn"
    texto = archivo.read_text()
    if tiene_nodo(texto, "Humo"):
        return False
    primer_nodo = texto.index("\n[node ") + 1
    texto = texto[:primer_nodo] + HUMO + "\n" + texto[primer_nodo:]
    texto = texto.rstrip("\n") + "\n\n" + NODO_HUMO
    archivo.write_text(texto)
    return True


OBJ = "res://scenes/world/objetos/"
# Bichos de ambiente de la finca: (nombre, escena, posición)
AMBIENTE_FINCA = (
    ("MariposasJardin", OBJ + "mundo/mariposas_amarillas.tscn", (300, 196)),
    ("MariposasCampo", OBJ + "mundo/mariposas_blancas.tscn", (400, 116)),
    ("CopetonesCasa", OBJ + "copetones.tscn", (176, 250)),
    ("CopetonesCorral", OBJ + "copetones.tscn", (560, 250)),
    ("LuciernagasQuebrada", OBJ + "luciernagas.tscn", (150, 280)),
    ("LuciernagasMonte", OBJ + "luciernagas.tscn", (520, 330)),
    ("Pericos", OBJ + "bandada_pericos.tscn", (0, 0)),
)


def poner_ambiente_finca():
    """Mariposas, copetones, luciérnagas y la bandada de pericos en la finca, en
    un nodo Ambiente (sin colisiones: no estorban a Diana)."""
    archivo = RAIZ / FINCA
    texto = archivo.read_text()
    if tiene_nodo(texto, "Ambiente"):
        return False
    bloques = ['[node name="Ambiente" type="Node2D" parent="."]\ny_sort_enabled = true\n']
    for nombre, escena, (x, y) in AMBIENTE_FINCA:
        texto, ident = agregar_recurso(texto, "PackedScene", escena)
        bloques.append(f'[node name="{nombre}" parent="Ambiente" instance=ExtResource("{ident}")]\n'
                       f"position = Vector2({x}, {y})\n")
    ancla = texto.index('[node name="Terrenos"')
    texto = texto[:ancla] + "\n".join(bloques) + "\n" + texto[ancla:]
    archivo.write_text(texto)
    return True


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


# HUD: los StyleBoxFlat del reloj y la energía pasan a texturas de nueve partes
# (madera, crema y tela de ruana). La barra de objetos las carga en barra.gd.
HUD = "scenes/ui/hud.tscn"
UI = "res://assets/sprites/ui/"
ESTILOS_HUD = {
    # id viejo: (id nuevo, textura, márgenes (izq, arriba, der, abajo), márgenes del contenido, extra)
    "StyleBoxFlat_marco": ("StyleBoxTexture_marco", "hud_marco.png", (6, 8, 6, 6), (8, 6, 8, 4),
                           ["axis_stretch_horizontal = 1"]),
    "StyleBoxFlat_fondo_energia": ("StyleBoxTexture_fondo_energia", "hud_energia_fondo.png", (3, 3, 3, 3), (3, 3, 3, 3), []),
    "StyleBoxFlat_relleno_energia": ("StyleBoxTexture_relleno_energia", "hud_energia_relleno.png", (2, 1, 2, 2), None, []),
}


def estilo_hud():
    p = RAIZ / HUD
    texto = p.read_text()
    cambio = False
    for viejo, (nuevo, png, margenes, contenido, extra) in ESTILOS_HUD.items():
        m = re.search(r'^\[sub_resource type="StyleBoxFlat" id="%s"\]\n(?:[^\[\n][^\n]*\n)*' % viejo, texto, re.M)
        if not m:
            continue
        texto, ident = agregar_recurso(texto, "Texture2D", UI + png)
        m = re.search(r'^\[sub_resource type="StyleBoxFlat" id="%s"\]\n(?:[^\[\n][^\n]*\n)*' % viejo, texto, re.M)
        lineas = [f'[sub_resource type="StyleBoxTexture" id="{nuevo}"]']
        if contenido:
            for lado, v in zip(("left", "top", "right", "bottom"), contenido):
                lineas.append(f"content_margin_{lado} = {float(v)}")
        lineas.append(f'texture = ExtResource("{ident}")')
        for lado, v in zip(("left", "top", "right", "bottom"), margenes):
            lineas.append(f"texture_margin_{lado} = {float(v)}")
        lineas += extra
        texto = texto[:m.start()] + "\n".join(lineas) + "\n" + texto[m.end():]
        texto = texto.replace(f'SubResource("{viejo}")', f'SubResource("{nuevo}")')
        cambio = True
    if cambio:
        p.write_text(texto)
    return cambio


def main():
    for ruta, (cual, pos, escala) in SOMBRAS_ESCENAS.items():
        if poner_sombra(ruta, cual, pos, escala):
            print("Sombra en", ruta)
    if variar_pasto_finca():
        print("Pasto variado en la finca")
    poner_materiales()
    if poner_humo_casa():
        print("Humo en la chimenea de la casa de la abuela")
    if poner_ambiente_finca():
        print("Bichos de ambiente en la finca")
    if estilo_hud():
        print("HUD con madera y ruana")


if __name__ == "__main__":
    main()
