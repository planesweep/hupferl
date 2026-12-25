// Boden der Schneewelt: gefrorener blauer Filzboden mit Eislinsen und Reif an den Wänden,
// dicke weiche Schneedecke mit Glitzern, Eiszapfen unter Decken, Holzbretter mit Schneehaube. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/boden.gdshaderinc"
#include "res://shaders/welt/boden_teile.gdshaderinc"

const float RA = 0.30;       // Radius der Außenecken in Kacheln
const float RI = 0.22;       // Radius der Innenecken in Kacheln
const float KISSEN = 15.0;   // Breite der gerundeten Kante in Pixeln
const float UEBER = 4.0;     // so weit quillt der Schnee über Kanten hinaus (Pixel)

void vertex() {
	welt = VERTEX;
}

// ---------------------------------------------------------------- Schnee

// Schneehöhe über der Oberkante in Pixeln: weiche runde Hügel. ab = Steigung
float schnee_hoch(float x, out float ab) {
	const float Z = 22.0;
	float xi = floor(x / Z);
	float h = 1.0;
	ab = 0.0;
	for (int i = -1; i <= 1; i++) {
		float id = xi + float(i);
		vec2 r = hash22(vec2(id, 4.1));
		float m = (id + 0.5) * Z + (r.x - 0.5) * 7.0;
		float b = Z * mix(0.75, 1.1, r.y);
		float t = (x - m) / b;
		if (abs(t) < 1.0) {
			float a = mix(1.5, 4.0, r.y);
			float v = 1.0 - t * t;
			float hh = 1.0 + a * v * sqrt(v);
			if (hh > h) {
				h = hh;
				ab = -3.0 * a * t * sqrt(v) / b;
			}
		}
	}
	return h;
}

// Unterkante der Schneedecke unter der Oberkante in Pixeln: runde Lappen, manchmal eine Tropfnase. ab = Steigung
float schnee_unten(float x, out float ab) {
	const float Z = 17.0;
	float xi = floor(x / Z);
	float u = 18.0;
	ab = 0.0;
	for (int i = -1; i <= 1; i++) {
		float id = xi + float(i);
		vec2 h = hash22(vec2(id, 8.3));
		float m = (id + 0.5) * Z + (h.x - 0.5) * 5.0;
		float b = Z * mix(0.62, 0.95, h.y);
		float a = mix(3.0, 8.0, h.y);
		if (h.x > 0.86) {
			a += 8.0;
			b *= 0.6;
		}
		float t = (x - m) / b;
		if (abs(t) < 1.0) {
			float v = sqrt(1.0 - t * t);
			float uu = 18.0 + a * v;
			if (uu > u) {
				u = uu;
				ab = -a * t / max(v, 0.15) / b;
			}
		}
	}
	return u;
}

// Abstand zur Schneedecke einer Spalte: wächst aus dem Boden heraus, oben weiche Hügel, unten Lappen
float schnee_sd(float sd, float dy, float hoch, float ub) {
	float lage = max(-(dy + hoch), dy - ub);
	return schnitt_rund(sd - UEBER, lage, 3.0);
}

// ---------------------------------------------------------------- gefrorener Boden

vec3 eis_albedo(vec2 w) {
	vec3 hell = lin(farbe_erde.rgb);
	vec3 dunkel = lin(farbe_erde_dunkel.rgb);
	float gross = fbm3(w / 130.0);
	vec3 a = mix(hell * 1.03, dunkel, smoothstep(0.3, 0.8, gross) * 0.7);
	// gepresste Schneeschichten
	float band = sin(w.y / 13.0 + fbm3(w / 70.0 + 2.0) * 7.0);
	a *= 1.0 + smoothstep(0.55, 1.0, band) * 0.08 - smoothstep(0.6, 1.0, -band) * 0.04;
	// Filz: feine Körnung
	float korn = rausch(w / 1.8) * 0.5 + rausch(w / 4.1 + 5.0) * 0.5;
	a *= 0.92 + korn * 0.16;
	// leicht lila und türkis gefleckt
	float fleck = rausch(w / 47.0 + 21.0);
	a *= mix(vec3(0.97, 0.96, 1.05), vec3(0.98, 1.03, 1.0), fleck);
	return a;
}

