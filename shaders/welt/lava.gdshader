// Zähflüssige Lava: glühende Oberfläche mit trägen Wellen und platzenden Blasen, darunter treibende
// dunkle Krustenschollen, darüber weicher Schein und aufsteigende Funken. Bereich welt.
// UV.x = Abstand zum nächsten Rand des Lavabeckens in Pixeln (negativ = daneben, nur Schein)
// UV.y = Tiefe unter der Kachel-Oberkante in Pixeln (negativ = darüber)
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

#include "res://shaders/welt/farbe.gdshaderinc"

uniform vec4 weissglut : source_color = vec4(1.0, 0.95, 0.62, 1.0);
uniform vec4 gelb : source_color = vec4(1.0, 0.74, 0.20, 1.0);
uniform vec4 orange : source_color = vec4(1.0, 0.42, 0.07, 1.0);
uniform vec4 rot : source_color = vec4(0.80, 0.13, 0.05, 1.0);
uniform vec4 kruste : source_color = vec4(0.32, 0.09, 0.11, 1.0);

varying vec2 welt;

void vertex() {
	welt = VERTEX;
}

float zufall(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float rausch(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1.0, 0.0)), u.x), mix(zufall(i + vec2(0.0, 1.0)), zufall(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Abstand zur Naht zwischen Krustenschollen, w = Zufall der Scholle
vec2 schollen(vec2 p) {
	vec2 zi = floor(p);
	float f1 = 9.0;
	float f2 = 9.0;
	float id1 = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			float h = zufall(id + 5.0);
			float h2 = zufall(id + 71.0);
			vec2 m = id + 0.5 + 0.36 * vec2(sin(TIME * 0.35 + h * 40.0), cos(TIME * 0.29 + h2 * 40.0));
			float l = length(p - m);
			if (l < f1) {
				f2 = f1;
				f1 = l;
				id1 = h2;
			} else if (l < f2) {
				f2 = l;
			}
		}
	}
	return vec2(f2 - f1, id1);
}

vec3 glutfarbe(float h) {
	vec3 c = mix(lin(kruste.rgb), lin(rot.rgb), smoothstep(0.05, 0.32, h));
	c = mix(c, lin(orange.rgb) * 1.15, smoothstep(0.28, 0.56, h));
	c = mix(c, lin(gelb.rgb) * 1.45, smoothstep(0.54, 0.82, h));
	return mix(c, lin(weissglut.rgb) * 1.9, smoothstep(0.82, 1.05, h));
}

