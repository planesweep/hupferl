// Aufwind-Säule: helle Schlieren ziehen nach oben, am Rand weich, oben löst sie sich auf. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform vec2 groesse = vec2(48.0, 384.0);
uniform vec4 farbe : source_color = vec4(1.0);
uniform float kraft = 1.0;
uniform float blasen = 0.0;
uniform float glut = 0.0;      // Feuersäule (scripts/boss_schlag.gd)

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 p = UV * groesse;
	float hoch = groesse.y - p.y;                                  // 0 = Boden
	float rand = smoothstep(0.0, 15.0, p.x) * smoothstep(0.0, 15.0, groesse.x - p.x);
	float oben = smoothstep(0.0, 90.0, p.y) * smoothstep(-0.02, 0.10, kraft * 1.1 - hoch / groesse.y);
	float zug = p.y + TIME * 300.0;
	float a = 0.15 + 0.06 * sin(zug * 0.021 + sin(p.x * 0.09) * 2.0);
	// Schlieren in Bahnen
	float bahn = floor(p.x / 12.0);
	float z = zug * (0.85 + 0.35 * hash21(vec2(bahn, 3.0))) + bahn * 57.0;
	float seg = floor(z / 120.0);
	float u = fract(z / 120.0);
	float da = step(0.42, hash21(vec2(seg, bahn)));
	float quer = abs(fract(p.x / 12.0) - 0.5 + 0.14 * sin(z * 0.05));
	a += da * smoothstep(0.24, 0.05, quer) * smoothstep(0.0, 0.25, u) * smoothstep(0.62, 0.30, u) * 0.72;
	if (blasen > 0.5) {
		vec2 g = vec2(p.x, zug * 0.7) / 26.0;
		vec2 f = fract(g) - 0.5;
		float h = hash21(floor(g));
		float r = 0.12 + 0.22 * h;
		float l = length(f - vec2(0.12 * sin(TIME * 3.0 + h * 9.0), 0.0));
		a += step(0.35, h) * (smoothstep(r, r - 0.05, l) * 0.12 + smoothstep(0.06, 0.02, abs(l - r + 0.03)) * 0.45);
	}
	a *= rand * oben * clamp(kraft * 1.4, 0.0, 1.0);
	if (glut > 0.5) {
		// dichter Feuerstrahl: innen gelb, außen orange, mit züngelndem Rand
		float x = abs(p.x / groesse.x - 0.5) * 2.0 + 0.16 * sin(zug * 0.06 + p.x * 0.1) + 0.08 * sin(zug * 0.13);
		float kern = smoothstep(0.95, 0.35, x + 0.35 * hoch / groesse.y) * oben;
		vec3 c = mix(farbe.rgb, vec3(1.0, 0.86, 0.30), smoothstep(0.35, 0.95, kern));
		COLOR = vec4(c * kern * 1.7, kern * 0.92) * clamp(kraft * 1.4, 0.0, 1.0);
	} else {
		COLOR = vec4(farbe.rgb * a, a * 0.85);
	}
}
