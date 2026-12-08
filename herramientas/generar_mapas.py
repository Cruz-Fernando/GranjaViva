#!/usr/bin/env python3
"""Genera las escenas de los mapas del mundo: vereda, pueblo, río, las zonas altas
(nacimiento, páramo, bosque de niebla y cueva) y los interiores.

Escribe en granja-viva/scenes/world/:
  objetos/mundo/*.tscn   edificios, decorado, plantas que se cosechan
  vereda.tscn, pueblo.tscn, rio.tscn
  interiores/*.tscn      tienda, panadería, casa comunal y casas que se visitan

Se corre una vez para crear los mapas. Después los mapas son escenas normales
que se editan en Godot. OJO: volver a correrlo sobrescribe esos cambios.

Uso (desde la raíz del repo, después de arte_mundo.py e importar_arte_mundo.gd):
    python3 herramientas/generar_mapas.py [carpeta para vistas previas]
"""

import base64
import math
import random
import struct
import sys
import zlib
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from arte_mundo import CHIMENEAS  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent / "granja-viva"
MUNDO = RAIZ / "scenes" / "world"
T = 16

# Puertas de las zonas altas: se abren con los proyectos de la Junta. Las mismas
# van en la salida del bosque de finca.tscn (que no sale de aquí).
CERRADA_BOSQUE = dict(
    requiere_bandera="proyecto_puente_colgante_hecho",
    aviso_cerrada="El puente colgante de la quebrada está caído. La Junta lo quiere volver a colgar: mire el tablero de la casa comunal.")
CERRADA_PARAMO = dict(
    requiere_bandera="proyecto_reserva_nacimiento_hecho",
    aviso_cerrada="Más arriba empieza la Reserva del nacimiento y no hay sendero. Es un proyecto de la Junta: mire el tablero de la casa comunal.")
TILESET_FINCA = "res://assets/tiles/temporal/finca_temporal.tres"
TILESET_MUNDO = "res://assets/tiles/temporal/mundo_temporal.tres"
SPR = "res://assets/sprites/temporal/mundo/"


# ---------------------------------------------------------------- escritura de .tscn
def valor(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, Crudo):
        return v.texto
    if isinstance(v, tuple):
        return "Vector2(%s, %s)" % (valor(v[0]), valor(v[1]))
    if isinstance(v, dict):
        return "{" + ", ".join(f"{valor(k)}: {valor(x)}" for k, x in v.items()) + "}"
    if isinstance(v, Nombre):
        return f'&"{v.texto}"'
    s = str(v).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return f'"{s}"'


class Crudo:
    def __init__(self, texto):
        self.texto = texto


class Nombre:
    """StringName de Godot: &"texto"."""
    def __init__(self, texto):
        self.texto = texto


class Escena:
    def __init__(self, nombre, tipo, **props):
        self.ext = []
        self.subs = []
        self.nodos = []
        self.nodo(nombre, tipo, None, **props)

    def recurso(self, tipo, ruta):
        for i, (t, r) in enumerate(self.ext):
            if r == ruta:
                return Crudo(f'ExtResource("{i + 1}")')
        self.ext.append((tipo, ruta))
        return Crudo(f'ExtResource("{len(self.ext)}")')

    def sub(self, tipo, **props):
        ident = f"{tipo}_{len(self.subs) + 1}"
        self.subs.append((tipo, ident, props))
        return Crudo(f'SubResource("{ident}")')

    def rect(self, ancho, alto):
        return self.sub("RectangleShape2D", size=(float(ancho), float(alto)))

    def nodo(self, nombre, clase_nodo, padre=".", instancia=None, indice=None, **props):
        self.nodos.append((nombre, clase_nodo, padre, instancia, indice, props))

    def texto(self):
        lineas = ["[gd_scene format=3]", ""]
        for i, (tipo, ruta) in enumerate(self.ext):
            lineas.append(f'[ext_resource type="{tipo}" path="{ruta}" id="{i + 1}"]')
        if self.ext:
            lineas.append("")
        for tipo, ident, props in self.subs:
            lineas.append(f'[sub_resource type="{tipo}" id="{ident}"]')
            for k, v in props.items():
                lineas.append(f"{k} = {valor(v)}")
            lineas.append("")
        for nombre, tipo, padre, instancia, indice, props in self.nodos:
            cab = f'[node name="{nombre}"'
            if tipo:
                cab += f' type="{tipo}"'
            if padre is not None:
                cab += f' parent="{padre}"'
            if indice is not None:
                cab += f' index="{indice}"'
            if instancia is not None:
                cab += f" instance={instancia.texto}"
            lineas.append(cab + "]")
            for k, v in props.items():
                lineas.append(f"{k} = {valor(v)}")
            lineas.append("")
        return "\n".join(lineas)

    def guardar(self, ruta):
        ruta.parent.mkdir(parents=True, exist_ok=True)
        ruta.write_text(self.texto())


def datos_tiles(celdas):
    """Codifica {(x, y): (fuente, ax, ay)} como tile_map_data de un TileMapLayer."""
    b = bytearray(b"\x00\x00")
    for (x, y), (s, ax, ay) in sorted(celdas.items(), key=lambda c: (c[0][1], c[0][0])):
        b += struct.pack("<hhHhhH", x, y, s, ax, ay, 0)
    return Crudo('PackedByteArray("%s")' % base64.b64encode(bytes(b)).decode())


def estilo_etiqueta(ancho=120):
    return dict(
        offset_left=-ancho / 2, offset_top=-14.0, offset_right=ancho / 2, offset_bottom=-2.0,
        horizontal_alignment=1, vertical_alignment=2,
        theme_override_colors__font_color=Crudo("Color(1, 1, 1, 1)"),
        theme_override_colors__font_outline_color=Crudo("Color(0.16, 0.11, 0.08, 1)"),
        theme_override_constants__outline_size=3,
        theme_override_font_sizes__font_size=8,
    )


def props_godot(props):
    # Los nombres con "/" no son identificadores de Python: se escriben con "__".
    return {k.replace("__", "/"): v for k, v in props.items()}


# ---------------------------------------------------------------- catálogo de objetos
# nombre -> datos para la vista previa: textura, tamaño del cuadro y si es tira
CATALOGO = {}


def tam_png(nombre):
    with Image.open(RAIZ / "assets/sprites/temporal/mundo" / f"{nombre}.png") as im:
        return im.size


SOMBRAS = "res://assets/sprites/temporal/sombras/"
VIDA = "res://scenes/efectos/vida/"
# Lo que se mece con el viento (shader viento.gdshader) y con qué material.
VIENTO = {
    "arbol_durazno": "viento_arbol", "arbol_guayabo": "viento_arbol", "arbol_tomate_arbol": "viento_arbol",
    "arbol_niebla": "viento_arbol", "arbol_niebla_2": "viento_arbol", "ceiba": "viento_ceiba",
    "arbusto_mora": "viento_mata", "arbusto_uchuva": "viento_mata", "helecho": "viento_mata",
    "silvestre_guascas": "viento_mata", "silvestre_hierbabuena": "viento_mata", "silvestre_berros": "viento_mata",
}


def material_viento(e, nombre, sprite):
    if nombre in VIENTO:
        sprite["material"] = e.recurso("Material", f"{VIDA}{VIENTO[nombre]}.tres")
# Los que ya traen la sombra dibujada en su PNG o no la necesitan.
SIN_SOMBRA = {"gallinero"}


def tiene_sombra_dibujada(ruta_png):
    """Los árboles de arte_mundo.py traen su sombra semitransparente en el PNG."""
    with Image.open(ruta_png) as im:
        im = im.convert("RGBA")
        ancho, alto = im.size
        return any(40 < im.getpixel((x, y))[3] < 160 for y in range(alto - 6, alto) for x in range(ancho))


def poner_sombra(e, nombre, ruta_png, ancho, edificio=False):
    """Sombra suave en el suelo (sombras/*.png de arte_vida.py), antes del sprite
    para que quede debajo. Los edificios la llevan corrida a la derecha (la luz
    viene de arriba a la izquierda)."""
    if nombre in SIN_SOMBRA or tiene_sombra_dibujada(ruta_png):
        return
    if edificio:
        e.nodo("Sombra", "Sprite2D", texture=e.recurso("Texture2D", SOMBRAS + "edificio.png"),
               position=(4.0, 1.0), scale=(round((ancho + 6) / 32, 2), 1.0))
    else:
        e.nodo("Sombra", "Sprite2D", texture=e.recurso("Texture2D", SOMBRAS + "objeto.png"),
               position=(1.0, -1.0), scale=(round(max(ancho * 0.9, 10) / 16, 2), 1.0))


