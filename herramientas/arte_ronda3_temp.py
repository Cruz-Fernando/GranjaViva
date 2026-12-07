#!/usr/bin/env python3
"""Arte TEMPORAL de la ronda 3 (vida y enemigos), para jugar mientras llega el del artista.

Escribe en granja-viva/assets/sprites/temporal/ archivos con sufijo _temp:
  abeja_temp.png      8x8,  2 cuadros (alas arriba, alas abajo)
  avispa_temp.png     8x8,  2 cuadros
  panal_temp.png      16x16
  avispero_temp.png   16x16
  culebra_temp.png    32x16, 4 cuadros (se arrastra)
  rata_temp.png       16x16, 4 cuadros (2 de caminar, 2 de comer)
  zorro_temp.png      32x32, 4 cuadros (2 de caminar, quieto, alerta)
  iconos_ronda3_temp.png  16x16 en fila: ahumador, miel

El código busca primero el arte definitivo (assets/sprites/enemigos/<nombre>.png)
y solo usa estos si ese no existe. Uso: python3 herramientas/arte_ronda3_temp.py
"""
from pathlib import Path
from PIL import Image

AQUI = Path(__file__).resolve().parent
SALIDA = AQUI.parent / "granja-viva" / "assets" / "sprites" / "temporal"

T = (0, 0, 0, 0)
NEGRO = (40, 28, 22, 255)
AMARILLO = (240, 196, 60, 255)
AMBAR = (214, 140, 40, 255)
ALA = (230, 240, 250, 200)
CERA = (226, 176, 70, 255)
CERA_OSC = (170, 112, 40, 255)
PAPEL = (176, 158, 128, 255)
PAPEL_OSC = (120, 104, 84, 255)
VERDE = (92, 130, 54, 255)
VERDE_OSC = (54, 84, 34, 255)
VIENTRE = (196, 190, 110, 255)
GRIS = (128, 118, 112, 255)
GRIS_OSC = (84, 76, 72, 255)
ROSADO = (214, 150, 150, 255)
NARANJA = (204, 102, 40, 255)
NARANJA_OSC = (150, 70, 30, 255)
BLANCO = (240, 232, 220, 255)
MADERA = (130, 84, 46, 255)
METAL = (150, 156, 160, 255)
HUMO = (200, 200, 205, 200)


def pintar(img, x0, y0, filas, colores):
	for y, fila in enumerate(filas):
		for x, c in enumerate(fila):
			if c != ".":
				img.putpixel((x0 + x, y0 + y), colores[c])


def bicho(cuerpo, raya):
	img = Image.new("RGBA", (16, 8), T)
	alas = [["..aa.aa.", "..aa.aa."], ["........", "........"]]
	base = [
		"........",
		"........",
		"..ybyb..",
		".nybybk.",
		"..ybyb..",
		"........",
	]
	for i in range(2):
		pintar(img, i * 8, 0, alas[i] + base, {"a": ALA, "y": cuerpo, "b": raya, "n": NEGRO, "k": NEGRO})
	if True:
		# alas abajo en el cuadro 2
		pintar(img, 8, 5, ["..a..a.."], {"a": ALA})
	return img


def panal():
	img = Image.new("RGBA", (16, 16), T)
	pintar(img, 0, 0, [
		".......mm.......",
		"......cccc......",
		".....cCcCcc.....",
		"....ccCcCcCc....",
		"....cCcCcCcc....",
		"...ccCcCcCcCc...",
		"...cCcCcCcCcc...",
		"...ccCcCcCcCc...",
		"...cCcCcCcCcc...",
		"....cCcCcCcc....",
		"....ccCcCcCc....",
		".....ccCccc.....",
		"......cnnc......",
		".......cc.......",
		"................",
		"................",
	], {"m": MADERA, "c": CERA, "C": CERA_OSC, "n": NEGRO})
	return img


def avispero():
	img = Image.new("RGBA", (16, 16), T)
	pintar(img, 0, 0, [
		".......mm.......",
		"......pppp......",
		".....pPPPPp.....",
		"....pppppppp....",
		"...pPPPPPPPPp...",
		"...pppppppppp...",
		"..pPPPPPPPPPPp..",
		"..pppppppppppp..",
		"..pPPPPPPPPPPp..",
		"...pppppppppp...",
		"...pPPPnnPPPp...",
		"....ppnnnnpp....",
		".....pppppp.....",
		"......pppp......",
		"................",
		"................",
	], {"m": MADERA, "p": PAPEL, "P": PAPEL_OSC, "n": NEGRO})
	return img


