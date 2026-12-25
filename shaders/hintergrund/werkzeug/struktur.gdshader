shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Erzeuger: nahtlose Feinstruktur (512 x 512). R = Filzfasern, G = feines Korn, B = Watte-Flaum.

#include "res://shaders/hintergrund/werkzeug/sdf.gdshaderinc"

const float GROESSE = 512.0;

float h2(vec2 p) { return hash3(vec3(p, 3.7)); }

float rauschen_kachel(vec2 p, float per) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 i1 = mod(i + 1.0, per);
	i = mod(i, per);
	return mix(mix(h2(i), h2(vec2(i1.x, i.y)), f.x), mix(h2(vec2(i.x, i1.y)), h2(i1), f.x), f.y);
}

float fbm_kachel(vec2 p, float per) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * rauschen_kachel(p, per);
		p *= 2.0;
		per *= 2.0;
		a *= 0.5;
	}
	return s;
}

float strecke(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// kurze, leicht gebogene Fasern in Zellen (nahtlos über die Kachel)
float fasern(vec2 px) {
	float zelle = 32.0;
	float per = GROESSE / zelle;
	vec2 id = floor(px / zelle);
	float summe = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 nid = id + vec2(float(x), float(y));
			vec2 wid = mod(nid, per);
			for (int k = 0; k < 4; k++) {
				float fk = float(k);
				vec2 r = vec2(h2(wid * 3.1 + fk * 17.0), h2(wid * 5.7 + fk * 31.0));
				vec2 m = (nid + r) * zelle;
				float w = h2(wid + fk * 7.3) * 6.2831;
				float l = mix(7.0, 16.0, h2(wid * 1.3 + fk));
				vec2 dir = vec2(cos(w), sin(w));
				vec2 knick = vec2(-dir.y, dir.x) * (h2(wid + fk * 3.3) - 0.5) * 5.0;
				float d = min(strecke(px, m - dir * l, m + knick), strecke(px, m + knick, m + dir * l));
				float hell = h2(wid * 9.1 + fk) * 2.0 - 1.0;
				summe += hell * exp(-d * d / 1.3);
			}
		}
	}
	return summe;
}

void fragment() {
	vec2 px = UV * GROESSE;
	float f = fasern(px) * 0.22 + (fbm_kachel(px / 32.0, GROESSE / 32.0) - 0.5) * 0.5;
	float korn = rauschen_kachel(px / 2.0, GROESSE / 2.0) * 0.6 + rauschen_kachel(px / 5.0, GROESSE / 5.0) * 0.4;
	float flaum = fbm_kachel(px / 64.0, GROESSE / 64.0);
	COLOR = vec4(clamp(0.5 + f, 0.0, 1.0), korn, flaum, 1.0);
}
