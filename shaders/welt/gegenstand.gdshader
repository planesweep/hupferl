// Gegenstände (Beeren, Blasenstab, Herz, Feder, Chili, Muschel): Bild vom Erzeuger mit Lichthof,
// Schweben und je nach Art Pochen, Wiegen, Flammen, Funkeln oder Bläschen. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/farbe.gdshaderinc"
#include "res://shaders/welt/glitzer.gdshaderinc"

uniform int art = 0;            // 0 Beeren, 1 Herz, 2 Feder, 3 Blasenstab, 4 Chili, 5 Muschel
uniform float steigt = 0.0;     // 1 = kommt gerade aus einem Block: nicht schweben
uniform float phase = 0.0;

varying vec2 lokal;
varying vec4 modul;

void vertex() {
	lokal = VERTEX;
	modul = COLOR;
	float t = TIME + phase;
	vec2 v = VERTEX;
	if (art == 1) {
		v *= 1.0 + 0.08 * sin(t * 6.0);
	} else if (art == 2) {
		v = drehung(sin(t * 2.5) * 0.25 - 0.5) * v;
	}
	v.y += sin(t * 3.0) * 4.0 * (1.0 - steigt);
	VERTEX = v;
}

// Flamme als weicher Tropfen, q relativ zum Fuß (y nach unten), h = Höhe
vec4 flamme(vec2 q, float h) {
	float u = clamp(-q.y / h, 0.0, 1.2);
	float breite = 3.4 * pow(max(1.0 - u, 0.0), 0.7) + 0.3;
	float d = length(vec2(q.x / breite, (q.y + h * 0.18) / (h * 0.62)));
	d = max(d, q.y > 0.0 ? length(q) / 3.6 : 0.0);
	float a = 1.0 - smoothstep(0.75, 1.0, d);
	float kern = 1.0 - smoothstep(0.2, 0.7, d);
	vec3 c = mix(vec3(1.5, 0.42, 0.05), vec3(1.7, 1.25, 0.35), kern);
	return vec4(c * a, a);
}

void fragment() {
	float t = TIME + phase;
	vec4 c = texture(TEXTURE, UV);
	vec3 f = lin(c.rgb);
	vec3 bunt = konst(regenbogen(fract(t * 0.4)));
	if (art == 5) {
		f *= mix(vec3(1.0), bunt * 1.15 + 0.1, 0.5);
	}
	vec4 erg = vec4(f * c.a, c.a);

	// Flammen hinter der Chili
	if (art == 4) {
		vec4 fl = vec4(0.0);
		for (int i = 0; i < 3; i++) {
			float fx = -4.0 + float(i) * 5.0;
			float h = 10.0 + sin(t * 12.0 + float(i) * 1.7) * 3.0 + sin(t * 8.0) * 2.0;
			vec4 e = flamme(lokal - vec2(fx, -6.0), h);
			fl = e + fl * (1.0 - e.a);
		}
		erg = erg + fl * (1.0 - erg.a);
	}

	// Lichthof hinter dem Gegenstand
	float r = length(lokal);
	vec3 hof_farbe = konst(vec3(1.0, 1.0, 0.72));
	if (art == 5) {
		hof_farbe = mix(bunt, vec3(1.0), 0.4);
	} else if (art == 4) {
		hof_farbe = konst(vec3(1.0, 0.55, 0.2));
	}
	float hof = (0.17 + 0.07 * sin(t * 5.0)) * (1.0 - smoothstep(12.0, 26.0, r));
	erg = erg + vec4(hof_farbe * hof, hof) * (1.0 - erg.a);

	// umkreisende Funkelsterne (Feder, Muschel) oder Bläschen (Blasenstab)
	if (art == 2) {
		for (int i = 0; i < 2; i++) {
			float a = t * 3.0 + float(i) * PI;
			float s = funkel(lokal - vec2(cos(a), sin(a)) * 20.0, 5.0) * 0.9;
			erg = vec4(konst(vec3(1.0, 1.0, 0.75)) * 1.2 * s, s) + erg * (1.0 - s);
		}
	} else if (art == 5) {
		for (int i = 0; i < 4; i++) {
			float a = t * 2.0 + TAU * float(i) / 4.0;
			float s = funkel(lokal - vec2(cos(a) * 22.0, sin(a) * 16.0), 5.0) * 0.9;
			vec3 fc = konst(mix(regenbogen(fract(t + float(i) * 0.25)), vec3(1.0), 0.5));
			erg = vec4(fc * 1.2 * s, s) + erg * (1.0 - s);
		}
	} else if (art == 3) {
		for (int i = 0; i < 3; i++) {
			float a = t * 2.0 + float(i) * 2.1;
			vec2 q = lokal - vec2(cos(a), sin(a)) * 18.0;
			float d = abs(length(q) - 3.6) - 0.8;
			float s = clamp(0.5 - d / 0.8, 0.0, 1.0) * 0.8;
			float glanz = exp(-dot(q - vec2(-1.4, -1.4), q - vec2(-1.4, -1.4)) / 0.8) * 0.8;
			s = max(s, glanz);
			vec3 fc = mix(vec3(1.0), konst(regenbogen(fract(t * 0.5 + float(i) * 0.3))), 0.35);
			erg = vec4(fc * s, s) + erg * (1.0 - s);
		}
	}

	vec3 gerade = aus(erg.rgb / max(erg.a, 1e-4));
	COLOR = vec4(gerade * erg.a, erg.a) * modul.a;
}
