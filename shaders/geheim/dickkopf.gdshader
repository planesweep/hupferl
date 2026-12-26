shader_type canvas_item;
// Schummelcode "Dickkopf": wie figur.gdshader, aber ab dem Hals wird das Bild nach oben hin immer größer gezogen.
// Dafür wächst das Viereck der Figur, und jeder Punkt wird auf seine Stelle im normalen Bild zurückgerechnet.

uniform sampler2D tuch : filter_linear_mipmap, hint_default_black;
uniform vec4 tuchfarbe : source_color = vec4(1.0);
uniform float schimmer : hint_range(0.0, 1.0) = 0.0;
uniform float blitz : hint_range(0.0, 1.0) = 0.0;
uniform vec2 felder = vec2(10.0, 18.0);      // Bilder nebeneinander und untereinander auf dem Bogen

const float HOEHE = 2.95;      // Bildhöhe in Studio-Einheiten (FigurAnim.HELD_HOEHE)
const float MITTE = 1.21;      // Bildmitte über den Füßen
const float GROSS = 1.75;
const float VON = 0.55;        // bis zum Bauch bleibt alles normal ...
const float BIS = 1.05;        // ... ab dem Kinn ist es ganz groß
const float A = (GROSS - 1.0) / (2.0 * (BIS - VON));

varying flat vec2 ecke;
varying vec2 ort;              // Studio-Einheiten, Füße bei 0

float hoch(float h) {
	float u = clamp(h - VON, 0.0, BIS - VON);
	return min(h, VON) + u + A * u * u + max(h - BIS, 0.0) * GROSS;
}

void vertex() {
	vec2 c = step(vec2(0.0), VERTEX);
	ecke = UV - c / felder;
	float z = 1.0 / (felder.y * TEXTURE_PIXEL_SIZE.y);
	ort.x = VERTEX.x / z * HOEHE * GROSS;
	ort.y = c.y > 0.5 ? MITTE - HOEHE * 0.5 : hoch(MITTE + HOEHE * 0.5);
	VERTEX = vec2(ort.x, MITTE - ort.y) / HOEHE * z;
}

vec3 regenbogen(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	float knie = hoch(BIS);
	float h = ort.y;
	if (ort.y > knie) {
		h = BIS + (ort.y - knie) / GROSS;
	} else if (ort.y > VON) {
		h = VON + (sqrt(1.0 + 4.0 * A * (ort.y - VON)) - 1.0) / (2.0 * A);
	}
	float s = 1.0 + 2.0 * A * clamp(h - VON, 0.0, BIS - VON);
	vec2 p = vec2(ort.x / s / HOEHE + 0.5, (MITTE - h) / HOEHE + 0.5);
	vec2 uv = ecke + clamp(p, 0.0, 1.0) / felder;
	vec4 c = texture(TEXTURE, uv);
	if (any(lessThan(p, vec2(0.004))) || any(greaterThan(p, vec2(0.996)))) {
		c.a = 0.0;
	}
	float m = texture(tuch, uv).r;
	c.rgb = mix(c.rgb, c.rgb * tuchfarbe.rgb * 1.55, m);
	if (schimmer > 0.0) {
		float hell = dot(c.rgb, vec3(0.3, 0.6, 0.1));
		vec3 r = regenbogen(fract(uv.x * 6.0 + uv.y * 9.0 - TIME * 1.4));
		c.rgb = mix(c.rgb, r * (0.35 + 1.5 * hell) + 0.12, schimmer * 0.62);
	}
	c.rgb = mix(c.rgb, vec3(1.6), blitz);
	COLOR = c;
}