// Farbe von klarem Eis (linear)
vec3 konst_eis() {
	return vec3(0.6, 0.82, 1.0);
}

vec2 drehen(vec2 d, float a) {
	return vec2(cos(a) * d.x + sin(a) * d.y, -sin(a) * d.x + cos(a) * d.y);
}

// Eislinsen: kleine, runde Sechsecke aus klarem Eis. vec4(Farbe, Deckung), n = Normale
vec4 eislinse(vec2 w, float pxw, vec3 grund, out vec3 n) {
	const float Z = 50.0;
	vec2 zi = floor(w / Z);
	vec4 h = hash42(zi + 17.0);
	n = vec3(0.0, 0.0, 1.0);
	vec4 erg = vec4(0.0);
	if (h.w < 0.2) {
		vec2 m = (zi + 0.25 + 0.5 * h.xy) * Z;
		vec2 d = drehen(w - m, h.z * 3.1416);
		d.y /= mix(0.65, 1.0, fract(h.w * 17.0));
		float r = mix(2.5, 7.5, h.y * h.y);
		const vec3 k = vec3(-0.866025404, 0.5, 0.577350269);
		vec2 q = abs(d);
		q -= 2.0 * min(dot(k.xy, q), 0.0) * k.xy;
		q -= vec2(clamp(q.x, -k.z * r, k.z * r), r);
		float sdh = length(q) * sign(q.y) - 1.6;
		float cov = clamp(0.5 - sdh / pxw, 0.0, 1.0);
		if (cov > 0.0) {
			// Facettenrand: nach außen geneigt, Mitte flach
			float u = 1.0 - smoothstep(0.0, 2.8, -sdh);
			vec2 nd = normalize(w - m + vec2(0.001));
			n = normalize(vec3(nd * u * 0.8, 1.0));
			vec3 eis = konst_eis();
			vec3 c = mix(grund * 1.08, eis, 0.45);
			// innen von oben links heller (Licht scheint durch)
			c *= 1.0 + 0.25 * clamp(dot(-nd, vec2(-0.5, -0.85)), 0.0, 1.0) * (1.0 - u);
			erg = vec4(c, cov);
		}
	}
	return erg;
}

// Eiszapfen unter Decken und Überhängen
vec4 eiszapfen(vec2 w, float pxw) {
	const float Z = 17.0;
	float xi = floor(w.x / Z);
	vec4 erg = vec4(0.0);
	for (int i = -1; i <= 1; i++) {
		float id = xi + float(i);
		vec4 h = hash42(vec2(id, 51.3));
		if (h.w > 0.64) {
			continue;
		}
		float x0 = (id + 0.2 + 0.6 * h.x) * Z;
		float sd = unter_decke(x0, w.y, RA, RI);
		if (sd < 0.0) {
			continue;
		}
		float laenge = mix(8.0, 32.0, h.z * (0.55 + 0.45 * h.z));
		float spitze = 1.3;
		float b0 = mix(3.0, 5.2, h.y) * mix(0.8, 1.1, laenge / 32.0);
		float t = clamp(sd / laenge, 0.0, 1.0);
		float breite = b0 * pow(1.0 - t, 0.9) + spitze * t;
		breite *= 1.0 + 0.09 * sin(sd * 0.9 + h.x * 9.0);
		// Ansatz unter der Decke etwas breiter
		breite += 2.2 * (1.0 - smoothstep(0.0, 4.0, sd));
		float dx = w.x - x0;
		float d = sd < laenge - spitze ? abs(dx) - breite : 99.0;
		d = min(d, length(vec2(dx, sd - (laenge - spitze))) - spitze);
		float cov = clamp(0.5 - d / pxw, 0.0, 1.0);
		if (cov > erg.a) {
			float u = clamp(dx / max(breite, 0.4), -1.0, 1.0);
			vec3 n = normalize(vec3(u * 0.9, 0.1, sqrt(max(1.0 - u * u * 0.8, 0.05))));
			vec3 eis = konst_eis();
			vec3 c = beleuchte(eis, n, 1.0);
			// heller Lichtstreifen links, kühler Rand rechts
			float streif = exp(-pow((u + 0.42) / 0.2, 2.0)) * (0.85 + 0.15 * sin(TIME * 1.6 + x0));
			c += vec3(1.0, 1.0, 1.0) * streif * 0.75;
			c *= mix(1.0, 0.72, smoothstep(0.3, 1.0, u));
			// Spitze glänzt
			c += vec3(1.0) * exp(-dot(vec2(dx, sd - laenge + spitze), vec2(dx, sd - laenge + spitze)) / 1.5) * 0.6;
			float a = cov * 0.9;
			erg = vec4(c * a, a);
		}
	}
	return erg;
}

