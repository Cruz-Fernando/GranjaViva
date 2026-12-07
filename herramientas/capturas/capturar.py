#!/usr/bin/env python3
"""Capturas de los mapas sin abrir ventana.

Godot en --headless no dibuja, así que volcar_escena.gd carga el juego con el mapa
pedido y escribe en JSON cada sprite y cada casilla que se vería (textura, recorte,
posición, orden y color). Aquí se pegan esos recortes con Pillow en una imagen de
640x360 alrededor de Diana y se tiñe con el color de LuzDelDia, como lo haría el
CanvasModulate. Las partículas, los textos y el HUD no salen.

Uso (desde la raíz del repo):
    python3 herramientas/capturas/capturar.py antes      -> docs/arte/capturas/antes_*.png
    python3 herramientas/capturas/capturar.py despues    -> docs/arte/capturas/despues_*.png
"""

import json
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
JUEGO = RAIZ / "granja-viva"
SALIDA = RAIZ / "docs" / "arte" / "capturas"
ANCHO, ALTO = 640, 360

# nombre: (mapa, llegada, minuto del día)
LUGARES = {
    "finca": ("res://scenes/world/finca.tscn", "Inicio", 10 * 60),
    "finca_atardecer": ("res://scenes/world/finca.tscn", "Inicio", 17 * 60 + 40),
    "pueblo": ("res://scenes/world/pueblo.tscn", "DesdeVereda", 11 * 60),
    "bosque": ("res://scenes/world/bosque_niebla.tscn", "DesdeFinca", 14 * 60),
}


def volcar(mapa, llegada, minuto, json_salida):
    subprocess.run(
        ["godot", "--headless", "-s", str(RAIZ / "herramientas" / "capturas" / "volcar_escena.gd"),
         "--", mapa, llegada, str(minuto), str(json_salida)],
        cwd=JUEGO, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120,
    )
    return json.loads(Path(json_salida).read_text())


def clave_orden(item):
    z, camino = item["orden"]
    return (z, [tuple(c) for c in camino])


def componer(datos):
    cx, cy = datos["centro"]
    izq, arr, der, aba = datos["limites"]
    x0 = min(max(cx - ANCHO / 2, izq), der - ANCHO)
    y0 = min(max(cy - ALTO / 2, arr), aba - ALTO)
    x0, y0 = round(x0), round(y0)
    lienzo = Image.new("RGBA", (ANCHO, ALTO), (0, 0, 0, 255))
    cache = {}
    for item in sorted(datos["items"], key=clave_orden):
        ruta = item["tex"]
        if ruta not in cache:
            cache[ruta] = Image.open(ruta).convert("RGBA")
        sx, sy, sw, sh = (round(v) for v in item["src"])
        if sw <= 0 or sh <= 0:
            continue
        trozo = cache[ruta].crop((sx, sy, sx + sw, sy + sh))
        if item["flip"][0]:
            trozo = trozo.transpose(Image.FLIP_LEFT_RIGHT)
        if item["flip"][1]:
            trozo = trozo.transpose(Image.FLIP_TOP_BOTTOM)
        ex, ey = item["escala"]
        if (ex, ey) != (1, 1):
            trozo = trozo.resize((max(1, round(sw * ex)), max(1, round(sh * ey))), Image.NEAREST)
        r, g, b, a = item["mod"]
        if (r, g, b, a) != (1, 1, 1, 1):
            canales = trozo.split()
            canales = [c.point(lambda v, k=k: round(v * k)) for c, k in zip(canales, (r, g, b, a))]
            trozo = Image.merge("RGBA", canales)
        px, py = round(item["pos"][0]) - x0, round(item["pos"][1]) - y0
        if px > ANCHO or py > ALTO or px + trozo.width < 0 or py + trozo.height < 0:
            continue
        lienzo.alpha_composite(trozo, (px, py)) if px >= 0 and py >= 0 else _pegar_recortado(lienzo, trozo, px, py)
    lr, lg, lb = datos["luz"]
    canales = lienzo.split()
    teñido = [c.point(lambda v, k=k: round(v * k)) for c, k in zip(canales[:3], (lr, lg, lb))]
    return Image.merge("RGB", teñido)


def _pegar_recortado(lienzo, trozo, px, py):
    cx, cy = max(0, -px), max(0, -py)
    trozo = trozo.crop((cx, cy, trozo.width, trozo.height))
    lienzo.alpha_composite(trozo, (px + cx, py + cy))


def main():
    prefijo = sys.argv[1] if len(sys.argv) > 1 else "antes"
    SALIDA.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="arte_capturas_") as tmp:
        for nombre, (mapa, llegada, minuto) in LUGARES.items():
            datos = volcar(mapa, llegada, minuto, Path(tmp) / f"{nombre}.json")
            img = componer(datos)
            img.save(SALIDA / f"{prefijo}_{nombre}.png")
            print("Captura", SALIDA / f"{prefijo}_{nombre}.png", len(datos["items"]), "piezas")


if __name__ == "__main__":
    main()
