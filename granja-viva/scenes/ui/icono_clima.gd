extends Control
## El clima de hoy junto a la fecha del HUD: sol, nublado o lluvia.
## Se entera por EventBus.clima_cambiado (al amanecer y al cargar la partida).
##
## Arte temporal dibujado en código, de 9x7 a 9x9 px. Cuando el artista haga los
## íconos basta con poner res://assets/sprites/ui/clima_<sol|nublado|lluvia>.png
## y se usan en vez del dibujo.

const CARPETA_ARTE := "res://assets/sprites/ui/clima_%s.png"
const AMARILLO := Color8(240, 204, 70)
const NARANJA := Color8(226, 150, 50)
const BLANCO := Color8(250, 246, 236)
const BLANCO_SOMBRA := Color8(214, 205, 184)
const GRIS := Color8(150, 150, 160)
const GRIS_OSC := Color8(110, 112, 124)
const AGUA := Color8(63, 127, 179)

## Cada letra es un píxel: . vacío, Y amarillo, O naranja, B blanco, S sombra,
## G gris, D gris oscuro, A agua.
const DIBUJOS := {
	ClimaSim.SOL: [
		"....Y....",
		".Y.....Y.",
		"...YYY...",
		"..YYYYO..",
		"Y.YYYYO.Y",
		"..YYYOO..",
		"...OOO...",
		".Y.....Y.",
		"....Y....",
	],
	ClimaSim.NUBLADO: [
		".........",
		".........",
		"...BBB...",
		"..BBBBB..",
		".BBBBBBBB",
		"BBBBBBBBB",
		"SSSSSSSSS",
		".........",
		".........",
	],
	ClimaSim.LLUVIA: [
		"...GGG...",
		"..GGGGG..",
		".GGGGGGGG",
		"GGGGGGGGG",
		"DDDDDDDDD",
		".........",
		".A..A..A.",
		"A..A..A..",
		".........",
	],
}
const COLORES := {
	"Y": AMARILLO, "O": NARANJA, "B": BLANCO, "S": BLANCO_SOMBRA,
	"G": GRIS, "D": GRIS_OSC, "A": AGUA,
}

## El clima que se dibuja ("sol", "nublado" o "lluvia").
var clima := ClimaSim.SOL:
	set(valor):
		clima = valor
		tooltip_text = "Hoy: %s" % ClimaSim.palabra(valor)
		queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(9, 9)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS
	EventBus.clima_cambiado.connect(func(hoy: String, _manana: String) -> void: clima = hoy)
	clima = Clima.hoy


func _draw() -> void:
	var ruta := CARPETA_ARTE % clima
	if ResourceLoader.exists(ruta):
		var textura: Texture2D = load(ruta)
		draw_texture(textura, ((size - textura.get_size()) / 2).floor())
		return
	var dibujo: Array = DIBUJOS.get(clima, DIBUJOS[ClimaSim.SOL])
	for y in dibujo.size():
		var fila: String = dibujo[y]
		for x in fila.length():
			if COLORES.has(fila[x]):
				draw_rect(Rect2(x, y, 1, 1), COLORES[fila[x]])
