shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Erzeuger: nahtlos wiederholbarer Hügelstreifen aus weichen Buckeln (Filz/Knete).
// Ausgabe als Lichtkanäle: R = direktes Licht (mit Glanz), G = Umgebung/Mulden,
// B = Farbton des Buckels (0..1), A = Deckung.

#include "res://shaders/hintergrund/werkzeug/sdf.gdshaderinc"

uniform vec4 huegel_a[48];   // x, y, z, Farbton
uniform vec4 huegel_b[48];   // Halbachsen x, y, z, Beulen-Stärke
uniform int huegel_anzahl = 0;
uniform float periode = 2048.0;
uniform float boden_y = -300.0;
uniform float verschmelzen = 60.0;
uniform float beulen = 64.0;          // Größe der Knet-Beulen (periode/beulen ganzzahlig!)
uniform float beulen_staerke = 0.0;
uniform float glanz = 0.35;
uniform int form = 0;                 // 0 runde Buckel, 1 Berge (gerundete Kegel)
uniform float schnee_ab = 100000.0;   // ab dieser Höhe Schneekappen (Farbton 1), nur auf nach oben zeigenden Flächen
uniform float risse = 0.0;            // > 0: glühende Risse (Farbton 1) in dunklem Gestein (Farbton bis 0.4)

float buckel(vec3 p, int i) {
	vec4 a = huegel_a[i];
	vec3 q = p - a.xyz;
	q.x -= periode * round(q.x / periode);
	vec3 r = huegel_b[i].xyz;
	if (form == 1) {
		// Berg: hohes Ellipsoid, nach oben schmaler (weiche Zuckerhut-Form, oben rund)
		float k = 1.0 + 0.75 * clamp((q.y + r.y * 0.2) / (r.y * 1.2), 0.0, 1.0);
		return sd_ellipsoid(vec3(q.x * k, q.y, q.z * k), r) / (k * 1.15);
	}
	return sd_ellipsoid(q, r);
}

float karte(vec3 p) {
	// Boden nur bis ein Stück hinter die Buckel, sonst sieht man ihn bis zum Horizont
	float d = smax(p.y - boden_y, -(p.z + 170.0), 40.0);
	for (int i = 0; i < huegel_anzahl; i++) {
		d = smin(d, buckel(p, i), verschmelzen);
	}
	if (beulen_staerke > 0.0) {
		vec3 q = p / beulen;
		d += (fbm_periodisch(q, periode / beulen, 3) - 0.5) * beulen * beulen_staerke;
	}
	return d;
}

float farbton(vec3 p) {
	float summe = 0.0;
	float gewicht = 0.0;
	for (int i = 0; i < huegel_anzahl; i++) {
		float w = exp(-max(buckel(p, i), 0.0) * 0.08) + 1e-4;
		w *= w;
		summe += huegel_a[i].w * w;
		gewicht += w;
	}
	// Boden zählt mit Farbton 0.5
	float wb = exp(-max(p.y - boden_y, 0.0) * 0.08) * 0.3;
	summe += 0.5 * wb;
	gewicht += wb;
	return summe / gewicht;
}

#include "res://shaders/hintergrund/werkzeug/raymarch.gdshaderinc"

void fragment() {
	vec2 pix0 = kachel_pos + UV * kachel_groesse - 0.5;
	vec3 summe = vec3(0.0);
	float deck = 0.0;
	int n = unterproben;
	vec3 l = normalize(LICHT);
	for (int j = 0; j < n; j++) {
		for (int i = 0; i < n; i++) {
			vec2 pix = pix0 + (vec2(float(i), float(j)) + 0.5) / float(n);
			vec2 w = welt_punkt(pix);
			vec3 ro;
			vec3 rd;
			strahl(w, 1500.0, ro, rd);
			float t = marsch(ro, rd, 4000.0);
			if (t > 0.0) {
				vec3 p = ro + rd * t;
				vec3 nr = normale(p, 0.8);
				float nv = clamp(dot(nr, -rd), 0.0, 1.0);
				// Filz: weiches Umwickeln des Lichts
				float dif = clamp((dot(nr, l) + 0.3) / 1.3, 0.0, 1.0);
				float sch = schatten(p + nr * 2.0, l, 2.0, 900.0, 7.0);
				float ao = verdeckung(p, nr, 40.0);
				float direkt = dif * sch;
				// Glanz der Filzfasern an nach oben zeigenden Kanten
				float sheen = pow(1.0 - nv, 3.0) * smoothstep(-0.1, 0.7, nr.y) * mix(0.4, 1.0, sch);
				float r = clamp(direkt * 0.85 + sheen * glanz, 0.0, 1.0);
				float g = ao * (0.45 + 0.55 * clamp(nr.y * 0.5 + 0.5, 0.0, 1.0));
				float ton = farbton(p);
				if (schnee_ab < 99999.0) {
					float rand = (fbm_periodisch(p / 40.0, periode / 40.0, 2) - 0.5) * 70.0;
					float kappe = smoothstep(schnee_ab - 18.0, schnee_ab + 6.0, p.y + rand) * smoothstep(0.05, 0.4, nr.y);
					ton = mix(ton * 0.45, 1.0, kappe);
				}
				if (risse > 0.0) {
					float n = fbm_periodisch(p / 55.0, periode / 55.0, 3);
					float riss = 1.0 - smoothstep(0.0, 0.035 * risse, abs(n - 0.5));
					riss *= smoothstep(0.2, -0.3, nr.y + 0.3) + 0.6;   // an steilen Flanken mehr
					ton = max(ton * 0.4, clamp(riss, 0.0, 1.0));
				}
				summe += vec3(r, g, ton);
				deck += 1.0;
			}
		}
	}
	float a = deck / float(n * n);
	vec3 c = deck > 0.0 ? summe / deck : vec3(0.0);
	COLOR = vec4(c, a);
}
