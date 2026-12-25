// Boden der Drachenwelt: dunkler Fels mit violetten und türkisen Kristalladern, Mooskissen auf der
// Oberkante. Unterseiten (Decken, hängende Säulen) haben Moosfäden mit leuchtenden Spitzen und
// fangen das Dämmerlicht von unten ein. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/boden.gdshaderinc"
#include "res://shaders/welt/boden_stein.gdshaderinc"

uniform vec4 kristall_a : source_color = vec4(0.25, 0.95, 0.95, 1.0);
uniform vec4 kristall_b : source_color = vec4(0.74, 0.36, 1.0, 1.0);
uniform vec4 moos_kuehl : source_color = vec4(0.22, 0.58, 0.56, 1.0);

const float RA = 0.26;
const float RI = 0.20;
const float KISSEN = 15.0;

void vertex() {
	welt = VERTEX;
}

// Moosfarbe: violett aus der Farbwelt, stellenweise ins Türkise
vec3 moos(vec2 w, float hell) {
	vec3 a = mix(lin(farbe_oben.rgb), lin(farbe_oben_hell.rgb), hell);
	vec3 b = lin(moos_kuehl.rgb) * mix(0.75, 1.9, hell);
	a = mix(a, b, smoothstep(0.40, 0.72, rausch(vec2(w.x / 74.0, w.y / 160.0 + 5.0))) * 0.85);
	// Filz
	return a * (0.68 + 0.40 * rausch(w / 1.4) + 0.24 * rausch(w / 3.6));
}