void fragment() {
	float rand = UV.x;
	float px = max(fwidth(welt.x), 0.05);
	vec4 erg = vec4(0.0);
	// träge Dünung, am Beckenrand etwas hochgezogen
	float welle = sin(welt.x * 0.031 + TIME * 0.9) * 2.2 + sin(welt.x * 0.074 - TIME * 1.35) * 1.4;
	float ober = 10.0 + welle - 3.0 * exp(-max(rand, 0.0) / 6.0);
	float y = UV.y - ober;

	// Blasen: wölben sich auf und platzen. Je Feld eine, zeitlich versetzt
	const float Z = 41.0;
	float bl_cov = 0.0;
	float bl_heiss = 0.0;
	// Richtung, in die der Rand weiter weg liegt: damit kennt jede Blase ihren eigenen Randabstand
	float richtung = sign(dFdx(UV.x));
	if (rand > 0.0 && y > -32.0 && y < 4.0) {
		float xi = floor(welt.x / Z);
		for (int k = -1; k <= 1; k++) {
			float id = xi + float(k);
			float h = zufall(vec2(id, 3.0));
			float zeit = TIME * mix(0.28, 0.5, h) + h * 9.0;
			float runde = floor(zeit);
			float t = zeit - runde;
			float h2 = zufall(vec2(id, runde + 17.0));
			float bx = (id + 0.2 + 0.6 * h2) * Z;
			float r = mix(5.0, 12.5, zufall(vec2(id + 9.0, runde)));
			r *= smoothstep(2.0, 12.0, rand + richtung * (bx - welt.x) - r);
			if (r < 1.0) {
				continue;
			}
			if (t < 0.8) {
				// wächst langsam, zittert kurz vor dem Platzen
				float a = smoothstep(0.0, 0.75, t);
				float rr = r * a * (1.0 + 0.05 * sin(TIME * 26.0) * smoothstep(0.62, 0.8, t));
				vec2 d = vec2(welt.x - bx, y - rr * mix(0.75, 0.12, a));
				float l = length(d) / max(rr, 0.01);
				float cov = clamp((1.0 - l) * rr / px + 0.5, 0.0, 1.0) * smoothstep(0.5, 2.0, rr);
				if (cov > bl_cov) {
					bl_cov = cov;
					// dünne Haut: außen hell, Glanzfleck oben links
					bl_heiss = 0.50 + 0.30 * smoothstep(0.55, 1.0, l) + 0.7 * (1.0 - smoothstep(0.16, 0.34, length(d / rr - vec2(-0.32, -0.42))));
				}
			} else {
				// Spritzer fliegen auseinander
				float s = (t - 0.8) / 0.2;
				for (int q = -1; q <= 1; q++) {
					vec2 m = vec2(bx + (float(q) * 1.3 + h2 - 0.5) * r * 1.3 * s, -r * (0.8 + 1.3 * s * (1.0 - s) * 4.0 * (q == 0 ? 1.0 : 0.35 + 0.5 * fract(h2 * 7.0 + float(q) * 0.37))) + r * s);
					float l = length(vec2(welt.x, y) - m);
					float cov = clamp((2.1 * (1.0 - s) + 0.4 - l) / px + 0.5, 0.0, 1.0);
					if (cov > bl_cov) {
						bl_cov = cov;
						bl_heiss = 0.85;
					}
				}
			}
		}
	}

	// ---- Masse
	if (rand > 0.0 && y > -2.0) {
		float cov = clamp(y / px + 0.5, 0.0, 1.0);
		float tief = max(y, 0.0);
		// Strömung: unten langsamer, zäh verzogen
		vec2 q = vec2(welt.x + TIME * 5.0, welt.y * 1.55 - TIME * 1.2);
		q += (vec2(rausch(q / 37.0 + TIME * 0.10), rausch(q / 37.0 + 21.0 - TIME * 0.08)) - 0.5) * 34.0;
		vec2 s = schollen(q / 46.0);
		float fein = rausch(q / 7.0) * 0.6 + rausch(q / 3.1) * 0.4;
		float naht = 1.0 - smoothstep(0.02, 0.34, s.x);
		float h = 0.17 + 0.09 * s.y + 0.12 * fein + naht * naht * 0.50 * mix(1.0, 0.78, smoothstep(20.0, 90.0, tief));
		// oben heiß, nach unten dunkler
		h += 0.52 * exp(-tief / 8.0) + 0.16 * exp(-tief / 34.0);
		h *= mix(1.0, 0.74, smoothstep(30.0, 140.0, tief));
		h += 0.10 * sin(TIME * 0.8 + rausch(q / 60.0) * 9.0) * naht;
		// am Beckenrand kühlt sie ab
		h *= 0.60 + 0.40 * smoothstep(0.0, 11.0, rand);
		vec3 c = glutfarbe(h);
		// Schollen sind gewölbt: oben ein heller Saum
		c *= 0.88 + 0.24 * smoothstep(0.10, 0.5, s.x) * fein;
		c += lin(gelb.rgb) * exp(-tief * tief / 5.0) * 0.8;
		erg = vec4(c * cov, cov);
	}
	if (bl_cov > 0.0) {
		// die Blase steckt hinter der Oberfläche: nur die Kuppel schaut heraus
		erg += vec4(glutfarbe(bl_heiss), 1.0) * bl_cov * (1.0 - erg.a);
	}

	vec3 licht = vec3(0.0);
	// ---- Schein nach oben und zur Seite, wird nur dazugezählt
	if (erg.a < 1.0) {
		float hoch = max(-y, 0.0);
		float seite = max(-rand, 0.0);
		float hof = exp(-hoch / 26.0) * 0.30 + exp(-hoch / 7.0) * 0.22;
		hof *= smoothstep(-64.0, 14.0, rand) * exp(-seite / 30.0) * (1.0 - smoothstep(66.0, 106.0, hoch));
		// Hitze flackert
		hof *= 0.80 + 0.28 * rausch(vec2(welt.x / 46.0, TIME * 0.8)) + 0.22 * rausch(vec2(welt.x / 19.0 + 9.0, welt.y / 34.0 + TIME * 1.5));
		// neben dem Becken nur auf Höhe der Oberfläche und darüber
		hof *= mix(0.4, 1.0, smoothstep(-26.0, 22.0, rand)) * exp(-max(y, 0.0) / 24.0);
		vec3 schein = mix(lin(orange.rgb), lin(gelb.rgb), 0.25 * exp(-hoch / 10.0)) * hof;
		// Funken steigen auf
		if (rand > 4.0 && y < 0.0) {
			vec2 fz = vec2(welt.x / 26.0, (welt.y + TIME * 21.0) / 46.0);
			fz.y += zufall(vec2(floor(fz.x), 41.0)) * 7.0;
			vec2 fi = floor(fz);
			float h = zufall(fi + 13.0);
			if (h > 0.62) {
				vec2 m = vec2(0.3 + 0.4 * zufall(fi + 2.0) + 0.16 * sin(TIME * 1.7 + h * 30.0), 0.5);
				float l = length((fz - fi - m) * vec2(26.0, 46.0));
				float gr = mix(0.7, 1.5, zufall(fi + 31.0));
				float f = clamp((gr - l) / px + 0.5, 0.0, 1.0) + 0.22 * exp(-l / 2.6);
				schein += lin(gelb.rgb) * 1.5 * f * (1.0 - smoothstep(18.0, 84.0, hoch)) * (0.65 + 0.35 * sin(TIME * 9.0 + h * 50.0));
			}
		}
		licht = schein * (1.0 - erg.a);
	}
	// hier wird nichts abgedunkelt: Lava leuchtet auch bei düsterer Stimmung
	// Der Schein wird addiert. Ohne HDR geschieht das nicht linear: dort unverändert ausgeben, sonst wird er viel zu hell
	float da = max(erg.a, 1e-4);
	COLOR = vec4(aus(erg.rgb / da) * da + licht, erg.a);
}