def escena_objeto(nombre, base=None, base_y=None, textura=None, cuadros=1, script=None, fps=None, extra=None):
    """Objeto con sprite y colisión en la base. base=(ancho, alto) o None para no chocar.
    fps anima la tira de cuadros; extra(e) agrega nodos propios del objeto."""
    textura = textura or SPR + f"{nombre}.png"
    ruta_png = RAIZ / textura.replace("res://", "")
    with Image.open(ruta_png) as im:
        ancho, alto = im.size
    ancho //= cuadros
    clase = "".join(p.capitalize() for p in nombre.split("_"))
    e = Escena(clase, "StaticBody2D")
    if script:
        e.nodos[0][5]["script"] = e.recurso("Script", script)
    sprite = {}
    if fps:
        sprite["script"] = e.recurso("Script", "res://scenes/world/objetos/animado.gd")
    sprite.update(texture=e.recurso("Texture2D", textura), centered=False, offset=(-ancho / 2, -float(alto)))
    if cuadros > 1:
        sprite["hframes"] = cuadros
    if fps:
        sprite["cuadros_por_segundo"] = float(fps)
    material_viento(e, nombre, sprite)
    if base:
        poner_sombra(e, nombre, ruta_png, ancho)
    e.nodo("Sprite2D", "Sprite2D", **sprite)
    if base:
        y = -base[1] / 2 if base_y is None else base_y
        e.nodo("CollisionShape2D", "CollisionShape2D", position=(0.0, float(y)), shape=e.rect(*base))
    if extra:
        extra(e)
    ruta = f"res://scenes/world/objetos/mundo/{nombre}.tscn"
    e.guardar(RAIZ / ruta.replace("res://", ""))
    CATALOGO[nombre] = dict(textura=ruta_png, ancho=ancho, alto=alto, ruta=ruta)
    return ruta


def luz_farol(e):
    degradado = e.sub("Gradient", offsets=Crudo("PackedFloat32Array(0, 1)"),
                      colors=Crudo("PackedColorArray(1, 1, 1, 1, 1, 1, 1, 0)"))
    textura = e.sub("GradientTexture2D", gradient=degradado, fill=1, fill_from=(0.5, 0.5), fill_to=(1.0, 0.5),
                    width=160, height=160)
    e.nodo("Luz", "PointLight2D", position=(0.0, -34.0), color=Crudo("Color(1, 0.82, 0.55, 1)"), energy=0.9,
           texture=textura, enabled=False)


def alcance_letrero_mapa(e):
    """Zona donde Diana puede leer el letrero y el aviso "E: ver el mapa"."""
    e.nodo("Alcance", "Area2D")
    e.nodo("CollisionShape2D", "CollisionShape2D", padre="Alcance", position=(0.0, -4.0), shape=e.rect(40, 36))
    etiqueta = estilo_etiqueta(80)
    etiqueta["offset_top"] = -44.0
    etiqueta["offset_bottom"] = -32.0
    etiqueta["text"] = "E: ver el mapa"
    e.nodo("Aviso", "Label", **props_godot(etiqueta))


PUERTAS = {}  # edificio -> x de la puerta dentro del sprite (de arte_mundo.py)