// ---------------------------------------------------------------- Brett "=" mit Schneehaube

vec4 brett(vec2 w, ivec2 c, float pxw) {
	vec2 l = w - vec2(c) * T;
	bool links = brett_zelle(c + ivec2(-1, 0));
	bool rechts = brett_zelle(c + ivec2(1, 0));
	const float DICKE = 23.0;
	const float RUND = 8.0;
	float sd = brett_abstand(l, links, rechts, DICKE, RUND);
	vec4 erg = vec4(0.0);
	bool in_zelle = l.x >= 0.0 && l.x < T;
	// weicher Schatten unter dem Brett
	if (in_zelle && l.y > DICKE - 3.0) {
		float sch = clamp(1.0 - (l.y - DICKE + 2.0) / 16.0, 0.0, 1.0);
		float sch_x = clamp(min(links ? 99.0 : l.x - 3.0, rechts ? 99.0 : 45.0 - l.x) / 7.0, 0.0, 1.0);
		float a = sch * sch * 0.22 * sch_x;
		erg = vec4(vec3(0.06, 0.05, 0.16) * a, a);
		// zwei kleine Eiszapfen
		for (int i = 0; i < 2; i++) {
			vec2 h = hash22(vec2(c) * 1.7 + float(i) * 5.1);
			float x0 = 10.0 + float(i) * 22.0 + h.x * 8.0;
			float laenge = mix(4.0, 11.0, h.y);
			float s = l.y - DICKE + 1.0;
			float t = clamp(s / laenge, 0.0, 1.0);
			float breite = mix(2.6, 0.7, t);
			float dx = l.x - x0;
			float d = s < laenge ? abs(dx) - breite : length(vec2(dx, s - laenge)) - 0.7;
			float cov = clamp(0.5 - d / pxw, 0.0, 1.0) * step(0.0, s) * step(0.3, h.x + h.y);
			if (cov > 0.0) {
				float u = clamp(dx / breite, -1.0, 1.0);
				vec3 cc = konst_eis() * (1.0 + exp(-pow((u + 0.4) / 0.25, 2.0)) * 0.7) * mix(1.0, 0.75, max(u, 0.0));
				erg = ueber(vec4(cc * cov * 0.9, cov * 0.9), erg);
			}
		}
	}
	if (sd < pxw && in_zelle) {
		float cov = clamp(0.5 - sd / pxw, 0.0, 1.0);
		bool fuge_l = links && hash12(vec2(c) + 0.5) < 0.4;
		bool fuge_r = rechts && hash12(vec2(c + ivec2(1, 0)) + 0.5) < 0.4;
		float seed = hash12(vec2(float(c.x) * 0.37 + float(c.y), 3.0));
		vec3 holz = lin(farbe_brett.rgb);
		vec3 dunkel = lin(farbe_brett_dunkel.rgb);
		float yy = l.y + sin(w.x / 31.0 + float(c.y)) * 2.2 + rausch(vec2(w.x / 14.0, float(c.y))) * 2.5;
		float linien = smoothstep(0.55, 1.0, 0.5 + 0.5 * sin(yy * 1.7));
		vec3 a = mix(holz * 1.04, holz * 0.8, linien * 0.6);
		a = mix(a, dunkel, smoothstep(0.55, 1.0, rausch(vec2(w.x / 40.0, l.y / 6.0 + float(c.y) * 3.0))) * 0.35);
		a *= mix(1.06, 0.72, smoothstep(4.0, DICKE, l.y));
		vec2 ast = vec2(8.0 + fract(seed * 13.0) * 32.0, 14.0);
		float ad = length((l - ast) * vec2(0.55, 1.25));
		if (seed > 0.5) {
			a = mix(a, dunkel * 0.85, (1.0 - smoothstep(1.2, 3.0, ad)) * 0.85);
		}
		float oben_ab = l.y;
		float unten_ab = DICKE - l.y;
		float ende = min(links ? 99.0 : l.x, rechts ? 99.0 : T - l.x);
		vec2 gd = oben_ab < unten_ab ? vec2(0.0, -1.0) : vec2(0.0, 1.0);
		float rab = min(oben_ab, unten_ab);
		if (ende < rab) {
			gd = vec2((links || !rechts && l.x > 24.0) ? 1.0 : -1.0, 0.0);
			rab = ende;
		}
		vec3 n = kissen(gd, 1.0 - rab / 6.0);
		float fx = fuge_l && l.x < 24.0 ? l.x : (fuge_r ? l.x - T : 99.0);
		float rille = 1.0 - smoothstep(0.4, 1.6, abs(fx));
		vec3 lc = beleuchte(a, n, 1.0 - rille * 0.6);
		lc += holz * glanz(n, 16.0) * 0.1;
		erg = ueber(vec4(lc * cov, cov), erg);
	}
	// Schneehaube: liegt oben auf, quillt an den Enden etwas über
	float hab;
	float hb = (schnee_hoch(w.x, hab) - 1.0) * 0.7 + 0.8;
	float uab;
	float ubb = 9.5 + (schnee_unten(w.x, uab) - 18.0) * 0.6;
	float s = schnitt_rund(sd - 2.5, max(-(l.y + hb), l.y - ubb), 2.5);
	if (s < pxw) {
		float cov = clamp(0.5 - s / pxw, 0.0, 1.0);
		float kt = 1.0 - smoothstep(0.0, 4.0, l.y + hb);
		float kb = smoothstep(-4.0, 0.0, l.y - ubb);
		float ks = smoothstep(-4.0, 0.0, sd - 2.5) * (links && rechts ? 0.0 : 1.0);
		float sx = links ? 1.0 : (rechts ? -1.0 : sign(l.x - 24.0));
		vec2 n2 = vec2(-hab * 0.55 * kt - uab * 0.5 * kb + sx * ks, -kt + kb);
		vec3 n = normalize(vec3(n2 * 0.85, 1.0));
		vec3 weiss = lin(farbe_oben.rgb) * 0.95;
		vec3 alb = mix(weiss, weiss * vec3(0.8, 0.86, 1.0), smoothstep(1.0, ubb, l.y));
		vec3 sc = beleuchte(alb, n, 1.0);
		sc += vec3(1.0) * glitzern(w, 8.0, 0.08, 7.7) * 1.4;
		erg = ueber(vec4(sc * cov, cov), erg);
	}
	return erg;
}

