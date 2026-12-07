shader_type canvas_item;
// Para las capas de casillas (TileMapLayer) de la finca y del mundo:
//  - El agua brilla: ondas claras que corren y chispitas que se prenden y apagan.
//    Se reconoce por el color (azul), así sirve para la quebrada, el río y la pila
//    sin saber qué casilla es; la espuma y las orillas no se tocan.
//  - La maleza y el pasto alto se mecen con el viento, de a píxel entero.
// Ojo: Godot dibuja las casillas desde una copia del atlas con 1 px de relleno
// alrededor de cada casilla (use_texture_padding), por eso el paso es 18 y no 16.

/** Paso entre casillas en la textura que usa Godot: 16 + 2 de relleno. */
uniform float paso_atlas = 18.0;
uniform float borde_atlas = 1.0;
/** Dos casillas del atlas que se mecen: (x1, y1, x2, y2). Maleza y pasto alto. */
uniform vec4 matas = vec4(2.0, 6.0, 6.0, 9.0);
/** Píxeles que se corre la punta de la maleza en la ráfaga más fuerte. */
uniform float fuerza : hint_range(0.0, 3.0) = 1.4;
/** Qué tanto brilla el agua (0 la deja quieta). */
uniform float brillo_agua : hint_range(0.0, 1.0) = 1.0;

varying vec2 v_mundo;
varying vec4 v_color;

void vertex() {
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_color = COLOR;
}

void fragment() {
	vec2 texel = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 casilla = floor(texel / paso_atlas);
	vec2 local = texel - casilla * paso_atlas - borde_atlas;
	vec2 uv = UV;
	if (all(equal(casilla, matas.xy)) || all(equal(casilla, matas.zw))) {
		vec2 celda = floor(v_mundo / 16.0);
		float fase = celda.x * 0.7 + celda.y * 0.45;
		float ola = sin(TIME * 1.4 + fase) * 0.7 + sin(TIME * 3.1 + fase * 1.3) * 0.3;
		float alto = clamp((15.0 - local.y) / 15.0, 0.0, 1.0);
		float corre = round(ola * fuerza * alto * alto);
		float x = clamp(local.x - corre, 0.0, 15.0);
		uv.x = (casilla.x * paso_atlas + borde_atlas + x + 0.5) * TEXTURE_PIXEL_SIZE.x;
	}
	vec4 c = texture(TEXTURE, uv);
	if (brillo_agua > 0.0 && c.a > 0.5 && c.b > c.r + 0.25 && c.b > c.g + 0.02) {
		vec2 p = floor(v_mundo);
		float onda = sin(p.y * 0.55 + p.x * 0.18 - TIME * 2.2 + sin(p.x * 0.35 + TIME * 0.7) * 1.2);
		float raya = step(0.94, onda);
		float azar = fract(sin(dot(floor(p / 2.0), vec2(12.9898, 78.233)) + floor(TIME * 3.0) * 7.31) * 43758.5453);
		float chispa = step(0.988, azar);
		c.rgb = mix(c.rgb, vec3(0.86, 0.97, 1.0), max(raya * 0.5, chispa * 0.85) * brillo_agua);
		c.rgb += onda * 0.03 * brillo_agua;
	}
	COLOR = c * v_color;
}
