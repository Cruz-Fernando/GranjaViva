shader_type canvas_item;
// Mece con el viento lo que tiene la raíz abajo: cultivos, matas y copas de árboles.
// Corre las filas de píxeles de lado (de a píxel entero, sin emborronar): nada en
// los primeros píxeles desde la base y más arriba. Cada mata tiene su propia fase
// según dónde está, así no se mueven todas a la vez. Sirve para un Sprite2D con la
// base en y = 0 (offset hacia arriba), que es como están todos en el juego.

/** Píxeles que se corre lo que está a 16 px sobre la base, en la ráfaga más fuerte. */
uniform float fuerza : hint_range(0.0, 4.0) = 1.0;
/** Qué tan rápido va y viene. */
uniform float velocidad : hint_range(0.0, 6.0) = 1.4;
/** Píxeles desde la base que no se mueven (el tallo o el tronco). */
uniform float firme : hint_range(0.0, 32.0) = 3.0;
/** Las copas "respiran": suben y bajan un píxel de vez en cuando. */
uniform float respira : hint_range(0.0, 1.0) = 0.0;

varying float v_alto;
varying vec2 v_origen;
varying vec4 v_color;

void vertex() {
	v_alto = -VERTEX.y;
	v_origen = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	v_color = COLOR;
}

void fragment() {
	float fase = v_origen.x * 0.045 + v_origen.y * 0.021;
	float ola = sin(TIME * velocidad + fase) * 0.7 + sin(TIME * velocidad * 2.3 + fase * 1.7) * 0.3;
	float altura = max(v_alto - firme, 0.0) / 16.0;
	float corre = round(ola * fuerza * altura);
	float sube = round(sin(TIME * velocidad * 0.6 + fase * 2.0) * respira * altura);
	vec2 uv = UV - vec2(corre, -sube) * TEXTURE_PIXEL_SIZE;
	COLOR = texture(TEXTURE, uv) * v_color;
}
