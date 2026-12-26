// Höhlenwand: dicke, weiche Steinkissen, dahinter eine dunklere zweite Reihe, warmes flackerndes Licht von den Fackeln
shader_type canvas_item;
render_mode unshaded;

#include "res://shaders/geheim/raum.gdshaderinc"

uniform vec3 farbe = vec3(0.52, 0.42, 0.62);        // Stein im Licht (sRGB)
uniform vec3 schatten = vec3(0.17, 0.11, 0.30);
uniform vec3 licht_farbe = vec3(1.0, 0.72, 0.38);
uniform vec4 lichter[6];                            // xy = Weltpunkt, z = Reichweite, w = Stärke
uniform float glitzern = 0.0;                       // Goldstaub in der Wand (Drachenhort)

varying vec2 welt;

void vertex() {
	welt = ursprung + UV * groesse;
}

// Steine: Höhe (gewölbt) und Nummer
vec2 steine(vec2 p) {
	vec2 i = floor(p);
	float a = 9.0;
	float b = 9.0;
	vec2 wer = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y));
		float d = length(p - c - 0.2 - 0.6 * z2(c));
		if (d < a) { b = a; a = d; wer = c; } else if (d < b) { b = d; }
	}
	return vec2(smoothstep(0.0, 0.42, b - a), z1(wer + 3.7));
}

void fragment() {
	vec2 p = welt - ecke;
	vec2 q = p / vec2(150.0, 118.0);
	q += (vec2(rau(q * 2.1), rau(q * 2.1 + 9.0)) - 0.5) * 0.35;
	vec2 s = steine(q);
	float e = 0.05;
	float hx = steine(q + vec2(e, 0.0)).x - s.x;
	float hy = steine(q + vec2(0.0, e)).x - s.x;
	vec3 n = normalize(vec3(-hx * 2.2, -hy * 2.2, 0.55));
	float korn = rau(p / 7.0) * 0.6 + rau(p / 2.6) * 0.4;
	vec3 grund = mix(lin(schatten), lin(farbe), 0.20 + 0.42 * s.x) * (0.80 + 0.30 * s.y) * (0.88 + 0.24 * korn);
	// Grundlicht von oben links, Fackeln dazu
	vec3 c = grund * (0.30 + 0.42 * max(0.0, dot(n, normalize(vec3(-0.35, -0.8, 0.6)))));
	for (int i = 0; i < 6; i++) {
		vec4 l = lichter[i];
		if (l.w <= 0.0) continue;
		vec2 d = l.xy - welt;
		float flackern = 0.93 + 0.07 * sin(TIME * 7.0 + float(i) * 2.1) * sin(TIME * 4.3 + float(i));
		float nah = 1.0 / (1.0 + dot(d, d) / (l.z * l.z));
		vec3 r = normalize(vec3(d / l.z, 0.75));
		c += grund * lin(licht_farbe) * l.w * flackern * nah * (0.35 + 1.5 * max(0.0, dot(n, r)));
	}
	// nach unten und zu den Seiten dunkler, damit sich Figuren abheben
	c *= mix(1.0, 0.72, smoothstep(0.45, 1.0, p.y / raum.y));
	if (glitzern > 0.0) {
		vec2 k = floor(p / 13.0);
		float g = z1(k);
		vec2 f = fract(p / 13.0) - 0.5 - (z2(k + 5.0) - 0.5) * 0.6;
		float an = pow(max(0.0, sin(TIME * (0.6 + g) + g * 40.0)), 12.0);
		c += vec3(1.6, 1.0, 0.25) * step(0.94, g) * smoothstep(0.16, 0.02, length(f)) * (0.15 + an) * glitzern;
	}
	COLOR = vec4(aus(c), 1.0);
}
