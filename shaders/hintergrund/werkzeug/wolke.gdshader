shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Erzeuger: eine Watte-Wolke aus Kugeln, per Raymarching beleuchtet.
// Ausgabe als Lichtkanäle (im Spiel eingefärbt): R = direktes Licht, G = Umgebung/Mulden,
// B = heller Rand, A = Deckung.

#include "res://shaders/hintergrund/werkzeug/sdf.gdshaderinc"

uniform vec4 puffs[40];
uniform int puff_anzahl = 0;
uniform float unterkante = -1000.0;   // flache Unterseite
uniform float beulen = 16.0;           // Größe der Blumenkohl-Beulen
uniform float beulen_staerke = 0.2;
uniform float weich = 0.3;            // wie stark die Kugeln verschmelzen

float karte(vec3 p) {
	float d = 1e9;
	for (int i = 0; i < puff_anzahl; i++) {
		vec4 k = puffs[i];
		d = smin(d, length(p - k.xyz) - k.w, k.w * weich);
	}
	d = smax(d, unterkante - p.y, 18.0);
	d += (fbm(p / beulen, 2) - 0.5) * beulen * beulen_staerke;
	return d;
}

#include "res://shaders/hintergrund/werkzeug/raymarch.gdshaderinc"

void fragment() {
	vec2 pix0 = kachel_pos + UV * kachel_groesse - 0.5;
	vec4 summe = vec4(0.0);
	float deck_summe = 0.0;
	int n = unterproben;
	vec3 l = normalize(LICHT);
	for (int j = 0; j < n; j++) {
		for (int i = 0; i < n; i++) {
			vec2 pix = pix0 + (vec2(float(i), float(j)) + 0.5) / float(n);
			vec2 w = welt_punkt(pix);
			vec3 ro;
			vec3 rd;
			strahl(w, 900.0, ro, rd);
			float t = marsch(ro, rd, 1800.0);
			if (t > 0.0) {
				vec3 p = ro + rd * t;
				vec3 nr = normale(p, 0.6);
				float nv = clamp(dot(nr, -rd), 0.0, 1.0);
				// Watte streut Licht: weiches Umwickeln statt harter Schattengrenze
				float dif = clamp((dot(nr, l) + 0.55) / 1.55, 0.0, 1.0);
				float sch = schatten(p + nr * 4.0, l, 4.0, 600.0, 4.0);
				float direkt = dif * mix(0.25, 1.0, sch);
				float ao = verdeckung(p, nr, 26.0);
				float umg = ao * (0.55 + 0.45 * nr.y);
				// heller Rand: Gegenlicht an den Kanten, oben stärker
				float rand = pow(1.0 - nv, 2.5) * (0.6 + 0.4 * clamp(nr.y + 0.3, 0.0, 1.0));
				// weiche Watte-Kante statt harter Silhouette
				float deck = smoothstep(0.0, 0.32, nv);
				summe += vec4(direkt, umg, rand, 0.0) * deck;
				deck_summe += deck;
			}
		}
	}
	float a = deck_summe / float(n * n);
	vec3 c = deck_summe > 0.0 ? summe.rgb / deck_summe : vec3(0.0);
	COLOR = vec4(c, a);
}