// ---------------------------------------------------------------- Hauptteil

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
	float dy0 = ok0.w > 0.5 ? welt.y - ok0.x : -999.0;
	float dy1 = ok1.w > 0.5 ? welt.y - ok1.x : -999.0;
	// Nachbarspalte höher: ihr Schnee quillt über (Überhang), am Fuß ihrer Wand liegt eine Wehe.
	// Nachbarspalte tiefer: ihr Schnee endet rund an unserer Wand.
	bool nachbar_hoeher = ok1.w > 0.5 && (ok0.w < 0.5 || ok1.x < ok0.x - 0.5);
	bool nachbar_tiefer = ok0.w > 0.5 && ok1.w > 0.5 && ok1.x > ok0.x + 0.5;
	float zur_wand = abs(welt.x - (float(zc.x) + (nb > 0 ? 1.0 : 0.0)) * T);
	float hab;
	float hoch = schnee_hoch(welt.x, hab);
	float wehe = 5.5;
	float uab;
	float ub = schnee_unten(welt.x, uab);
	vec4 erg = vec4(0.0);

	// Filzflaum an Seiten und unten: die Kante franst ganz leicht aus
	float flaum = (rausch(welt / 1.5) - 0.5) * 1.1 * (1.0 - smoothstep(0.2, 0.7, -g.y));
	float sdf = sd + flaum;

	// ---- unter Decken und Überhängen: Eiszapfen
	if (fest(zc) < 0.5 && (fest(zc + ivec2(0, -1)) > 0.5 || fest(zc + ivec2(0, -2)) > 0.5)) {
		erg = eiszapfen(welt, pxw);
	}

	// ---- Bodenmasse
	if (sdf < pxw) {
		float boden = clamp(0.5 - sdf / pxw, 0.0, 1.0);
		vec4 gb = grob(p);
		float tiefe = max(-sd, (gb.g * 6.0 - 0.5) * T);
		vec3 a = eis_albedo(welt);
		float randnah = 1.0 - smoothstep(0.0, KISSEN, -sd);
		a = mix(a, lin(farbe_kante.rgb), randnah * 0.3 * (1.0 - smoothstep(0.3, 0.8, -g.y)));
		vec3 n = kissen(g, randnah);
		// große, weiche Beulen
		vec3 bs = bausch(welt + vec2(rausch(welt / 29.0), rausch(welt / 29.0 + 3.0)) * 14.0, 64.0, 5.0);
		n = normalize(n + vec3(bs.yz * 0.22 * bs.x, 0.0) * smoothstep(8.0, 30.0, -sd));
		float ao = mix(0.9, 1.0, bs.x);
		// Reif an den Wänden
		float wand = smoothstep(0.5, 0.8, abs(g.x)) * (1.0 - smoothstep(1.5, 7.0, -sd));
		float reif = (0.35 + 0.65 * smoothstep(0.35, 0.8, fbm3(welt / 7.0))) * wand;
		a = mix(a, vec3(0.84, 0.9, 1.0), reif * 0.4);
		// Eislinsen und seltene Steinchen, nicht direkt am Rand
		float rand_ok = smoothstep(7.0, 16.0, -sd);
		vec3 ln;
		vec4 li = eislinse(welt, pxw, a, ln);
		li.a *= rand_ok;
		a = mix(a, li.rgb, li.a);
		n = normalize(mix(n, ln, li.a));
		vec3 sn;
		float kontakt;
		vec4 st = steinchen(welt, pxw, 46.0, 0.16, 3.5, 8.0, 9.0, sn, kontakt);
		st.a *= rand_ok * (1.0 - li.a);
		vec3 stf = st.x < 0.4 ? vec3(0.40, 0.42, 0.52) : (st.x < 0.75 ? vec3(0.52, 0.53, 0.6) : vec3(0.34, 0.33, 0.44));
		stf *= (0.88 + 0.2 * rausch(welt / 1.9)) * (1.0 - st.z * 0.3);
		a = mix(a, stf, st.a);
		n = normalize(mix(n, sn, st.a));
		ao *= mix(mix(1.0, kontakt, rand_ok), 1.0, st.a);
		// Schatten der Schneedecke auf dem Boden darunter
		if (dy0 > 0.0 && dy0 < ub + 10.0) {
			float s = clamp((dy0 - ub) / 10.0, 0.0, 1.0);
			ao *= mix(0.55, 1.0, s * s);
		}
		// Schatten nach innen: tiefer = dunkler und kühler
		float innen = smoothstep(10.0, 140.0, tiefe);
		a *= mix(vec3(1.0), vec3(0.64, 0.6, 0.86), innen);
		// Unterseiten liegen im Schatten
		a *= mix(vec3(1.0), vec3(0.62, 0.6, 0.9), unterseite(p, sd, RA, RI));
		vec3 c = beleuchte(a, n, ao);
		c += vec3(1.0) * glanz(n, 26.0) * 0.5 * li.a;
		c += vec3(1.0) * glitzern(welt, 11.0, 0.05, 2.0) * reif * 1.2;
		// heller Randschein
		c += lin(farbe_erde.rgb) * (1.0 - smoothstep(0.0, 2.5, -sd)) * 0.35;
		erg = ueber(vec4(c * boden, boden), erg);
	}

	// ---- Schneedecke
	float hoch0 = hoch;
	if (nachbar_hoeher && ok0.w > 0.5) {
		// gewölbt wie ein an die Wand gedrücktes Kissen
		float t = clamp(zur_wand / 15.0, 0.0, 1.0);
		hoch0 += wehe * sqrt(1.0 - t * t);
	}
	float s0 = dy0 > -40.0 && dy0 < 40.0 ? schnee_sd(sd, dy0, hoch0, ub) : 99.0;
	// runder Abschluss an der Wand: auf beiden Seiten der Spaltengrenze gleich, damit er stetig bleibt
	if (nachbar_hoeher && ok0.w > 0.5) {
		s0 = schnitt_rund(s0, -zur_wand - 4.0, 9.0);
	}
	float s1 = 99.0;
	if (dy1 > -40.0 && dy1 < 40.0) {
		if (nachbar_hoeher) {
			s1 = schnee_sd(sd, dy1, hoch, ub);
		} else if (nachbar_tiefer) {
			s1 = schnitt_rund(schnee_sd(sd, dy1, hoch + wehe, ub), zur_wand - 4.0, 9.0);
		}
	}
	float ss = min(s0, s1);
	if (ss < pxw) {
		float dy = s0 <= s1 ? dy0 : dy1;
		float hoch_hier = s0 <= s1 ? hoch0 : hoch;
		float cov = clamp(0.5 - ss / pxw, 0.0, 1.0);
		// Kissen: oben nach oben gewölbt, unten nach unten, an Überhängen zur Seite
		float kt = 1.0 - smoothstep(0.0, 8.0, dy + hoch_hier);
		float kb = smoothstep(-8.0, 0.0, dy - ub);
		float ks = smoothstep(-6.0, 0.0, sd - UEBER) * smoothstep(0.3, 0.7, abs(g.x));
		vec2 n2 = vec2(-hab * kt - uab * kb + g.x * ks, -kt * 0.9 + kb);
		vec3 n = normalize(vec3(n2 * 0.85, 1.0));
		vec3 weiss = lin(farbe_oben.rgb) * 0.95;
		float tief = smoothstep(2.0, ub + 2.0, dy);
		vec3 alb = mix(weiss, weiss * vec3(0.74, 0.82, 1.0), tief * tief);
		alb *= 0.96 + 0.06 * rausch(welt / 2.2);
		vec3 sc = beleuchte(alb, n, 1.0);
		// Licht fällt durch den Schnee: Schatten bleiben hell und bläulich
		sc = mix(sc, alb * vec3(0.78, 0.86, 1.05), 0.25);
		// heller Saum oben und Glitzern
		sc += weiss * (1.0 - smoothstep(0.0, 2.5, dy + hoch_hier)) * 0.22;
		sc += vec3(1.0) * glitzern(welt, 9.0, 0.07, 3.3) * 1.5 * (1.0 - tief * 0.6);
		erg = ueber(vec4(sc * cov, cov), erg);
	}

	// ---- Plattform (auch die Nachbarzelle: die Schneehaube quillt über das Ende)
	if (brett_zelle(zc)) {
		erg = ueber(brett(welt, zc, pxw), erg);
	} else if (brett_zelle(zc + ivec2(nb, 0))) {
		erg = ueber(brett(welt, zc + ivec2(nb, 0), pxw), erg);
	}

	vec3 gerade = erg.rgb / max(erg.a, 1e-4);
	gerade = aus(stimmung_farbe(gerade));
	COLOR = vec4(gerade * erg.a, erg.a);
}