void fragment() {
	vec2 p = welt / T;
	float pxw = max(fwidth(welt.x), 0.05);
	vec3 k = kante(p, RA, RI);
	float sd = k.x * T;
	vec2 g = k.yz;
	ivec2 zc = ivec2(floor(p));
	int nb = (p.x - floor(p.x)) < 0.5 ? -1 : 1;
	vec4 ok0 = oberkante(zc);
	vec4 ok1 = oberkante(zc + ivec2(nb, 0));
	float dy = ok0.w > 0.5 ? welt.y - ok0.x : -999.0;
	vec4 erg = vec4(0.0);
	vec3 glut = vec3(0.0);
	// unebene Felskante an Seiten und unten, die Trittkante bleibt gerade
	float uneben = abs(sd) < 6.0 ? (rausch(welt / 8.0) - 0.4) * 2.6 * (1.0 - smoothstep(0.2, 0.7, -g.y)) : 0.0;
	float sdf = sd + uneben;

	// Verlauf für die Kristalladern; hier draußen, damit die Ableitungen stimmen
	float ader = 99.0;
	vec2 schub = vec2(0.0);
	if (sd < 8.0) {
		schub = vec2(rausch(welt / 30.0), rausch(welt / 30.0 + 7.0)) - 0.5;
		vec2 vw = welt + schub.yx * 46.0;
		float feld = rausch(vw / 105.0 + 11.0) * 0.8 + rausch(vw / 44.0 + 5.0) * 0.2;
		// durch die Steigung geteilt: echter Abstand in Pixeln, sonst wird die Ader stellenweise zum Klumpen
		ader = abs(feld - 0.5) / max(length(vec2(dFdx(feld), dFdy(feld))) / pxw, 0.0035);
	}

	// ---- Fels
	if (sdf < pxw) {
		float boden = clamp(0.5 - sdf / pxw, 0.0, 1.0);
		vec4 gb = grob(p);
		float tiefe = max(-sd, (gb.g * 6.0 - 0.5) * T);
		vec4 b = brocken(welt + schub * 24.0, 82.0, 1.5, 14.0);
		vec3 a = mix(lin(farbe_erde.rgb) * 1.18, lin(farbe_erde_dunkel.rgb), b.w * 0.8);
		a *= mix(vec3(0.88, 1.0, 1.10), vec3(1.12, 0.94, 1.04), fract(b.w * 5.7));
		// Schichtung und Korn
		float schicht = sin(welt.y / 5.5 + schub.x * 8.0 + b.w * 6.0);
		vec3 rs = rausch_steig(welt / 8.0 + 31.0);
		a *= 0.76 + 0.18 * rs.x + 0.12 * rausch(welt / 19.0) + 0.20 * rausch(welt / 1.7) + 0.05 * schicht;
		float wulst = 1.0 - smoothstep(0.0, 17.0, b.z);
		vec3 n = normalize(vec3(b.xy * wulst * wulst * 0.95 + rs.yz * 0.16 + vec2(0.0, schicht * 0.07), 1.0));
		float randnah = 1.0 - smoothstep(0.0, KISSEN, -sdf);
		n = normalize(mix(n, kissen(g, randnah), randnah * 0.85));
		float ao = mix(0.42, 1.0, smoothstep(-1.0, 5.5, b.z));
		if (dy > 0.0 && dy < 40.0) {
			ao *= mix(0.50, 1.0, smoothstep(16.0, 36.0, dy));
		}
		float innen = smoothstep(10.0, 150.0, tiefe);
		a *= mix(vec3(1.0), vec3(0.60, 0.54, 0.74), innen);
		vec3 c = beleuchte(a, n, ao);
		c += a * glanz(n, 14.0) * 0.45;
		// Unterseiten: warmes Dämmerlicht von unten, damit Decken nicht absaufen
		c += (a * 0.9 + 0.012) * vec3(1.25, 0.46, 0.62) * max(n.y, 0.0) * randnah * 0.95;
		// heller Randschein
		c += lin(farbe_oben.rgb) * (1.0 - smoothstep(0.0, 2.6, -sdf)) * 0.22;

		// Kristalladern: verzogene Linien, die mal dicker, mal dünner werden und wieder verschwinden
		float staerke = smoothstep(0.34, 0.66, rausch(welt / 61.0 + 23.0));
		staerke *= smoothstep(3.0, 13.0, -sdf) * (dy > 0.0 ? smoothstep(18.0, 36.0, dy) : 1.0);
		float breite = 4.6 * staerke;
		if (staerke > 0.02) {
			vec3 kf = mix(lin(kristall_a.rgb), lin(kristall_b.rgb), smoothstep(0.42, 0.58, rausch(welt / 130.0 + 77.0)));
			float puls = 0.78 + 0.22 * sin(TIME * 0.9 + welt.x * 0.013 + welt.y * 0.02);
			if (ader < breite + 1.5) {
				// geschliffene Flächen: jede Facette hat ihre eigene Neigung
				vec4 fa = brocken(welt * vec2(1.0, 0.8) + 300.0, 7.5, 1.0, 0.7);
				float kc = clamp((breite - ader) / max(pxw, 0.6) + 0.5, 0.0, 1.0);
				vec2 neig = hash22(vec2(fa.w * 91.0, 3.0)) * 2.0 - 1.0;
				vec3 fn = normalize(vec3(neig * 0.9, 0.8));
				float fl = max(dot(fn, normalize(LICHT)), 0.0);
				vec3 kc3 = kf * (0.20 + 0.95 * fl) + vec3(0.75, 0.85, 1.0) * pow(fl, 14.0) * 0.28;
				kc3 *= mix(1.35, 0.8, smoothstep(0.0, 1.6, fa.z));
				c = mix(c, kc3 * 0.45, kc);
				float funkel = pow(max(sin(TIME * 1.3 + fa.w * 60.0), 0.0), 22.0);
				glut += (kc3 * 0.75 * puls + vec3(0.9, 1.0, 1.1) * funkel * 0.8) * kc;
			}
			// die Ader liegt in einer Rinne und färbt den Stein ringsum
			float ab = max(ader - breite, 0.0);
			c *= 1.0 - 0.45 * exp(-ab / 1.6) * step(breite, ader) * staerke;
			glut += kf * exp(-ab / 7.5) * step(breite, ader) * staerke * puls * 0.17;
		}
		// Lavaschein
		c += (a * 2.6 + 0.03) * vec3(2.4, 0.72, 0.14) * gb.b * gb.b * (0.85 + 0.15 * sin(TIME * 1.7 + welt.x * 0.01));
		erg = vec4(c * boden, boden);
		glut *= boden;
	}

	// ---- Moosfäden an Unterseiten
	if (fest(zc) < 0.5) {
		float du = welt.y - float(zc.y) * T;
		if (du < 30.0) {
			for (int lage = 0; lage < 2; lage++) {
				float fl = float(lage);
				vec3 n;
				vec4 ha = haenger(welt, zc, nb, 13.0 - fl * 3.5, 4.0, 27.0 - fl * 13.0, 1.9 + fl * 0.8, 31.0 + fl * 7.0, pxw, n);
				if (ha.x > 0.0) {
					vec3 a = moos(welt, 0.12 + fl * 0.22) * mix(0.55, 1.05, ha.w);
					vec3 c = beleuchte(a, n, 1.0);
					// manche Fäden tragen ein Leuchttröpfchen
					float tropf = lage == 0 && ha.y > 0.55 ? smoothstep(0.80, 0.92, ha.w) : 0.0;
					vec3 lf = lin(ha.z < 0.5 ? kristall_a.rgb : kristall_b.rgb);
					c = mix(c, lf * 0.6, tropf);
					erg = ueber(vec4(c * ha.x, ha.x), erg);
					glut = glut * (1.0 - ha.x) + lf * tropf * ha.x * (0.75 + 0.35 * sin(TIME * 1.4 + ha.z * 40.0));
				}
			}
		}
	}
	// Moospolster direkt an der Unterkante, damit die Fäden aus etwas herauswachsen
	if (sd < pxw && g.y > 0.5 && dy != 0.0) {
		float hoch = lappen(welt.x + 9.0, 1.5, 1.0, 5.5, 15.0, 9.3);
		float cov = clamp((hoch + sd) / pxw + 0.5, 0.0, 1.0) * clamp(0.5 - sd / pxw, 0.0, 1.0) * smoothstep(0.55, 0.85, g.y);
		vec3 c = moos(welt, 0.10) * mix(vec3(0.62, 0.52, 0.78), vec3(1.15, 0.72, 0.86), smoothstep(-6.0, 0.0, sd));
		erg = ueber(vec4(c * cov, cov), erg);
		glut *= 1.0 - cov;
	}

	// ---- Moosdecke
	if (dy >= -1.0 && dy < 32.0 && sd < pxw) {
		float ub = lappen(welt.x, 8.5, 3.0, 15.0, 16.0, 6.1) * an_wand(welt, zc, nb, ok0, ok1) + (rausch(vec2(welt.x / 1.6, 3.0)) - 0.5) * 2.0;
		float cov = clamp((ub - dy) / pxw + 0.5, 0.0, 1.0) * clamp(0.5 - sd / pxw, 0.0, 1.0);
		float t = clamp(dy / ub, 0.0, 1.0);
		vec3 a = moos(welt, mix(0.72, 0.0, smoothstep(0.0, 0.75, t)));
		vec3 n = normalize(kissen(g, 1.0 + sd / 12.0) + vec3((rausch(welt / 4.0) - 0.5) * 0.7, smoothstep(0.5, 1.0, t) * 0.9, 0.0));
		vec3 c = beleuchte(a, n, 1.0);
		erg = ueber(vec4(c * cov, cov), erg);
		glut *= 1.0 - cov;
	}
	// ---- Mooskissen stehen über die Kante
	float dy1 = ok1.w > 0.5 ? welt.y - ok1.x : -999.0;
	if ((dy > -12.0 && dy < 11.0) || (dy1 > -12.0 && dy1 < 11.0)) {
		vec2 fw = welt + (vec2(rausch(welt / 1.5), rausch(welt / 1.5 + 9.0)) - 0.5) * 2.0;
		for (int lage = 0; lage < 2; lage++) {
			float fl = float(lage);
			vec3 n;
			vec4 bu = buckel(fw, zc.x, nb, ok0, ok1, 15.0 - fl * 4.0, 5.0 - fl, 13.0 - fl * 4.0, 0.72 - fl * 0.12, 15.0 + fl * 9.0, max(pxw, 0.7), n);
			if (bu.x > 0.0) {
				float unten = smoothstep(-1.0, -0.35, bu.w);
				vec3 a = moos(welt, (0.18 + fl * 0.30) + 0.38 * max(bu.w, 0.0)) * mix(0.9, 1.1, bu.y);
				vec3 c = beleuchte(a, n, 0.45 + 0.55 * unten);
				float cov = bu.x * smoothstep(-1.0, -0.7, bu.w);
				erg = ueber(vec4(c * cov, cov), erg);
				glut *= 1.0 - cov;
			}
		}
		// winzige Leuchtsporen im Moos
		vec2 si = floor(welt / 9.0);
		vec4 h = hash42(si + 7.0);
		if (h.w > 0.80 && dy > -5.0) {
			float l = length(welt - (si + 0.25 + 0.5 * h.xy) * 9.0);
			vec3 lf = lin(h.z < 0.6 ? kristall_a.rgb : kristall_b.rgb);
			glut += lf * (clamp((1.1 - l) / pxw + 0.5, 0.0, 1.0) * 1.0 + exp(-l / 1.8) * 0.25) * (0.55 + 0.45 * sin(TIME * 1.1 + h.x * 40.0)) * erg.a;
		}
	}

	// ---- Plattform
	if (brett_zelle(zc)) {
		erg = ueber(brett_stein(welt, zc, vec4(mix(lin(kristall_a.rgb), lin(kristall_b.rgb), step(0.5, hash12(vec2(zc) + 4.0))), 0.45), pxw), erg);
	}

	vec3 gerade = erg.rgb / max(erg.a, 1e-4);
	gerade = aus(stimmung_farbe(gerade) + glut / max(erg.a, 1e-4));
	COLOR = vec4(gerade * erg.a, erg.a);
}
