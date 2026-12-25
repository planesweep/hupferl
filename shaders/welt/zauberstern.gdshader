// Zauberstern: Plüschstern in wandernden Regenbogenfarben mit Lichthof und Funkelsternen.
// Das Bild art/welt/zauberstern.png enthält Licht (R), Glanz (G) und Rand (B), eingefärbt wird hier. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/farbe.gdshaderinc"
#include "res://shaders/welt/glitzer.gdshaderinc"

uniform sampler2D daten : filter_linear_mipmap, repeat_disable;

varying vec2 lokal;
varying vec4 modul;

void vertex() {
	lokal = VERTEX;
	modul = COLOR;
	VERTEX.y += sin(TIME * 2.5) * 6.0;
}

void fragment() {
	float t = TIME;
	float puls = 1.0 + sin(t * 6.0) * 0.08;
	vec2 q = drehung(sin(t * 1.5) * 0.22) * (lokal / puls);
	vec4 d = texture(daten, (q + vec2(34.0)) / 68.0);
	vec3 bunt = konst(mix(regenbogen(fract(t * 0.4)), vec3(1.0), 0.42));
	vec3 c = bunt * d.r * 2.15 + vec3(1.0, 0.98, 0.92) * d.g * 0.9 + mix(bunt, vec3(1.0), 0.5) * d.b * 0.5;
	vec4 erg = vec4(c * d.a, d.a);

	// Lichthof
	float r = length(lokal);
	float hof = 0.42 * pow(1.0 - smoothstep(0.0, 46.0 * puls, r), 1.3);
	erg = erg + vec4(konst(vec3(1.0, 0.95, 0.62)) * hof, hof) * (1.0 - erg.a);

	// vier Funkelsterne kreisen
	for (int i = 0; i < 4; i++) {
		float a = t * 2.0 + TAU * float(i) / 4.0;
		float s = funkel(lokal - vec2(cos(a), sin(a)) * 40.0, 6.0) * 0.95;
		erg = vec4(konst(vec3(1.0, 1.0, 0.8)) * 1.25 * s, s) + erg * (1.0 - s);
	}

	vec3 gerade = aus(erg.rgb / max(erg.a, 1e-4));
	COLOR = vec4(gerade * erg.a, erg.a) * modul.a;
}
