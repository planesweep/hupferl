shader_type canvas_item;
render_mode unshaded;
// Rauchfahne über den fernen Vulkanen: weiche Ballen steigen auf, werden größer und verwehen.
// Unten von der Lava beschienen. Der Krater liegt bei UV (0.4, 1).

#include "res://shaders/hintergrund/gemeinsam.gdshaderinc"

uniform vec2 groesse = vec2(300.0, 270.0);
uniform vec3 farbe = vec3(0.45, 0.32, 0.4);
uniform vec3 schatten = vec3(0.22, 0.14, 0.24);
uniform vec3 glut = vec3(1.0, 0.55, 0.25);
uniform float phase = 0.0;
uniform float dichte = 0.8;

const int BALLEN = 9;

void fragment() {
	// Maße für eine 300 Pixel breite Fahne
	float m = groesse.x / 300.0;
	vec2 p = vec2(UV.x * groesse.x - groesse.x * 0.4, groesse.y - UV.y * groesse.y) / m;
	float zeit = TIME * 0.055 + phase;
	p += (vec2(fbm2(p / 34.0 + vec2(0.0, -zeit * 9.0)), fbm2(p / 34.0 + vec2(9.0, -zeit * 9.0))) - 0.47) * 40.0 * smoothstep(0.0, 60.0, p.y);
	float deck = 0.0;
	vec3 c = vec3(0.0);
	for (int i = 0; i < BALLEN; i++) {
		// der älteste zuerst, der jüngste liegt vorne
		float t = 1.0 - (float(i) + 1.0 - fract(zeit * float(BALLEN))) / float(BALLEN);
		float id = floor(zeit * float(BALLEN)) + float(i);
		float z1 = zufall(vec2(id, 3.0));
		float z2 = zufall(vec2(id, 9.0));
		float r = mix(13.0, 54.0, pow(t, 0.8)) * mix(0.8, 1.15, z1);
		vec2 mitte = vec2(t * t * 82.0 + (z2 - 0.5) * 30.0 * t, 4.0 + t * 205.0);
		vec2 d = (p - mitte) / r;
		float l = dot(d, d);
		if (l < 1.0) {
			float a = smoothstep(1.0, 0.35, l) * smoothstep(1.0, 0.45, t) * smoothstep(0.0, 0.05, t) * dichte;
			// Licht von oben links, unten Glut aus dem Krater
			float hell = clamp(0.5 + dot(d, vec2(-0.42, 0.62)), 0.0, 1.0);
			vec3 f = mix(lin(schatten), lin(farbe), hell);
			f += lin(glut) * exp(-t * 7.0) * (1.0 - hell) * 0.9;
			c = mix(c, f, a / max(a + deck * (1.0 - a), 1e-4));
			deck = a + deck * (1.0 - a);
		}
	}
	COLOR = vec4(ausgabe(c), deck);
}