def escena_edificio(nombre, puerta_x, interior=None, aviso=None, base=None):
    """Edificio con colisión en la base y, si se entra, una Puerta al interior."""
    textura = SPR + f"{nombre}.png"
    ancho, alto = tam_png(nombre)
    clase = "".join(p.capitalize() for p in nombre.split("_"))
    e = Escena(clase, "StaticBody2D")
    tex = e.recurso("Texture2D", textura)
    poner_sombra(e, nombre, RAIZ / textura.replace("res://", ""), ancho, edificio=True)
    e.nodo("Sprite2D", "Sprite2D", texture=tex, centered=False, offset=(-ancho / 2, -float(alto)))
    base = base or (ancho - 10, 30)
    e.nodo("CollisionShape2D", "CollisionShape2D", position=(0.0, -base[1] / 2), shape=e.rect(*base))
    if nombre in CHIMENEAS:
        rampa = e.sub("Gradient", offsets=Crudo("PackedFloat32Array(0, 1)"),
                      colors=Crudo("PackedColorArray(0.9, 0.9, 0.88, 0.75, 0.9, 0.9, 0.88, 0)"))
        e.nodo("Humo", "CPUParticles2D", position=(CHIMENEAS[nombre] + 4 - ancho / 2, -float(alto)),
               amount=6, lifetime=2.6, direction=(0.0, -1.0), spread=14.0, gravity=(5.0, -3.0),
               initial_velocity_min=5.0, initial_velocity_max=9.0, scale_amount_min=2.0,
               scale_amount_max=4.0, color_ramp=rampa)
    dx = float(puerta_x - ancho // 2)
    if interior:
        e.nodo("Puerta", None, instancia=e.recurso("PackedScene", "res://scenes/world/puerta.tscn"),
               position=(dx, 2.0), mapa_destino=f"res://scenes/world/interiores/{nombre}.tscn",
               punto_llegada="Entrada")
    elif aviso:
        e.nodo("Aviso", None, instancia=e.recurso("PackedScene", "res://scenes/world/objetos/aviso.tscn"),
               position=(dx, 6.0), texto=aviso)
    ruta = f"res://scenes/world/objetos/mundo/{nombre}.tscn"
    e.guardar(RAIZ / ruta.replace("res://", ""))
    CATALOGO[nombre] = dict(textura=RAIZ / textura.replace("res://", ""), ancho=ancho, alto=alto, ruta=ruta)
    PUERTAS[nombre] = dx
    return ruta


# Temporadas: 0 Verano grande, 1 Primeras lluvias, 2 Veranillo, 3 Segundas lluvias
def escena_recolectable(nombre, textura, item, nombre_item, minimo, maximo, dias,
                        base=None, alcance=(36, 36), desaparece=False, verbo="cosechar", temporadas=()):
    ruta_png = RAIZ / textura.replace("res://", "")
    with Image.open(ruta_png) as im:
        ancho, alto = im.size
    ancho //= 2
    clase = "".join(p.capitalize() for p in nombre.split("_"))
    e = Escena(clase, "StaticBody2D", script=None)
    e.nodos[0][5]["script"] = e.recurso("Script", "res://scenes/world/objetos/recolectable.gd")
    e.nodos[0][5].update(item_id=Nombre(item), nombre_item=nombre_item, cantidad_minima=minimo,
                         cantidad_maxima=maximo, dias_para_volver=dias, desaparece=desaparece, verbo=verbo)
    if temporadas:
        e.nodos[0][5]["temporadas"] = Crudo("Array[int]([%s])" % ", ".join(str(t) for t in temporadas))
    sprite = dict(texture=e.recurso("Texture2D", textura), centered=False,
                  offset=(-ancho / 2, -float(alto)), hframes=2)
    material_viento(e, nombre, sprite)
    e.nodo("Sprite2D", "Sprite2D", **sprite)
    if base:
        e.nodo("CollisionShape2D", "CollisionShape2D", position=(0.0, -base[1] / 2), shape=e.rect(*base))
    e.nodo("Alcance", "Area2D")
    e.nodo("CollisionShape2D", "CollisionShape2D", padre="Alcance", position=(0.0, -6.0), shape=e.rect(*alcance))
    etiqueta = estilo_etiqueta(80)
    etiqueta["offset_top"] = -float(alto) - 12
    etiqueta["offset_bottom"] = -float(alto)
    etiqueta["text"] = "E: " + verbo
    e.nodo("Aviso", "Label", **props_godot(etiqueta))
    ruta = f"res://scenes/world/objetos/mundo/{nombre}.tscn"
    e.guardar(RAIZ / ruta.replace("res://", ""))
    CATALOGO[nombre] = dict(textura=ruta_png, ancho=ancho, alto=alto, ruta=ruta)
    return ruta


def escenas_base():
    """Aviso y PuntoPesca: escenas pequeñas que usan los mapas."""
    e = Escena("Aviso", "Area2D")
    e.nodos[0][5]["script"] = e.recurso("Script", "res://scenes/world/objetos/aviso.gd")
    e.nodo("CollisionShape2D", "CollisionShape2D", shape=e.rect(28, 20))
    etiqueta = estilo_etiqueta(160)
    etiqueta.update(offset_top=-40.0, offset_bottom=-12.0, autowrap_mode=3)
    e.nodo("Texto", "Label", **props_godot(etiqueta))
    e.guardar(MUNDO / "objetos" / "aviso.tscn")

    e = Escena("PuntoPesca", "Area2D")
    e.nodos[0][5]["script"] = e.recurso("Script", "res://scenes/world/objetos/punto_pesca.gd")
    e.nodo("CollisionShape2D", "CollisionShape2D", shape=e.rect(48, 48))
    e.nodo("Ondas", "Sprite2D", texture=e.recurso("Texture2D", SPR + "pozo_trucha.png"), hframes=2)
    e.nodo("Animacion", "Timer", wait_time=0.6, autostart=True)
    etiqueta = estilo_etiqueta(80)
    etiqueta.update(offset_top=-26.0, offset_bottom=-14.0)
    e.nodo("Aviso", "Label", **props_godot(etiqueta))
    e.guardar(MUNDO / "objetos" / "punto_pesca.tscn")
    CATALOGO["punto_pesca"] = dict(textura=RAIZ / "assets/sprites/temporal/mundo/pozo_trucha.png",
                                   ancho=16, alto=16, ruta="res://scenes/world/objetos/punto_pesca.tscn",
                                   centrado=True)
    CATALOGO["aviso"] = dict(textura=None, ruta="res://scenes/world/objetos/aviso.tscn")
    # La radio está hecha a mano (scenes/world/objetos/radio.tscn); aquí solo se pone.
    CATALOGO["radio"] = dict(textura=None, ruta="res://scenes/world/objetos/radio.tscn")
    # Los tableros que se leen con E (encargos y Junta) también están hechos a mano.
    CATALOGO["tablero"] = dict(textura=None, ruta="res://scenes/world/objetos/tablero.tscn")
    CATALOGO["arbol"] = dict(textura=RAIZ / "assets/sprites/temporal/arbol_verde.png", ancho=32, alto=48,
                             ruta="res://scenes/world/objetos/arbol.tscn")


def crear_objetos():
    escenas_base()
    # (nombre, x de la puerta, ¿interior?, aviso si está cerrado)
    edificios = [
        ("casa_comunal", 72, True, None),
        ("casa_lucia", 48, True, None),
        ("casa_efrain", 52, False, "Casa de Don Efraín"),
        ("casa_ruperta", 48, False, "Casa de Doña Ruperta"),
        ("quesera_ruperta", 28, False, "Quesera de Doña Ruperta"),
        ("casa_mateo", 44, False, "Casa de Mateo"),
        ("casa_ines", 52, True, None),
        ("tienda_aurelio", 60, True, None),
        ("panaderia_mogolla", 60, True, None),
        ("escuela", 80, False, "Escuela de Pueblo Chitaga. Hoy no hay clase"),
        ("casa_marleny", 36, False, "Casa de la profe Marleny"),
        ("puesto_salud", 56, True, None),
        ("cooperativa", 64, False, "La cooperativa todavía no abre"),
        ("casa_yeison", 36, False, "Casa de Yeison"),
        ("tienda_tejo", 40, False, "Cancha de tejo. Se juega los viernes por la noche"),
        ("casa_balcon_1", 48, False, "Una casa del pueblo"),
        ("casa_balcon_2", 48, False, "Una casa del pueblo"),
        ("casa_balcon_3", 48, False, "Una casa del pueblo"),
        ("iglesia", 72, True, None),
        ("casa_julian", 40, True, None),
    ]
    for nombre, px, interior, aviso in edificios:
        base = (136, 34) if nombre == "iglesia" else None
        escena_edificio(nombre, px, interior, aviso, base)
    # De la finca: el gallinero de la abuela, vacío hasta que lleguen las gallinas
    escena_edificio("gallinero", 13, None, "Gallinero de la abuela. Está vacío: todavía no hay gallinas", (36, 12))

    decorado = {
        "ceiba": ((26, 12), -6), "cascadas": ((184, 104), -52), "boca_cueva": ((60, 46), -24),
        "colmena": ((12, 8), None), "tablero_junta": ((28, 6), None), "letrero": ((6, 4), None),
        "banca": ((30, 8), None), "farol": ((6, 4), None), "chiva": ((88, 18), None),
        "toldo_rojo": ((44, 10), None), "toldo_verde": ((44, 10), None), "toldo_azul": ((44, 10), None),
        "piedra_lavar": ((28, 10), None), "canoa": ((44, 8), None), "redes": ((28, 6), None),
        "bocin_tejo": ((30, 26), None), "mostrador": ((64, 18), None), "estante_tienda": ((48, 14), None),
        "estante_miel": ((48, 14), None), "estante_remedios": ((48, 14), None), "horno_barro": ((46, 18), None),
        "vitrina_pan": ((48, 18), None), "mesa_larga": ((76, 14), None), "silla": ((12, 6), None),
        "estufa_lena": ((32, 14), None), "tablero_corcho": (None, None), "cuadro_virgen": (None, None),
    }
    del decorado["cascadas"], decorado["farol"]
    for nombre, (base, base_y) in decorado.items():
        escena_objeto(nombre, base, base_y)
    escena_objeto("cascadas", (184, 104), -52, cuadros=3, fps=5)
    escena_objeto("farol", (6, 4), None, script="res://scenes/world/objetos/farol.gd", extra=luz_farol)
    escena_objeto("letrero_mapa", (22, 6), None, script="res://scenes/world/objetos/letrero_mapa.gd",
                  extra=alcance_letrero_mapa)
    for nombre in ("radio_cabina", "equipos_antena"):
        escena_objeto(nombre, (28, 8), None)
    escena_objeto("camilla", (44, 10), None)
    escena_objeto("cama_decorado", (14, 22), None, "res://assets/sprites/temporal/cama.png")
    escena_objeto("mesa_decorado", (28, 10), None, "res://assets/sprites/temporal/mesa.png")
    escena_objeto("matera_decorado", (10, 6), None, "res://assets/sprites/temporal/matera.png")

    t = "res://assets/sprites/temporal/mundo/"
    # El durazno se cosecha en los tiempos secos y la guayaba con las lluvias
    escena_recolectable("arbol_durazno", t + "arbol_durazno.png", "durazno", "Durazno", 2, 4, 5, (10, 6), (40, 40),
                        temporadas=(0, 2))
    escena_recolectable("arbol_guayabo", t + "arbol_guayabo.png", "guayaba", "Guayaba", 2, 4, 4, (10, 6), (40, 40),
                        temporadas=(1, 3))
    escena_recolectable("arbol_tomate_arbol", t + "arbol_tomate_arbol.png", "tomate_arbol", "Tomate de árbol",
                        2, 3, 4, (8, 6), (40, 40))
    escena_recolectable("arbusto_mora", t + "arbusto_mora.png", "mora", "Mora", 3, 6, 3, (14, 8), (32, 32))
    escena_recolectable("arbusto_uchuva", t + "arbusto_uchuva.png", "uchuva", "Uchuva", 3, 6, 3, (14, 8), (32, 32))
    # Las guascas brotan con las lluvias; la hierbabuena y los berros, todo el año
    for nombre, texto_item, temporadas in (("guascas", "Guascas", (1, 2, 3)), ("hierbabuena", "Hierbabuena", ()),
                                           ("berros", "Berros", ())):
        escena_recolectable(f"silvestre_{nombre}", t + f"silvestre_{nombre}.png", nombre, texto_item, 1, 2, 2,
                            None, (24, 24), True, "recoger", temporadas)

    # Zonas altas: nacimiento, páramo, bosque de niebla y cueva
    for nombre in ("frailejon", "frailejon_2"):
        escena_objeto(nombre, (6, 4), None)
    for nombre in ("arbol_niebla", "arbol_niebla_2"):
        escena_objeto(nombre, (10, 6), None)
    escena_objeto("helecho", None, None)
    escena_objeto("estalagmita", (8, 6), None)
    escena_objeto("ojo_de_agua", (44, 22), None)
    escena_objeto("vivero", (44, 8), None)
    escena_objeto("salida_cueva", None, None)
    # La niebla flota encima de todo y se mueve despacio
    e = Escena("Niebla", "Sprite2D")
    e.nodos[0][5].update(script=e.recurso("Script", "res://scenes/world/objetos/niebla.gd"), z_index=5,
                         texture=e.recurso("Texture2D", SPR + "niebla.png"))
    ruta = "res://scenes/world/objetos/mundo/niebla.tscn"
    e.guardar(RAIZ / ruta.replace("res://", ""))
    CATALOGO["niebla"] = dict(textura=None, ruta=ruta)

    # Mariposas y abejas: escenas con el script Fauna
    for nombre, textura, cantidad, radio, velocidad, aleteo in (
            ("mariposas_amarillas", "mariposa_amarilla", 3, 48.0, 14.0, 7.0),
            ("mariposas_azules", "mariposa_azul", 2, 56.0, 16.0, 6.0),
            ("mariposas_blancas", "mariposa_blanca", 3, 40.0, 12.0, 8.0),
            ("abejas", "abeja", 6, 28.0, 24.0, 16.0),
            ("guacharos", "guacharo", 4, 70.0, 30.0, 5.0)):
        e = Escena("".join(x.capitalize() for x in nombre.split("_")), "Node2D")
        e.nodos[0][5].update(script=e.recurso("Script", "res://scenes/world/objetos/fauna.gd"), z_index=2,
                             textura=e.recurso("Texture2D", SPR + f"{textura}.png"), cantidad=cantidad,
                             radio=radio, velocidad=velocidad, aleteo=aleteo)
        if nombre == "guacharos":
            e.nodos[0][5]["horario"] = 2  # en la cueva siempre vuelan
        ruta = f"res://scenes/world/objetos/mundo/{nombre}.tscn"
        e.guardar(RAIZ / ruta.replace("res://", ""))
        CATALOGO[nombre] = dict(textura=None, ruta=ruta)


# ---------------------------------------------------------------- mapas
N, E, S, O = 1, 2, 4, 8


class Mapa:
    def __init__(self, nombre, clase, ancho, alto, semilla):
        self.nombre, self.clase = nombre, clase
        self.ancho, self.alto = ancho, alto
        self.azar = random.Random(semilla)
        self.suelo = {}         # tileset finca
        self.calles = {}        # tileset mundo
        self.objetos = {}       # tileset finca, con y-sort (cercas, rocas)
        self.objetos_mundo = {}  # tileset mundo, con y-sort (pirca, derrumbe)
        self.agua, self.camino, self.empedrado, self.losas = set(), set(), set(), set()
        self.ocupado = set()
        self.instancias = []    # (grupo, nombre, objeto, x, y, props)
        self.llegadas = {}
        self.puntos = {}        # nombre -> (x, y) en píxeles, para las rutas de los personajes
        self.salidas = []
        self.interior = False

    def dentro(self, x, y):
        return 0 <= x < self.ancho and 0 <= y < self.alto

    def linea(self, conjunto, x0, y0, x1, y1, grosor=1):
        for y in range(min(y0, y1), max(y0, y1) + grosor):
            for x in range(min(x0, x1), max(x0, x1) + grosor):
                if self.dentro(x, y):
                    conjunto.add((x, y))
                    self.ocupado.add((x, y))

    def area(self, conjunto_o_dic, x0, y0, x1, y1, tile=None):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if tile is None:
                    conjunto_o_dic.add((x, y))
                else:
                    conjunto_o_dic[(x, y)] = tile
                self.ocupado.add((x, y))

    def poner(self, grupo, objeto, x, y, nombre=None, **props):
        """x, y en tiles (pueden tener decimales): la base del objeto."""
        px, py = round(x * T), round(y * T)
        nombre = nombre or "".join(p.capitalize() for p in objeto.split("_"))
        usados = {i[1] for i in self.instancias}
        base, n = nombre, 2
        while nombre in usados:
            nombre, n = f"{base}{n}", n + 1
        self.instancias.append((grupo, nombre, objeto, px, py, props))
        datos = CATALOGO.get(objeto, {})
        if datos.get("ancho"):
            w, h = datos["ancho"] / T, datos["alto"] / T
            for cy in range(math.floor(y - h), math.ceil(y)):
                for cx in range(math.floor(x - w / 2), math.ceil(x + w / 2)):
                    self.ocupado.add((cx, cy))
        return nombre

    def edificio(self, objeto, x, base_y, salida=None):
        """Pone un edificio con su puerta y, si tiene interior, el punto de llegada al salir."""
        nombre = self.poner("Edificios", objeto, x, base_y)
        puerta_x = x * T + PUERTAS[objeto]
        for dy in (0, 1):
            self.ocupado.add((int(puerta_x // T), base_y + dy))
        if salida:
            self.llegadas[salida] = (puerta_x, base_y * T + 24)
        return nombre

    def aviso(self, x, y, texto):
        self.instancias.append(("Avisos", f"Aviso{len([i for i in self.instancias if i[0] == 'Avisos']) + 1}",
                                "aviso", round(x * T), round(y * T), {"texto": texto}))

    def punto(self, nombre, x, y):
        self.puntos[nombre] = (round(x * T), round(y * T))

    def salida(self, nombre, x, y, ancho, alto, destino, llegada, **extra):
        """extra: más propiedades de la puerta (requiere_bandera, aviso_cerrada)."""
        self.salidas.append((nombre, x * T, y * T, ancho * T, alto * T, destino, llegada, extra))

    def arboles(self, zona, densidad, tipos=(1, 1, 1, 0, 2), separacion=2):
        """Siembra árboles de la finca (arbol.tscn) en celdas libres de una zona."""
        x0, y0, x1, y1 = zona
        puestos = []
        celdas = [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]
        self.azar.shuffle(celdas)
        for x, y in celdas:
            if self.azar.random() > densidad:
                continue
            huella = {(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-2, -1, 0)}
            if huella & self.ocupado:
                continue
            if any(abs(x - a) < separacion and abs(y - b) < separacion for a, b in puestos):
                continue
            puestos.append((x, y))
            self.poner("Arboles", "arbol", x + 0.5, y + 0.85, tipo=self.azar.choice(tipos))
            for c in huella:
                self.ocupado.add(c)

    def rocas_y_flores(self, cantidad_rocas, cantidad_flores, cantidad_matas=0):
        libres = [(x, y) for y in range(self.alto) for x in range(self.ancho) if (x, y) not in self.ocupado]
        self.azar.shuffle(libres)
        for x, y in libres[:cantidad_rocas]:
            self.objetos[(x, y)] = (7, 0)
            self.ocupado.add((x, y))
        for x, y in libres[cantidad_rocas:cantidad_rocas + cantidad_matas]:
            self.objetos[(x, y)] = (3, 1)
            self.ocupado.add((x, y))
        for x, y in libres[cantidad_rocas + cantidad_matas:cantidad_rocas + cantidad_matas + cantidad_flores]:
            self.suelo[(x, y)] = (self.azar.choice((3, 4)), 0)

    def cerca_rect(self, x0, y0, x1, y1, huecos=()):
        for x in range(x0, x1 + 1):
            for y in (y0, y1):
                if (x, y) not in huecos:
                    self.objetos[(x, y)] = (2, 1) if x in (x0, x1) else (0, 1)
                self.ocupado.add((x, y))
        for y in range(y0 + 1, y1):
            for x in (x0, x1):
                if (x, y) not in huecos:
                    self.objetos[(x, y)] = (1, 1)
                self.ocupado.add((x, y))

    def _mascara(self, conjunto, x, y):
        m = 0
        for bit, (dx, dy) in ((N, (0, -1)), (E, (1, 0)), (S, (0, 1)), (O, (-1, 0))):
            v = (x + dx, y + dy)
            if v in conjunto or not self.dentro(*v):
                m |= bit
        return m

    def armar_suelo(self):
        for y in range(self.alto):
            for x in range(self.ancho):
                if (x, y) not in self.suelo:
                    self.suelo[(x, y)] = (self.azar.choice((0, 0, 0, 1, 1, 2)), 0)
        for x, y in self.losas:
            self.calles[(x, y)] = (0, 2)
        self.empedrado -= self.losas
        for x, y in self.camino:
            m = self._mascara(self.camino | self.empedrado | self.losas, x, y)
            self.suelo[(x, y)] = (m % 8, 4 + m // 8)
        for x, y in self.agua:
            m = self._mascara(self.agua, x, y)
            self.suelo[(x, y)] = (m % 8, 2 + m // 8)
        for x, y in self.empedrado:
            m = self._mascara(self.empedrado | self.camino | self.losas, x, y)
            self.calles[(x, y)] = (m % 8, m // 8)
        self.variar_pasto()

    def variar_pasto(self, proporcion=0.13):
        """Cambia algunas casillas de pasto liso por las de la fila 9 del atlas
        (margaritas, trébol, piedritas, sol, hojarasca, pasto alto, flores) para
        romper la repetición. Usa su propio azar: no mueve nada más del mapa."""
        azar = random.Random(zlib.crc32(self.nombre.encode()))
        variantes = (0, 1, 2, 3, 4, 4, 5, 6, 6, 6, 7)
        for celda in sorted(self.suelo):
            if self.suelo[celda] in ((0, 0), (1, 0), (2, 0)) and azar.random() < proporcion:
                self.suelo[celda] = (azar.choice(variantes), 9)

    def escena(self):
        e = Escena(self.clase, "Node2D", y_sort_enabled=True)
        ts_finca = e.recurso("TileSet", TILESET_FINCA)
        ts_mundo = e.recurso("TileSet", TILESET_MUNDO)

        def capa(nombre, celdas, tileset, ordenada):
            props = {"y_sort_enabled": True} if ordenada else {"z_index": -1}
            props["tile_map_data"] = datos_tiles({k: (0,) + v for k, v in celdas.items()})
            props["tile_set"] = tileset
            e.nodo(nombre, "TileMapLayer", **props)

        capa("Suelo", self.suelo, ts_finca, False)
        capa("Calles", self.calles, ts_mundo, False)
        capa("Objetos", self.objetos, ts_finca, True)
        capa("ObjetosMundo", self.objetos_mundo, ts_mundo, True)

        grupos = []
        for grupo, *_ in self.instancias:
            if grupo not in grupos:
                grupos.append(grupo)
        for grupo in grupos:
            e.nodo(grupo, "Node2D", y_sort_enabled=True)
        for grupo, nombre, objeto, px, py, props in self.instancias:
            escena = e.recurso("PackedScene", CATALOGO[objeto]["ruta"])
            e.nodo(nombre, None, padre=grupo, instancia=escena, position=(float(px), float(py)), **props)

        e.nodo("Llegadas", "Node2D")
        for nombre, (px, py) in self.llegadas.items():
            e.nodo(nombre, "Marker2D", padre="Llegadas", position=(float(px), float(py)))

        if self.puntos:
            # Sitios donde los personajes se paran según su horario (docs/personajes/).
            e.nodo("Puntos", "Node2D")
            for nombre, (px, py) in self.puntos.items():
                e.nodo(nombre, "Marker2D", padre="Puntos", position=(float(px), float(py)))

        if self.salidas:
            e.nodo("Salidas", "Node2D")
            puerta = e.recurso("PackedScene", "res://scenes/world/puerta.tscn")
            for nombre, x, y, w, h, destino, llegada, extra in self.salidas:
                e.nodo(nombre, None, padre="Salidas", instancia=puerta,
                       position=(x + w / 2, y + h / 2), mapa_destino=destino, punto_llegada=llegada, **extra)
                e.nodo("CollisionShape2D", None, padre=f"Salidas/{nombre}", indice=0, shape=e.rect(w, h))

        # El suelo vivo (agua que brilla, maleza y pasto alto que se mecen) va al
        # final de los recursos para no cambiar los números de los que ya había.
        if not self.interior:
            vivo = e.recurso("Material", f"{VIDA}suelo_vivo.tres")
            for nodo in e.nodos:
                if nodo[0] in ("Suelo", "Objetos") and nodo[2] == ".":
                    nodo[5]["material"] = vivo
        ancho, alto = self.ancho * T, self.alto * T
        e.nodo("Limites", "StaticBody2D")
        bordes = (((-8, alto / 2), (16, alto + 32)), ((ancho + 8, alto / 2), (16, alto + 32)),
                  ((ancho / 2, -8), (ancho + 32, 16)), ((ancho / 2, alto + 8), (ancho + 32, 16)))
        for i, ((x, y), (w, h)) in enumerate(bordes):
            e.nodo(f"Borde{i}", "CollisionShape2D", padre="Limites", position=(float(x), float(y)), shape=e.rect(w, h))
        return e

    def guardar(self):
        carpeta = MUNDO / "interiores" if self.interior else MUNDO
        self.escena().guardar(carpeta / f"{self.nombre}.tscn")


def ruta_mapa(nombre):
    return f"res://scenes/world/{nombre}.tscn"


# ---------------------------------------------------------------- vereda
def vereda():
    m = Mapa("vereda", "Vereda", 64, 40, 101)
    # Cascadas, quebrada y caminos
    m.poner("Decorado", "cascadas", 32, 8)
    m.linea(m.agua, 31, 8, 31, 12, 2)
    m.linea(m.agua, 31, 12, 63, 12, 2)
    m.linea(m.camino, 0, 23, 40, 23, 2)        # camino real: de la finca hacia el pueblo
    m.linea(m.camino, 39, 23, 39, 39, 2)
    m.linea(m.camino, 41, 24, 63, 24)          # ramal hacia Lucía, Ruperta y el cerro
    m.linea(m.camino, 27, 9, 27, 22)           # subida a las cascadas
    m.linea(m.camino, 8, 12, 26, 12)           # hacia la cueva
    m.linea(m.camino, 18, 0, 18, 11)           # sendero de la quebrada: sube al nacimiento
    m.linea(m.camino, 5, 25, 5, 35)            # bajada a la casa de Mateo
    m.linea(m.camino, 5, 35, 18, 35)
    m.linea(m.camino, 50, 25, 50, 35)
    m.linea(m.camino, 50, 35, 61, 35)

    # Casas
    m.edificio("casa_comunal", 12, 21, "SalidaCasaComunal")
    m.linea(m.camino, 12, 21, 12, 22)
    m.poner("Decorado", "tablero_junta", 17, 22.6)
    m.edificio("casa_efrain", 22, 21)
    m.linea(m.camino, 22, 21, 22, 22)
    m.edificio("casa_lucia", 47, 21, "SalidaCasaLucia")
    m.linea(m.camino, 47, 21, 47, 23)
    for i, x in enumerate((52.5, 54, 55.5, 57)):
        m.poner("Decorado", "colmena", x, 20.5 + (i % 2) * 0.4)
    for x in range(51, 59):
        for y in (21, 22):
            m.suelo[(x, y)] = (3 + (x + y) % 2, 0)
            m.ocupado.add((x, y))
    m.edificio("casa_ruperta", 55, 34)
    m.linea(m.camino, 55, 34, 55, 34)
    m.edificio("quesera_ruperta", 60.5, 34)
    m.linea(m.camino, 60, 34, 60, 34)
    m.edificio("casa_mateo", 10, 34)
    m.linea(m.camino, 10, 34, 10, 34)
    # Lote vacío para la porqueriza de Mateo
    m.cerca_rect(14, 28, 21, 33, huecos={(17, 33), (18, 33)})
    m.linea(m.camino, 17, 34, 18, 34)
    m.area(set(), 15, 29, 20, 32)
    m.poner("Decorado", "letrero", 22.5, 34.8, "LetreroLote")
    m.aviso(19.5, 33.6, "Lote de la familia de Mateo")

    # Cueva y caminos cerrados
    m.poner("Decorado", "boca_cueva", 8, 11.2)
    m.aviso(11, 12.6, "Cueva de los Guácharos")
    m.poner("Decorado", "letrero", 19.6, 6.2, "LetreroSendero")
    m.aviso(20, 7.2, "Sendero de la quebrada: sube al nacimiento")
    for y in (23, 24, 25):
        m.objetos_mundo[(63, y)] = (3, 2)
        m.ocupado.add((63, y))
    m.poner("Decorado", "letrero", 61.5, 23.6, "LetreroCerro")
    m.aviso(62, 24.5, "Camino al cerro de la antena. Todavía no hay paso")

    # Bancas junto al pozo de las cascadas
    m.poner("Decorado", "banca", 24.5, 10.4)

    # Parada de la chiva en la vereda, junto a la casa comunal
    m.poner("Decorado", "banca", 3, 22.4, "BancaParada")
    m.poner("Decorado", "letrero", 5.2, 22.5, "LetreroParada")
    m.aviso(4, 23.2, "Parada de la chiva. Yeison pasa en la mañana")
    m.poner("Decorado", "farol", 6.4, 22.6)
    m.poner("Decorado", "farol", 49.5, 22.4)

    # Potrero de Don Efraín en la loma, detrás de su casa
    m.cerca_rect(20, 5, 26, 10, huecos={(23, 10)})
    m.area(set(), 21, 6, 25, 9)
    m.linea(m.camino, 23, 11, 23, 11)
    m.aviso(23, 11.6, "Potrero de Don Efraín")

    # Bichos
    m.poner("Fauna", "abejas", 55, 20)
    m.poner("Fauna", "mariposas_amarillas", 54, 22)
    m.poner("Fauna", "mariposas_azules", 24, 9)
    m.poner("Fauna", "mariposas_blancas", 32, 31)
    m.poner("Fauna", "mariposas_amarillas", 12, 27)

    m.punto("parada_vereda", 3, 23.3)
    m.punto("tablero_junta", 17, 23.4)
    m.punto("cascadas_pozo", 26.2, 10.9)
    m.punto("colmenas", 54.5, 22.2)
    m.punto("loma_efrain", 23, 8)
    m.punto("cerro_antena", 61.5, 24.5)
    m.punto("casa_mateo_puerta", 10.5, 35.4)

    # Plantas que se cosechan
    for x, y in ((8, 26), (9, 26), (30, 26), (31, 26), (14, 13.5), (15, 13.5)):
        m.poner("Plantas", "arbusto_mora", x + 0.5, y + 0.9)
    for x, y in ((44, 22), (45, 22), (44, 26), (45, 26), (58, 26)):
        m.poner("Plantas", "arbusto_uchuva", x + 0.5, y + 0.9)
    for x, y in ((34, 27), (43, 29), (24, 37)):
        m.poner("Plantas", "arbol_guayabo", x + 0.5, y + 0.9)
    for x, y in ((47, 27.5), (46, 32.5), (44, 36)):
        m.poner("Plantas", "arbol_tomate_arbol", x + 0.5, y + 0.9)
    silvestres = ((20, 27, "guascas"), (24, 31, "hierbabuena"), (31, 30, "guascas"), (34, 35, "hierbabuena"),
                  (28, 37, "guascas"), (14, 25.6, "hierbabuena"), (43, 32, "guascas"), (36, 19, "hierbabuena"),
                  (29, 16, "guascas"), (3, 30, "hierbabuena"))
    for x, y, tipo in silvestres:
        m.poner("Plantas", f"silvestre_{tipo}", x + 0.5, y + 0.9)

    # Bosque alrededor
    m.arboles((0, 0, 63, 4), 0.55)
    m.arboles((0, 0, 1, 39), 0.5)
    m.arboles((33, 5, 63, 11), 0.45)
    m.arboles((0, 36, 63, 39), 0.5)
    m.arboles((0, 0, 63, 39), 0.06)
    m.rocas_y_flores(14, 40)

    m.llegadas["DesdeFinca"] = (2 * T, 24 * T)
    m.llegadas["DesdePueblo"] = (40 * T, 37 * T)
    m.llegadas["DesdeNacimiento"] = (18 * T + 8, 2 * T)
    m.llegadas["DesdeCueva"] = (8 * T, 13 * T + 4)
    m.salida("HaciaNacimiento", 17, 0, 3, 0.5, ruta_mapa("nacimiento"), "DesdeVereda")
    m.salida("HaciaCueva", 6.5, 11.2, 3, 0.5, ruta_mapa("cueva"), "DesdeVereda")
    m.salida("HaciaFinca", 0, 22, 0.5, 3, "res://scenes/world/finca.tscn", "DesdeVereda")
    m.salida("HaciaPueblo", 38.5, 39.5, 3, 0.5, ruta_mapa("pueblo"), "DesdeVereda")
    return m


# ---------------------------------------------------------------- pueblo
def pueblo():
    m = Mapa("pueblo", "Pueblo", 64, 44, 202)
    # Río por el borde este con el puente de piedra
    m.linea(m.agua, 58, 0, 58, 43, 3)
    for x in range(58, 61):
        m.calles[(x, 25)] = (0, 4)
        m.calles[(x, 26)] = (1, 4)
        m.calles[(x, 27)] = (1, 4)
        m.calles[(x, 28)] = (2, 4)
        m.agua.discard((x, 26))
        m.agua.discard((x, 27))
    m.linea(m.camino, 62, 0, 62, 27)           # orilla este: río arriba
    m.linea(m.camino, 61, 26, 62, 27)

    # Calles empedradas
    m.linea(m.camino, 12, 0, 12, 5, 2)          # llega el camino real de la vereda
    m.linea(m.empedrado, 12, 6, 12, 43, 2)      # calle principal
    m.linea(m.empedrado, 2, 15, 57, 15, 2)      # calle de la iglesia
    m.linea(m.empedrado, 2, 6, 11, 7)           # parada de la chiva
    m.linea(m.empedrado, 14, 26, 57, 26, 2)     # calle del puente
    m.linea(m.empedrado, 14, 32, 57, 32)        # calle de abajo de la plaza
    m.linea(m.empedrado, 14, 42, 57, 42, 2)     # calle de la escuela
    m.linea(m.empedrado, 2, 24, 11, 25)         # entrada a la cancha de tejo
    m.linea(m.empedrado, 56, 15, 56, 43, 2)     # calle de la orilla
    m.area(m.losas, 22, 17, 43, 31)             # plaza de losas

    # Plaza
    m.poner("Decorado", "ceiba", 33, 25)
    for x, y in ((22.5, 17.8), (43.5, 17.8), (22.5, 31.6), (43.5, 31.6)):
        m.poner("Decorado", "farol", x, y)
    m.poner("Decorado", "banca", 28, 24.4)
    m.poner("Decorado", "banca", 38, 24.4)
    m.poner("Decorado", "banca", 33, 28.6)
    for x, toldo in ((25.5, "toldo_rojo"), (29, "toldo_verde"), (40.5, "toldo_azul")):
        m.poner("Decorado", toldo, x, 30.6)
    m.aviso(29, 31.2, "Los domingos hay mercado campesino en la plaza")
    m.punto("plaza_banca_ceiba", 28, 25)
    m.punto("plaza_ceiba", 33, 26)
    m.punto("mercado_pan", 25.5, 31.3)
    m.punto("mercado_miel", 29, 31.3)
    m.punto("mercado_trucha", 40.5, 31.3)
    m.punto("tienda_aurelio_puerta_atras", 18, 16.5)
    m.punto("parada_chiva", 10.5, 7.5)
    m.punto("cancha_tejo_lanzamiento", 6.5, 37)
    m.poner("Fauna", "mariposas_amarillas", 46, 6)
    m.poner("Fauna", "mariposas_blancas", 8, 20)
    m.poner("Fauna", "mariposas_azules", 50, 30)

    # Alrededor de la plaza
    m.edificio("casa_balcon_1", 19, 15)
    m.edificio("casa_balcon_2", 25, 15)
    m.edificio("iglesia", 33, 15, "SalidaIglesia")
    m.edificio("casa_ines", 42, 15, "SalidaCasaInes")
    m.edificio("tienda_aurelio", 18, 26, "SalidaTiendaAurelio")
    m.edificio("panaderia_mogolla", 49, 26, "SalidaPanaderiaMogolla")

    # Abajo de la plaza
    m.edificio("escuela", 20, 42)
    m.edificio("casa_marleny", 28.5, 42)
    m.edificio("cooperativa", 36, 42)
    m.edificio("puesto_salud", 46, 42, "SalidaPuestoSalud")
    m.edificio("casa_balcon_3", 53, 42)

    # Parada de la chiva, Yeison y cancha de tejo
    m.poner("Decorado", "chiva", 6.5, 7.6)
    m.aviso(6.5, 8.4, "La chiva de Yeison sale para la vereda en la mañana")
    m.edificio("casa_yeison", 6, 15)
    m.edificio("tienda_tejo", 6.5, 24)
    m.area(m.calles, 2, 26, 10, 40, (7, 2))
    m.poner("Decorado", "bocin_tejo", 6.5, 28.6, "BocinNorte")
    m.poner("Decorado", "bocin_tejo", 6.5, 40.2, "BocinSur")
    m.poner("Decorado", "banca", 9.6, 33.4)

    # Huertos de durazno en la loma
    for fila, y in enumerate((4.9, 8.4, 11.9)):
        for x in (47.5, 50.5, 53.5):
            m.poner("Plantas", "arbol_durazno", x + (0.7 if fila % 2 else 0), y)
    m.aviso(46, 13.4, "Huertos de durazno de Pueblo Chitaga")
    for x, y in ((1, 18), (2, 18), (1, 41), (2, 41)):
        m.poner("Plantas", "arbusto_mora", x + 0.5, y + 0.9)
    for x, y in ((45, 4), (45, 6)):
        m.poner("Plantas", "arbusto_uchuva", x + 0.5, y + 0.9)

    m.arboles((14, 0, 46, 2), 0.5)
    m.arboles((0, 0, 11, 2), 0.45)
    m.arboles((0, 17, 1, 43), 0.4)
    m.arboles((44, 0, 57, 12), 0.15)
    m.rocas_y_flores(6, 60)

    m.llegadas["DesdeVereda"] = (12.5 * T + 8, 2 * T)
    m.llegadas["DesdeRio"] = (62 * T + 8, 2 * T)
    m.salida("HaciaVereda", 11.5, 0, 3, 0.5, ruta_mapa("vereda"), "DesdePueblo")
    m.salida("HaciaRio", 61, 0, 3, 0.5, ruta_mapa("rio"), "DesdePueblo")
    return m


# ---------------------------------------------------------------- río
def rio():
    m = Mapa("rio", "Rio", 48, 32, 303)
    orilla = {}
    for y in range(32):
        x0 = 18 + round(2 * math.sin(y / 5.0))
        ancho = 6 + (1 if y % 9 < 3 else 0)
        m.linea(m.agua, x0, y, x0 + ancho - 1, y)
        orilla[y] = x0 + ancho
        for x in (x0 + ancho, x0 + ancho + 1):
            m.calles[(x, y)] = (5, 2)
            m.ocupado.add((x, y))
        if y % 4 == 1:
            m.objetos_mundo[(x0 + 1 + (y * 7) % (ancho - 2), y)] = (4, 2)
    m.linea(m.camino, 33, 13, 33, 31)
    m.linea(m.camino, 33, 13, 37, 13)

    m.edificio("casa_julian", 37, 12, "SalidaCasaJulian")
    m.linea(m.camino, 37, 12, 37, 12)
    m.poner("Decorado", "redes", 42, 12.6)
    m.poner("Decorado", "canoa", orilla[9] + 1.5, 9.6)
    for y in (6, 17, 26):
        m.poner("Pesca", "punto_pesca", orilla[y] - 0.5, y + 0.5, f"PozoTrucha{y}")
    for y in (21, 23.5):
        m.poner("Decorado", "piedra_lavar", orilla[int(y)] + 1.2, y + 0.6)
    m.aviso(orilla[22] + 3.5, 22.6, "Piedras de lavar. Los domingos las señoras lavan aquí")
    m.punto("pozos_trucha_orilla", orilla[17] + 1.5, 17.6)
    m.punto("piedras_lavar", orilla[22] + 2.6, 22.6)
    m.punto("casa_julian_puerta", 37.5, 13.6)
    m.poner("Fauna", "mariposas_azules", 40, 20)
    m.poner("Fauna", "mariposas_amarillas", 36, 27)
    for y in (3, 14, 28, 30):
        m.poner("Plantas", "silvestre_berros", orilla[y] + 0.5, y + 0.9)
    for x, y in ((44, 19), (45, 23), (41, 27), (43, 8)):
        m.poner("Plantas", "arbusto_mora", x + 0.5, y + 0.9)

    m.arboles((0, 0, 14, 31), 0.55)
    m.arboles((27, 0, 47, 5), 0.5)
    m.arboles((44, 0, 47, 31), 0.5)
    m.arboles((27, 0, 47, 31), 0.07)
    m.rocas_y_flores(10, 20)

    m.llegadas["DesdePueblo"] = (33 * T + 8, 29 * T)
    m.salida("HaciaPueblo", 32, 31.5, 3, 0.5, ruta_mapa("pueblo"), "DesdeRio")
    return m


# ---------------------------------------------------------------- zonas altas
# Siguen el mapa de 9 zonas de docs/historia.md:
#   Páramo ── Nacimiento ── Bosque de niebla
#                 │                │ (puente colgante)
#   Cueva ──── Vereda ───────── Finca
PAJONAL, MUSGO, PISO_CUEVA, ROCA_CUEVA = (2, 5), (3, 5), (1, 5), (0, 5)
COLGANTE_NORTE, COLGANTE_TABLON, COLGANTE_SUR = (4, 5), (5, 5), (6, 5)


def nieblas(m, cantidad, zona):
    x0, y0, x1, y1 = zona
    for i in range(cantidad):
        m.poner("Niebla", "niebla", m.azar.uniform(x0, x1), m.azar.uniform(y0, y1), f"Niebla{i + 1}")


def nacimiento():
    m = Mapa("nacimiento", "Nacimiento", 48, 36, 404)
    # El ojo de agua y la quebrada que baja hacia la vereda
    m.poner("Decorado", "ojo_de_agua", 24, 11)
    for y in range(11, 36):
        x = 26 + round(2 * math.sin(y / 4.0)) + (y - 11) // 4
        m.linea(m.agua, x, y, x + 1, y)
    # Caminos: subida desde la vereda, al páramo (oeste) y al bosque (este)
    m.linea(m.camino, 18, 14, 18, 35)
    m.linea(m.camino, 0, 8, 18, 8)
    m.linea(m.camino, 18, 8, 18, 14)
    m.linea(m.camino, 18, 14, 22, 14)
    m.linea(m.camino, 19, 20, 47, 20)
    # Vado de piedras para cruzar la quebrada
    for x in range(19, 48):
        if (x, 20) in m.agua:
            m.agua.discard((x, 20))
            m.camino.discard((x, 20))
            m.calles[(x, 20)] = (5, 2)
    for y in range(4, 34):
        for x in range(8, 40):
            if m.azar.random() < 0.25 and (x, y) not in m.agua and (x, y) not in m.camino and (x, y) not in m.calles:
                m.calles[(x, y)] = MUSGO
    # El vivero de árboles nativos y el monte talado que hay que recuperar
    m.poner("Decorado", "vivero", 12, 22)
    m.aviso(12, 23.4, "Vivero de árboles nativos de la Junta")
    m.aviso(38, 28, "Aquí talaron el monte. Sin árboles, el agua del nacimiento se va secando")
    m.aviso(24, 13.2, "El nacimiento de la quebrada. De aquí sale el agua de Los Chorros")
    for x, y in ((8, 16), (10, 27), (22, 28), (14, 31), (5, 12), (40, 10), (42, 14)):
        m.poner("Plantas", "helecho", x + 0.5, y + 0.9)
    for x, y in ((21, 16), (24, 27)):
        m.poner("Plantas", "silvestre_berros", x + 0.5, y + 0.9)
    m.poner("Fauna", "mariposas_azules", 22, 16)
    for x, y in ((6, 20), (11, 33), (38, 6), (44, 8)):
        if (x, y) not in m.ocupado:
            m.poner("Arboles", "arbol_niebla", x + 0.5, y + 0.85)
            m.ocupado.update({(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-3, -2, -1, 0)})
    m.arboles((0, 0, 47, 5), 0.5, tipos=(1, 1, 0))
    m.arboles((0, 0, 7, 35), 0.45, tipos=(1, 1, 0))
    m.arboles((40, 22, 47, 35), 0.35, tipos=(1, 2))
    m.arboles((8, 6, 30, 34), 0.05)
    m.rocas_y_flores(18, 24)

    m.llegadas["DesdeVereda"] = (18 * T + 8, 33 * T)
    m.llegadas["DesdeParamo"] = (2 * T, 9 * T)
    m.llegadas["DesdeBosque"] = (45 * T, 21 * T)
    m.salida("HaciaVereda", 17, 35.5, 3, 0.5, ruta_mapa("vereda"), "DesdeNacimiento")
    # Las zonas altas se abren con los proyectos de la Junta (docs/diseno/encargos_y_junta.md).
    m.salida("HaciaParamo", 0, 7, 0.5, 3, ruta_mapa("paramo"), "DesdeNacimiento", **CERRADA_PARAMO)
    m.salida("HaciaBosque", 47.5, 19, 0.5, 3, ruta_mapa("bosque_niebla"), "DesdeNacimiento", **CERRADA_BOSQUE)
    return m


def paramo():
    m = Mapa("paramo", "Paramo", 56, 36, 505)
    # La laguna del páramo
    for y in range(6, 22):
        for x in range(8, 34):
            if ((x - 20) / 11.5) ** 2 + ((y - 13) / 6.5) ** 2 <= 1:
                m.agua.add((x, y))
                m.ocupado.add((x, y))
    # Sendero entre los frailejones
    m.linea(m.camino, 30, 26, 55, 26)
    m.linea(m.camino, 30, 22, 30, 26)
    m.linea(m.camino, 22, 22, 30, 22)
    for y in range(36):
        for x in range(56):
            if (x, y) not in m.agua and (x, y) not in m.camino:
                m.calles[(x, y)] = PAJONAL
    m.aviso(24, 23.4, "Laguna del páramo. Dicen que hay que llegar antes del amanecer")
    m.aviso(50, 25, "Páramo de los Frailejones. Aquí nace el agua: no se cultiva, se cuida")
    libres = [(x, y) for y in range(2, 35) for x in range(1, 55)]
    m.azar.shuffle(libres)
    puestos = 0
    for x, y in libres:
        if puestos >= 90:
            break
        if {(x, y), (x, y - 1), (x + 1, y), (x - 1, y)} & m.ocupado:
            continue
        m.poner("Frailejones", m.azar.choice(("frailejon", "frailejon_2")), x + 0.5, y + 0.9)
        m.ocupado.update({(x, y), (x, y - 1)})
        puestos += 1
    nieblas(m, 8, (0, 0, 56, 36))

    m.llegadas["DesdeNacimiento"] = (53 * T, 27 * T)
    m.salida("HaciaNacimiento", 55.5, 25, 0.5, 3, ruta_mapa("nacimiento"), "DesdeParamo")
    return m


def bosque_niebla():
    m = Mapa("bosque_niebla", "BosqueNiebla", 48, 40, 606)
    # Quebrada honda que se cruza por el puente colgante
    for y in range(40):
        x = 21 + round(1.5 * math.sin(y / 6.0))
        for dx in range(3):
            m.agua.add((x + dx, y))
            m.ocupado.add((x + dx, y))
    # Caminos: llega de la finca (sur), cruza el puente y sigue al nacimiento (oeste)
    m.linea(m.camino, 30, 26, 30, 39)
    m.linea(m.camino, 8, 26, 30, 26)
    m.linea(m.camino, 8, 10, 8, 26)
    m.linea(m.camino, 0, 10, 8, 10)
    puente = sorted(x for x in range(15, 28) if (x, 26) in m.agua)
    for x in puente:
        for y in (25, 26, 27):
            m.agua.discard((x, y))
        m.camino.discard((x, 26))
        m.calles[(x, 25)] = COLGANTE_NORTE
        m.calles[(x, 26)] = COLGANTE_TABLON
        m.calles[(x, 27)] = COLGANTE_SUR
        m.objetos_mundo[(x, 25)] = COLGANTE_NORTE
        m.objetos_mundo[(x, 27)] = COLGANTE_SUR
    for y in range(40):
        for x in range(48):
            if m.azar.random() < 0.45 and (x, y) not in m.agua and (x, y) not in m.camino and (x, y) not in m.calles:
                m.calles[(x, y)] = MUSGO
    m.aviso(27.5, 27.8, "Puente colgante sobre la quebrada")
    m.aviso(8, 11.6, "Bosque de niebla: aves, orquídeas y leña")
    for x, y in ((5, 30), (12, 20), (14, 33), (35, 12), (40, 30), (28, 8), (4, 18), (36, 20), (44, 22), (12, 6)):
        m.poner("Plantas", "helecho", x + 0.5, y + 0.9)
    m.poner("Fauna", "mariposas_azules", 12, 24)
    m.poner("Fauna", "mariposas_blancas", 36, 32)
    for zona, densidad in (((0, 0, 47, 8), 0.45), ((0, 0, 6, 39), 0.4), ((32, 0, 47, 39), 0.25),
                           ((10, 11, 19, 24), 0.3), ((0, 29, 20, 39), 0.3)):
        x0, y0, x1, y1 = zona
        celdas = [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]
        m.azar.shuffle(celdas)
        for x, y in celdas:
            if m.azar.random() > densidad:
                continue
            huella = {(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-3, -2, -1, 0)}
            if huella & m.ocupado:
                continue
            m.poner("Arboles", m.azar.choice(("arbol_niebla", "arbol_niebla_2")), x + 0.5, y + 0.85)
            m.ocupado.update(huella)
    m.rocas_y_flores(10, 10)
    nieblas(m, 10, (0, 0, 48, 40))

    m.llegadas["DesdeFinca"] = (30 * T + 8, 37 * T)
    m.llegadas["DesdeNacimiento"] = (2 * T, 11 * T)
    m.salida("HaciaFinca", 29, 39.5, 3, 0.5, "res://scenes/world/finca.tscn", "DesdeBosque")
    m.salida("HaciaNacimiento", 0, 9, 0.5, 3, ruta_mapa("nacimiento"), "DesdeBosque")
    return m


def cueva():
    m = Mapa("cueva", "Cueva", 40, 26, 707)
    for y in range(26):
        for x in range(40):
            m.calles[(x, y)] = PISO_CUEVA
    # Paredes de roca: el borde y algunas salientes
    for y in range(26):
        for x in range(40):
            borde = x < 2 or x > 37 or y < 3 or y > 23
            saliente = ((x - 14) / 3) ** 2 + ((y - 10) / 4) ** 2 < 1 or ((x - 28) / 4) ** 2 + ((y - 17) / 3) ** 2 < 1
            if (borde or saliente) and not (y > 22 and 5 <= x <= 7):
                m.objetos_mundo[(x, y)] = ROCA_CUEVA
                m.ocupado.add((x, y))
    m.poner("Decorado", "salida_cueva", 6.5, 26)
    for x, y in ((10, 6), (20, 5), (33, 6), (24, 12), (9, 18), (35, 21), (20, 20), (31, 10)):
        if (x, y) not in m.ocupado:
            m.poner("Decorado", "estalagmita", x + 0.5, y + 0.9)
    m.poner("Fauna", "guacharos", 22, 8)
    m.poner("Fauna", "guacharos", 32, 14)
    m.aviso(6.5, 19, "Cueva de los Guácharos. Más adentro hay minerales, pero hace falta luz")
    m.aviso(34, 9, "Se oyen los guácharos. Salen de noche a buscar frutas")

    m.llegadas["DesdeVereda"] = (6 * T + 8, 21 * T)
    m.salida("HaciaVereda", 5, 25.5, 3, 0.5, ruta_mapa("vereda"), "DesdeCueva")
    return m


# ---------------------------------------------------------------- interiores
PAREDES = {
    "amarilla": ((4, 3), (5, 3)), "blanca": ((2, 3), (3, 3)), "azul": ((0, 3), (1, 3)), "madera": None,
}


def interior(nombre, clase, ancho, alto, puerta, piso, pared, mapa, salida):
    m = Mapa(nombre, clase, ancho, alto, 400 + ancho)
    m.interior = True
    for y in range(alto):
        for x in range(ancho):
            m.suelo[(x, y)] = (4, 1)
            if piso and 1 <= x < ancho - 1 and 2 <= y < alto - 1:
                m.calles[(x, y)] = piso
    m.suelo[(puerta, alto - 1)] = (1, 6)
    for x in range(ancho):
        if PAREDES[pared]:
            alta, baja = PAREDES[pared]
            if 0 < x < ancho - 1:
                m.objetos_mundo[(x, 0)] = alta
                m.objetos_mundo[(x, 1)] = baja
        else:
            if 0 < x < ancho - 1:
                m.objetos[(x, 0)] = (5, 1)
                m.objetos[(x, 1)] = (6, 1)
        if x != puerta:
            m.objetos[(x, alto - 1)] = (0, 6)
    for y in range(alto - 1):
        m.objetos[(0, y)] = (0, 6)
        m.objetos[(ancho - 1, y)] = (0, 6)
    cx = puerta * T + 8
    m.llegadas["Entrada"] = (cx, (alto - 2) * T)
    m.instancias.append(("Salidas", "PuertaSalida", "puerta_salida", cx, alto * T - 6,
                         {"mapa_destino": ruta_mapa(mapa), "punto_llegada": salida}))
    return m


def interiores():
    CATALOGO["puerta_salida"] = dict(textura=None, ruta="res://scenes/world/puerta.tscn")
    lista = []

    m = interior("tienda_aurelio", "TiendaAurelio", 16, 10, 8, (1, 2), "amarilla", "pueblo", "SalidaTiendaAurelio")
    for x in (3, 6.5, 13):
        m.poner("Muebles", "estante_tienda", x, 5)
    m.poner("Muebles", "mostrador", 10, 7.4)
    m.punto("tienda_aurelio_mostrador", 10, 5.75)
    m.aviso(10, 8.2, "Don Aurelio atiende de 7:00 a 19:00. Háblele para comprar y vender")
    m.poner("Muebles", "matera_decorado", 1.6, 8.6)
    # El tablero de encargos de los vecinos, de pie junto a la pared de la derecha.
    m.poner("Muebles", "tablero", 222 / T, 140 / T, tipo=Nombre("encargos"))
    lista.append(m)

    m = interior("panaderia_mogolla", "PanaderiaMogolla", 14, 10, 7, (2, 2), "blanca", "pueblo",
                 "SalidaPanaderiaMogolla")
    m.poner("Muebles", "horno_barro", 3, 5.2)
    m.poner("Muebles", "vitrina_pan", 10, 5)
    m.poner("Muebles", "mesa_decorado", 4, 8)
    m.poner("Muebles", "silla", 2.2, 8.2)
    m.poner("Muebles", "silla", 5.8, 8.2)
    m.aviso(10, 6, "Pan de La Mogolla: almojábanas, mogollas y pan de yuca")
    m.punto("panaderia_mogolla_mostrador", 10, 3.3)
    m.punto("panaderia_mogolla_mesa", 7.2, 8.0)
    m.poner("Muebles", "matera_decorado", 12.4, 8.6)
    lista.append(m)

    m = interior("casa_comunal", "CasaComunal", 18, 11, 9, (6, 3), "blanca", "vereda", "SalidaCasaComunal")
    m.poner("Muebles", "tablero_corcho", 9, 2)
    m.poner("Muebles", "mesa_larga", 9, 6.2)
    for x in (6.5, 9, 11.5):
        m.poner("Muebles", "silla", x, 4.6)
    for fila in (8.2, 9.6):
        for x in (3, 5, 13, 15):
            m.poner("Muebles", "silla", x, fila)
    m.aviso(9, 3, "Tablero de los convites de la Junta")
    m.poner("Muebles", "matera_decorado", 1.6, 9.6)
    m.poner("Muebles", "matera_decorado", 16.4, 9.6)
    m.poner("Muebles", "radio_cabina", 15, 3.6)
    m.aviso(15, 4.4, "Radio comunitaria Los Chorros")
    m.poner("Muebles", "equipos_antena", 3, 3.6)
    # La radio que suena va sobre la cabina, sin su dibujo: la cabina ya tiene el suyo.
    m.poner("Muebles", "radio", 15, 59 / T, mostrar_sprite=False)
    # El tablero de la Junta que se lee con E va sobre el corcho de la pared, sin su dibujo.
    m.poner("Muebles", "tablero", 9, 46 / T, tipo=Nombre("junta"), mostrar_sprite=False)
    m.punto("casa_comunal_radio", 15, 4.6)
    m.punto("casa_comunal_equipos", 3, 4.6)
    lista.append(m)

    m = interior("casa_ines", "CasaInes", 12, 9, 6, (1, 2), "azul", "pueblo", "SalidaCasaInes")
    m.poner("Muebles", "cuadro_virgen", 6, 1.7)
    m.poner("Muebles", "cama_decorado", 2, 4.2)
    m.poner("Muebles", "estufa_lena", 9.5, 4)
    m.poner("Muebles", "mesa_decorado", 6, 6)
    m.poner("Muebles", "matera_decorado", 1.6, 7.6)
    m.poner("Muebles", "matera_decorado", 10.4, 7.6)
    lista.append(m)

    m = interior("casa_lucia", "CasaLucia", 12, 9, 6, None, "amarilla", "vereda", "SalidaCasaLucia")
    m.poner("Muebles", "estante_miel", 8.5, 4.5)
    m.poner("Muebles", "cama_decorado", 2, 4.2)
    m.poner("Muebles", "mesa_decorado", 5, 6.4)
    m.poner("Muebles", "matera_decorado", 10.4, 7.6)
    m.aviso(8.5, 5.2, "Miel del apiario de Lucía")
    lista.append(m)

    m = interior("iglesia", "Iglesia", 14, 12, 7, (0, 2), "blanca", "pueblo", "SalidaIglesia")
    m.poner("Muebles", "cuadro_virgen", 7, 1.7)
    m.poner("Muebles", "mesa_larga", 7, 4)
    for y in (6.5, 8, 9.5):
        for x in (3.5, 10.5):
            m.poner("Muebles", "banca", x, y)
    m.poner("Muebles", "matera_decorado", 1.6, 3.6)
    m.poner("Muebles", "matera_decorado", 12.4, 3.6)
    m.punto("iglesia_banca", 3.5, 6.8)
    lista.append(m)

    m = interior("puesto_salud", "PuestoSalud", 14, 10, 7, (0, 2), "blanca", "pueblo", "SalidaPuestoSalud")
    m.poner("Muebles", "camilla", 4, 5)
    m.poner("Muebles", "estante_remedios", 10.5, 4.8)
    m.poner("Muebles", "mesa_decorado", 9.5, 7.5)
    m.poner("Muebles", "silla", 11.2, 7.6)
    m.poner("Muebles", "matera_decorado", 1.6, 8.6)
    m.aviso(4, 6, "Camilla para revisar animales pequeños")
    m.punto("puesto_salud_mesa", 9.5, 8.3)
    lista.append(m)

    m = interior("casa_julian", "CasaJulian", 10, 8, 5, (6, 3), "madera", "rio", "SalidaCasaJulian")
    m.poner("Muebles", "redes", 7.5, 4)
    m.poner("Muebles", "cama_decorado", 2, 4.2)
    m.poner("Muebles", "estufa_lena", 4.8, 3.8)
    m.poner("Muebles", "matera_decorado", 8.4, 6.6)
    lista.append(m)
    return lista


# ---------------------------------------------------------------- vista previa
def vista_previa(m, salida):
    atlas_finca = Image.open(RAIZ / "assets/tiles/temporal/finca_temporal.png").convert("RGBA")
    atlas_mundo = Image.open(RAIZ / "assets/tiles/temporal/mundo_temporal.png").convert("RGBA")
    img = Image.new("RGBA", (m.ancho * T, m.alto * T), (0, 0, 0, 255))

    def pintar(celdas, atlas):
        for (x, y), (ax, ay) in celdas.items():
            img.alpha_composite(atlas.crop((ax * T, ay * T, ax * T + T, ay * T + T)), (x * T, y * T))

    pintar(m.suelo, atlas_finca)
    pintar(m.calles, atlas_mundo)
    dibujos = []
    for (x, y), (ax, ay) in m.objetos.items():
        dibujos.append(((y + 1) * T, atlas_finca.crop((ax * T, ay * T, ax * T + T, ay * T + T)), (x * T, y * T)))
    for (x, y), (ax, ay) in m.objetos_mundo.items():
        dibujos.append(((y + 1) * T, atlas_mundo.crop((ax * T, ay * T, ax * T + T, ay * T + T)), (x * T, y * T)))
    arboles = {i: Image.open(RAIZ / f"assets/sprites/temporal/arbol_{t}.png").convert("RGBA")
               for i, t in enumerate(("guayacan", "verde", "naranjo"))}
    for grupo, nombre, objeto, px, py, props in m.instancias:
        datos = CATALOGO.get(objeto, {})
        if objeto == "arbol":
            sprite = arboles[props.get("tipo", 1)]
        elif datos.get("textura"):
            sprite = Image.open(datos["textura"]).convert("RGBA").crop((0, 0, datos["ancho"], datos["alto"]))
        else:
            continue
        if datos.get("centrado"):
            dibujos.append((py, sprite, (px - sprite.width // 2, py - sprite.height // 2)))
        else:
            dibujos.append((py, sprite, (px - sprite.width // 2, py - sprite.height)))
    for _, sprite, pos in sorted(dibujos, key=lambda d: d[0]):
        img.alpha_composite(sprite, pos)
    for nombre, (px, py) in m.llegadas.items():
        for d in range(-3, 4):
            img.putpixel((min(max(int(px) + d, 0), img.width - 1), min(max(int(py), 0), img.height - 1)), (255, 0, 255, 255))
    img.save(salida / f"{m.nombre}.png")


def main():
    crear_objetos()
    mapas = [vereda(), pueblo(), rio(), nacimiento(), paramo(), bosque_niebla(), cueva()] + interiores()
    for m in mapas:
        m.armar_suelo() if not m.interior else None
        m.guardar()
    if len(sys.argv) > 1:
        carpeta = Path(sys.argv[1])
        carpeta.mkdir(parents=True, exist_ok=True)
        for m in mapas:
            vista_previa(m, carpeta)
    print("Mapas generados:", ", ".join(m.nombre for m in mapas))


if __name__ == "__main__":
    main()
