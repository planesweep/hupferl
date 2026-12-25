// Gemeinsame Helfer für Himmel, Hintergrund und Vordergrund.
// Farben kommen als sRGB-Werte aus dem Skript (ohne source_color) und werden hier linear gerechnet.
// Forward+ mit HDR 2D erwartet lineare Ausgabe, Compatibility (Fire TV) sRGB: das regelt linear_raum.

uniform bool linear_raum = true;

vec3 lin(vec3 c) {
	return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 srgb(vec3 l) {
	l = max(l, vec3(0.0));
	return mix(l * 12.92, 1.055 * pow(l, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), l));
}

// Ergebnis (linear) in den Farbraum der Leinwand
vec3 ausgabe(vec3 l) {
	return linear_raum ? l : srgb(l);
}

// Vertex-Farbe (modulate) als linearer Wert, egal welcher Renderer
vec3 vertex_farbe(vec3 c) {
	return linear_raum ? c : lin(c);
}

float zufall(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 zufall2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Ausgabe mit Dithering gegen Streifen in feinen Verläufen (Rauschen ±1 Stufe in sRGB)
vec3 ausgabe_gezittert(vec3 l, vec2 pixel) {
	vec3 s = srgb(l);
	float n = zufall(pixel) + zufall(pixel + vec2(17.31, 4.7)) - 1.0;
	s += vec3(n, -n, n) * (1.0 / 255.0);
	return linear_raum ? lin(s) : s;
}

float wert_rauschen(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1.0, 0.0)), f.x),
			mix(zufall(i + vec2(0.0, 1.0)), zufall(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm2(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * wert_rauschen(p);
		p = p * 2.03 + vec2(13.7, 3.1);
		a *= 0.5;
	}
	return s;
}

float helligkeit(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}
