// Riesenkugel: das Muster dreht sich mit, das Licht bleibt oben links stehen. welt 0..6 = Heuballen, Schneeball, Perle,
// Gewitterkugel, Lavabrocken, Kristallkugel, Donut-Kugel. Bereich welt.
shader_type canvas_item;

#include "res://shaders/welt/farbe.gdshaderinc"
#include "res://shaders/welt/glitzer.gdshaderinc"

uniform int welt = 0;
uniform float dreh = 0.0;
uniform vec2 bild_groesse = vec2(145.0);

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float rausch(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return 0.55 * rausch(p) + 0.29 * rausch(p * 2.1 + 7.0) + 0.16 * rausch(p * 4.3 + 3.0);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.2;                       // 1 = Kugelrand
	float r = length(q);
	float w = atan(q.y, q.x) - dreh;
	float beule = welt == 4 ? 0.05 * sin(w * 5.0) + 0.03 * sin(w * 11.0 + 1.0) : (welt == 0 ? 0.012 * sin(w * 46.0) : (welt == 1 ? 0.018 * sin(w * 9.0) : 0.0));
	float rand = 0.985 + beule;
	float px = 2.2 / bild_groesse.x;
	float a = smoothstep(rand, rand - 1.6 * px, r);
	float z = sqrt(max(0.0, 1.0 - min(1.0, r / rand) * min(1.0, r / rand)));
	vec3 n = vec3(q, z);
	float c = cos(-dreh);
	float s = sin(-dreh);
	vec3 p = vec3(c * n.x - s * n.y, s * n.x + c * n.y, n.z);    // Punkt auf der mitgedrehten Kugel
	vec3 f = vec3(0.8);
	float glanz = 0.0;
	vec3 glut = vec3(0.0);
	if (welt == 0) {
		// Heuballen von der Seite: aufgerollte Spirale aus Halmen
		float sp = fract(length(p.xy) * 5.0 - atan(p.y, p.x) / 6.2832);
		f = mix(vec3(0.72, 0.50, 0.16), vec3(0.98, 0.82, 0.36), smoothstep(0.0, 0.45, sp) * smoothstep(1.0, 0.75, sp));
		f *= 0.80 + 0.34 * rausch(vec3(atan(p.y, p.x) * 26.0, length(p.xy) * 9.0, 1.0));
	} else if (welt == 1) {
		f = mix(vec3(0.74, 0.86, 0.98), vec3(1.0), smoothstep(0.30, 0.62, fbm(p * 4.2)));
		glanz = 0.10;
	} else if (welt == 2) {
		f = 0.86 + 0.13 * cos(6.2832 * (vec3(0.0, 0.33, 0.67) + 0.9 * p.y + 0.6 * p.x + 0.3 * z));
		glanz = 0.8;
	} else if (welt == 3) {
		float b = fbm(p * 3.2);
		f = mix(vec3(0.36, 0.33, 0.62), vec3(0.72, 0.68, 0.94), smoothstep(0.30, 0.70, b));
		float blitz = smoothstep(0.040, 0.0, abs(fbm(p * 2.6 + 11.0) - 0.50)) * step(0.62, sin(TIME * 7.0) * 0.5 + 0.5 * sin(TIME * 17.0) + 0.5);
		glut = vec3(1.0, 0.92, 0.45) * blitz;
	} else if (welt == 4) {
		float k = fbm(p * 3.4);
		f = mix(vec3(0.20, 0.13, 0.16), vec3(0.42, 0.31, 0.35), smoothstep(0.35, 0.65, fbm(p * 7.0)));
		glut = vec3(1.0, 0.42, 0.06) * smoothstep(0.050, 0.008, abs(k - 0.50)) * (1.0 + 0.25 * sin(TIME * 5.0));
	} else if (welt == 5) {
		vec3 e = floor(p * 2.6 + 0.5);
		float h = hash31(e + 4.0);
		f = mix(vec3(0.46, 0.18, 0.86), vec3(0.94, 0.60, 1.0), h);
		glut = vec3(0.5, 0.25, 0.8) * 0.35 * h;
		glanz = 0.9;
	} else {
		// Donut-Kugel: Zuckerguss mit Tropfrand und Streuseln
		float guss = smoothstep(-0.03, 0.03, p.y * -1.0 + 0.12 + 0.10 * sin(atan(p.x, p.z) * 5.0));
		f = mix(vec3(0.90, 0.62, 0.30), vec3(1.0, 0.48, 0.74), guss);
		vec3 g = p * 6.5;
		float st = smoothstep(0.26, 0.17, length((fract(g) - 0.5) * vec3(1.0, 1.0, 0.7))) * step(0.60, hash31(floor(g)));
		f = mix(f, 0.62 + 0.38 * cos(6.2832 * (hash31(floor(g) + 9.0) + vec3(0.0, 0.33, 0.67))), st * guss);
		glanz = 0.55;
	}
	vec3 l = normalize(vec3(-0.45, -0.72, 0.62));
	float hell = clamp(dot(n, l), 0.0, 1.0);
	vec3 farbe_ = f * (mix(vec3(0.42, 0.38, 0.58), vec3(1.06, 1.02, 0.96), smoothstep(-0.05, 0.85, hell)) + 0.10 * smoothstep(0.75, 1.0, r));
	farbe_ += glanz * pow(clamp(dot(reflect(-l, n), vec3(0.0, 0.0, 1.0)), 0.0, 1.0), 26.0);
	farbe_ += glut;
	COLOR = vec4(aus(konst(farbe_)), a);
}
