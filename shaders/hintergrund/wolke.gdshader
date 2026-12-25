shader_type canvas_item;
render_mode unshaded;
// Watte-Wolken aus Lichtkanälen (R direktes Licht, G Mulden, B heller Rand, A Deckung).
// Licht- und Schattenfarbe kommen von der Tageszeit: oben warm, unten kühl-violett.

#include "res://shaders/hintergrund/gemeinsam.gdshaderinc"

uniform sampler2D atlas : filter_linear_mipmap;
uniform sampler2D struktur : repeat_enable, filter_linear_mipmap;
uniform vec3 licht_farbe = vec3(1.0, 0.98, 0.94);
uniform vec3 schatten_farbe = vec3(0.62, 0.62, 0.9);
uniform vec3 rand_farbe = vec3(1.0, 1.0, 0.95);
uniform vec3 dunst = vec3(0.8, 0.9, 1.0);
uniform float dunst_menge = 0.0;
uniform float rand_staerke = 0.5;
uniform float hell = 1.0;
uniform vec2 sonne_pos = vec2(1110.0, 120.0);
uniform vec3 sonne_farbe = vec3(1.0, 0.93, 0.45);

varying vec4 v_farbe;
varying vec2 v_welt;
varying vec2 v_bild;

void vertex() {
	v_farbe = COLOR;
	v_welt = VERTEX;
	v_bild = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 k = texture(atlas, UV);
	if (k.a < 0.003) {
		discard;
	}
	// feiner Watte-Flaum
	float flaum = texture(struktur, v_welt / 80.0).b;
	vec3 c = mix(lin(schatten_farbe), lin(licht_farbe), clamp(k.r * (0.9 + flaum * 0.2), 0.0, 1.0));
	c *= mix(0.74, 1.0, k.g);
	// Gegenlicht: steht die Wolke vor der Sonne, leuchtet ihr Rand
	float nah = exp(-length(v_bild - sonne_pos) / 170.0);
	c += lin(rand_farbe) * k.b * rand_staerke;
	c += lin(sonne_farbe) * (k.b * 2.2 + 0.25) * nah;
	c *= hell;
	c = mix(c, lin(dunst), dunst_menge);
	COLOR = vec4(ausgabe(c), k.a * v_farbe.a);
}