def culebra():
	img = Image.new("RGBA", (128, 16), T)
	ondas = [
		["................................",
		 "................................",
		 "................................",
		 "................................",
		 "................................",
		 "................................",
		 "................................",
		 "................................",
		 ".....ggg.........ggg............",
		 "....gvvvg.......gvvvg.......gg..",
		 "...gv...vg.....gv...vg.....gvgn.",
		 "..gv.....vg...gv.....vg...gv.gg.",
		 ".gv.......vgggv.......vgggv.....",
		 ".g.........vvv.........vvv......",
		 "................................",
		 "................................"],
	]
	base = ondas[0]
	for i in range(4):
		# cada cuadro corre la onda 2 px: se ve que se arrastra
		filas = [("." * (i * 2) + f)[:32] for f in base]
		cabeza = ["", "", "", "", "", "", "", "", "", "..gg", ".gvgn", "gv.gg"]
		pintar(img, i * 32, 0, filas, {"g": VERDE_OSC, "v": VERDE, "n": NEGRO})
		pintar(img, i * 32 + 27, 9, [".gg..", "gvgn.", ".gg.."], {"g": VERDE_OSC, "v": VERDE, "n": NEGRO})
	return img


def rata():
	img = Image.new("RGBA", (64, 16), T)
	cuadros = [
		[
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"..........rr....",
			".......gggggr...",
			"...ggggGGGGgnr..",
			"..gGGGGGGGGGgg..",
			".l.gGGGGGGGgr...",
			"l...gg..gg......",
			"................",
			"................",
			"................",
		],
	]
	base = cuadros[0]
	paso = [f.replace("gg..gg", ".gg.gg") if "gg..gg" in f else f for f in base]
	comer = ["................"] + base[:-1]
	comer2 = ["................", "................"] + base[:-2]
	for i, filas in enumerate([base, paso, comer, comer2]):
		pintar(img, i * 16, 0, filas, {"g": GRIS_OSC, "G": GRIS, "n": NEGRO, "r": ROSADO, "l": ROSADO})
	return img


def zorro():
	img = Image.new("RGBA", (128, 32), T)
	cuerpo = [
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"......................o...o.....",
		"......................oo.oo.....",
		".....................ooooooo....",
		".....................oOnOOnOw...",
		".....................oOOOOOOww..",
		"...oo...oooooooooooooOOOOOOn....",
		"..oOOoooOOOOOOOOOOOOOOOOOo......",
		".oOOOOOOOOOOOOOOOOOOOOOOo.......",
		".wOOOOOOOOOOOOOOOOOOOOOOo.......",
		"..wwOOOOOOOOOOOOOOOOOOOo........",
		"....wwo.OOOOOOOOOOOOOo..........",
		".........oo.oo...oo.oo..........",
		".........oo.oo...oo.oo..........",
		".........nn.nn...nn.nn..........",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
		"................................",
	]
	paso = [f for f in cuerpo]
	paso[22] = "..........oo.oo...oo.oo........."
	paso[23] = "..........oo.oo...oo.oo........."
	paso[24] = "..........nn.nn...nn.nn........."
	alerta = ["................................"] * 2 + cuerpo[:-2]
	for i, filas in enumerate([cuerpo, paso, cuerpo, alerta]):
		pintar(img, i * 32, 0, filas, {"o": NARANJA_OSC, "O": NARANJA, "n": NEGRO, "w": BLANCO})
	return img


def iconos():
	img = Image.new("RGBA", (32, 16), T)
	# ahumador: lata con fuelle y humo
	pintar(img, 0, 0, [
		"..........hh....",
		".........h..h...",
		"..........hh....",
		"........ss......",
		".......sMMs.....",
		"......sMMMMs....",
		"......sMMMMs....",
		"......sMMMMsmm..",
		"......sMMMMsmmm.",
		"......sMMMMs.mm.",
		"......sMMMMs....",
		".......ssss.....",
		"................",
		"................",
		"................",
		"................",
	], {"h": HUMO, "s": GRIS_OSC, "M": METAL, "m": MADERA})
	# miel: frasco de vidrio con miel
	pintar(img, 16, 0, [
		"................",
		"................",
		".....mmmmmm.....",
		".....mmmmmm.....",
		"....bbbbbbbb....",
		"....bAAAAAAb....",
		"....bAyAAAAb....",
		"....bAyAAAAb....",
		"....bAAAAAAb....",
		"....bAAAAAAb....",
		"....bAAAAAAb....",
		"....bbbbbbbb....",
		"................",
		"................",
		"................",
		"................",
	], {"m": MADERA, "b": NEGRO, "A": AMBAR, "y": AMARILLO})
	return img


def main():
	SALIDA.mkdir(parents=True, exist_ok=True)
	archivos = {
		"abeja_temp.png": bicho(AMARILLO, NEGRO),
		"avispa_temp.png": bicho(AMBAR, NEGRO),
		"panal_temp.png": panal(),
		"avispero_temp.png": avispero(),
		"culebra_temp.png": culebra(),
		"rata_temp.png": rata(),
		"zorro_temp.png": zorro(),
		"iconos_ronda3_temp.png": iconos(),
	}
	for nombre, img in archivos.items():
		img.save(SALIDA / nombre)
		print("escrito", SALIDA / nombre)


if __name__ == "__main__":
	main()
