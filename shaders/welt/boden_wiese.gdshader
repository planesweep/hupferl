// Boden der Wiesenwelt: Erde mit Kieseln und Wurzeln, dichte Grasnarbe mit wehenden Halmen,
// Holzbretter als Plattformen. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/boden.gdshaderinc"

const float RA = 0.30;       // Radius der Außenecken in Kacheln
const float RI = 0.22;       // Radius der Innenecken in Kacheln
const float KISSEN = 15.0;   // Breite der gerundeten Kante in Pixeln

void vertex() {
	welt = VERTEX;
}

// ---------------------------------------------------------------- Erde

// Erdschollen: große, weiche Beulen (wie gepolstert); x = Wölbung (-1..1 je Achse), z = Falte 0..1
vec3 schollen(vec2 w) {
	const float Z = 74.0;
	vec2 zi = floor(w / Z);
	float f1 = 99.0;
	float f2 = 99.0;
	vec2 d1 = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			vec2 m = (id + 0.15 + 0.7 * hash22(id + 11.0)) * Z;
			vec2 d = w - m;
			d.y *= 1.35;
			float l = length(d);
			if (l < f1) {
				f2 = f1;
				f1 = l;
				d1 = d;
			} else if (l < f2) {
				f2 = l;
			}
		}
	}
	float falte = 1.0 - smoothstep(0.0, 14.0, f2 - f1);
	return vec3(d1 / Z, falte);
}

vec3 erde_albedo(vec2 w) {
	vec3 hell = lin(farbe_erde.rgb);
	vec3 dunkel = lin(farbe_erde_dunkel.rgb);
	float gross = fbm3(w / 120.0);
	vec3 a = mix(hell * 1.04, dunkel * 1.05, smoothstep(0.3, 0.8, gross) * 0.75);
	// weiche, wellige Schichten
	float band = sin(w.y / 17.0 + fbm3(w / 61.0 + 4.0) * 6.0);
	a *= 1.0 + band * 0.04;
	// Filz: feine Körnung in zwei Größen
	float korn = rausch(w / 1.8) * 0.5 + rausch(w / 4.3 + 9.0) * 0.5;
	a *= 0.9 + korn * 0.2;
	// rötliche und kühle Flecken
	float fleck = rausch(w / 41.0 + 51.0);
	a *= mix(vec3(1.07, 0.97, 0.92), vec3(0.95, 0.98, 1.04), fleck);
	return a;
}

// Krümel: kleine helle und dunkle Punkte
float kruemel(vec2 w, float pxw) {
	const float Z = 7.0;
	vec2 zi = floor(w / Z);
	vec4 h = hash42(zi + 91.0);
	if (h.w > 0.26) {
		return 0.0;
	}
	vec2 m = (zi + 0.2 + 0.6 * h.xy) * Z;
	float r = mix(0.8, 1.7, h.z);
	float cov = clamp((r - length(w - m)) / pxw + 0.5, 0.0, 1.0);
	return cov * (h.z > 0.45 ? -1.0 : 0.7);
}

// Kiesel: vec4(albedo, Deckung), n = Normale, kontakt = Schatten neben dem Stein (1 = keiner)
vec4 kiesel(vec2 w, float pxw, out vec3 n, out float kontakt) {
	const float Z = 30.0;
	vec2 zi = floor(w / Z);
	float best = 9.0;
	vec2 bd = vec2(0.0, -1.0);
	vec4 bh = vec4(0.0);
	float br = 6.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			vec4 h = hash42(id + 3.7);
			if (h.w > 0.36) {
				continue;
			}
			vec2 m = (id + 0.2 + 0.6 * h.xy) * Z;
			float r = mix(3.5, 12.0, h.z * h.z * h.z);
			float a = h.x * 6.2832;
			vec2 d = w - m;
			vec2 dr = vec2(cos(a) * d.x + sin(a) * d.y, -sin(a) * d.x + cos(a) * d.y);
			dr.y /= mix(0.58, 0.95, h.y);
			float l = length(dr) / r;
			l *= 1.0 + (rausch(dr / r * 1.3 + h.xy * 50.0) - 0.5) * 0.28;
			if (l < best) {
				best = l;
				bd = d;
				bh = h;
				br = r;
			}
		}
	}
	float cov = clamp((1.0 - best) * br * 0.75 / pxw + 0.5, 0.0, 1.0);
	// Kontaktschatten: unten rechts stärker, weil das Licht von oben links kommt
	vec2 dir = normalize(bd + vec2(0.001));
	float richtung = dot(dir, vec2(0.42, 0.9)) * 0.5 + 0.5;
	kontakt = 1.0 - (1.0 - smoothstep(0.92, 1.6, best)) * mix(0.2, 0.75, richtung);
	float rund = min(best, 1.0);
	vec2 nxy = dir * pow(rund, 1.6) * 0.95;
	n = vec3(nxy, sqrt(max(1.0 - dot(nxy, nxy), 0.0)));
	// Farbe: beige, Sandstein, graubraun, schiefer-violett, selten weißer Quarz
	vec3 farbe;
	float wahl = fract(bh.z * 7.0 + bh.w * 3.0);
	if (wahl < 0.3) {
		farbe = vec3(0.50, 0.42, 0.31);
	} else if (wahl < 0.52) {
		farbe = vec3(0.56, 0.37, 0.22);
	} else if (wahl < 0.76) {
		farbe = vec3(0.38, 0.33, 0.28);
	} else if (wahl < 0.93) {
		farbe = vec3(0.33, 0.29, 0.33);
	} else {
		farbe = vec3(0.66, 0.63, 0.58);
	}
	farbe *= 0.86 + 0.24 * rausch(w / 1.9 + bh.xy * 40.0);
	farbe = mix(lin(farbe_erde.rgb) * 0.9, farbe, 0.8);
	// unten etwas eingesunken: dort dunkler
	farbe *= 1.0 - smoothstep(0.2, 1.0, dir.y * rund) * 0.3;
	return vec4(farbe, cov);
}

// Wurzeln hängen unter der Grasnarbe herab. dy = Abstand unter der Oberkante in Pixeln.
vec4 wurzel(vec2 w, float dy, float pxw, out vec3 n) {
	const float Z = 23.0;
	float xi = floor(w.x / Z);
	vec4 erg = vec4(0.0);
	n = vec3(0.0, 0.0, 1.0);
	for (int i = -1; i <= 1; i++) {
		float id = xi + float(i);
		vec4 h = hash42(vec2(id, 7.3));
		if (h.w > 0.38) {
			continue;
		}
		float laenge = mix(14.0, 52.0, h.z);
		float t = (dy - 9.0) / laenge;
		if (t < 0.0 || t > 1.0) {
			continue;
		}
		float xm = (id + 0.25 + 0.5 * h.x) * Z
				+ sin(dy * mix(0.07, 0.15, h.y) + h.x * 6.0) * mix(1.5, 4.0, h.y) * t
				+ (h.y - 0.5) * 12.0 * t * t;
		float breite = mix(2.8, 0.5, sqrt(t)) * mix(0.8, 1.2, h.z);
		float cov = clamp((breite - abs(w.x - xm)) / pxw + 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.86, 1.0, t));
		if (cov > erg.a) {
			float u = clamp((w.x - xm) / max(breite, 0.3), -1.0, 1.0);
			n = vec3(u * 0.85, 0.0, sqrt(1.0 - u * u * 0.72));
			vec3 farbe = lin(farbe_erde.rgb) * vec3(1.32, 1.12, 0.92) * mix(0.85, 1.05, h.x);
			erg = vec4(farbe, cov);
		}
	}
	return erg;
}

// Wurzeln hängen unter Decken und Überhängen heraus (sd = Abstand unter der Unterkante)
vec4 haengewurzeln(vec2 w, float sd, float pxw) {
	const float Z = 27.0;
	float xi = floor(w.x / Z);
	vec4 erg = vec4(0.0);
	for (int i = -1; i <= 1; i++) {
		float id = xi + float(i);
		vec4 h = hash42(vec2(id, 31.7));
		if (h.w > 0.45) {
			continue;
		}
		float x0 = (id + 0.2 + 0.6 * h.x) * Z;
		// nur dort, wo über der Wurzel wirklich eine waagrechte Unterseite ist
		// (kante() misst nur bis eine halbe Kachel; ganz ohne Boden liefert es 0.5 und keine echte Richtung)
		vec3 kw = kante(vec2(x0, w.y) / T, RA, RI);
		if (kw.z < 0.92 || kw.x < -0.05 || kw.x > 0.47) {
			continue;
		}
		sd = kw.x * T;
		float laenge = mix(7.0, 21.0, h.z);
		float t = sd / laenge;
		float xm = x0 + sin(sd * 0.25 + h.y * 6.3) * 1.8 * t + (h.y - 0.5) * 6.0 * t * t;
		float breite = mix(2.9, 1.2, t) * mix(0.85, 1.15, h.z);
		float dx = w.x - xm;
		// runde Spitze
		float d = t < 1.0 ? abs(dx) - breite : length(vec2(dx, sd - laenge)) - breite;
		float cov = clamp(0.5 - d / pxw, 0.0, 1.0);
		if (cov > erg.a) {
			float u = clamp(dx / max(breite, 0.3), -1.0, 1.0);
			vec3 n = vec3(u * 0.85, 0.2, sqrt(max(1.0 - u * u * 0.72 - 0.04, 0.0)));
			vec3 farbe = lin(farbe_erde.rgb) * vec3(1.32, 1.12, 0.92) * mix(0.85, 1.05, h.x);
			vec3 c = beleuchte(farbe, normalize(n), mix(0.55, 1.0, t));
			erg = vec4(c, cov);
		}
	}
	return vec4(erg.rgb * erg.a, erg.a);
}

// ---------------------------------------------------------------- Gras

// Unterkante der Grasnarbe in Pixeln unter der Oberkante, mit runden Lappen
float narbe_unten(float x) {
	const float Z = 12.0;
	float xi = floor(x / Z);
	float u = 11.0;
	for (int i = -1; i <= 1; i++) {
		float id = xi + float(i);
		vec2 h = hash22(vec2(id, 1.7));
		float m = (id + 0.5) * Z + (h.x - 0.5) * 4.0;
		float b = Z * mix(0.62, 0.88, h.y);
		float t = (x - m) / b;
		if (abs(t) < 1.0) {
			u = max(u, 11.0 + mix(2.5, 7.5, h.y) * sqrt(1.0 - t * t));
		}
	}
	return u;
}

// Halme in drei Lagen, rund und weich wie Filz. Die Oberkante kommt je Halm aus seiner eigenen Spalte:
// ok0 = eigene Spalte des Pixels, ok1 = Nachbarspalte auf der nahen Seite (nb = -1 oder 1).
vec4 halme(vec2 w, int spalte, int nb, vec4 ok0, vec4 ok1, float pxw) {
	vec4 erg = vec4(0.0);
	vec3 oben = lin(farbe_oben.rgb);
	vec3 hell = lin(farbe_oben_hell.rgb);
	for (int lage = 0; lage < 3; lage++) {
		float fl = float(lage);
		float abst = 4.0 + fl * 0.7;
		float hmin = 8.0 - fl * 2.0;
		float hmax = 16.0 - fl * 3.0;
		float w0 = 2.5 + fl * 0.35;
		vec3 farbe = lage == 0 ? oben * vec3(0.58, 0.68, 0.70) : (lage == 1 ? oben * 0.95 : mix(oben, hell, 0.7));
		float xi = floor(w.x / abst);
		for (int k = -1; k <= 1; k++) {
			float id = xi + float(k);
			vec4 h = hash42(vec2(id, fl * 13.1 + 2.0));
			float xb = (id + 0.15 + 0.7 * h.x) * abst;
			int sp = int(floor(xb / T));
			vec4 ok = sp == spalte ? ok0 : (sp == spalte + nb ? ok1 : vec4(0.0));
			if (ok.w < 0.5) {
				continue;
			}
			// Abstand zur offenen Kante der eigenen Spalte: dort kürzer und nach außen geneigt
			float lx = xb - float(sp) * T;
			float dl = ok.y > 0.5 ? lx : 99.0;
			float dr = ok.z > 0.5 ? T - lx : 99.0;
			float rand = min(dl, dr);
			float aussen = dl < dr ? -1.0 : 1.0;
			float randf = smoothstep(0.0, 13.0, rand);
			float buschel = 0.6 + 0.6 * rausch(vec2(xb / 21.0, fl * 3.0));
			float hb = mix(hmin, hmax, h.y) * buschel * mix(0.55, 1.0, randf);
			float hoch = ok.x - w.y;
			float laenge = hb + 4.0;
			float s = hoch + 4.0;
			float t = s / laenge;
			if (t < 0.0 || t > 1.0) {
				continue;
			}
			float neigung = (h.z - 0.5) * 0.7 + wind(xb) * 0.28 + aussen * (1.0 - randf) * 0.55;
			float xc = xb + neigung * hb * t * t;
			// Kapsel: fast gleich breit, oben eine runde Kappe
			float bw = w0 * mix(0.85, 1.2, h.w);
			float kappe = laenge - bw;
			float breite = s < kappe ? bw * (1.0 - 0.18 * s / laenge) : sqrt(max(bw * bw - (s - kappe) * (s - kappe), 0.0)) * (1.0 - 0.18 * kappe / laenge);
			float cov = clamp((breite - abs(w.x - xc)) / pxw + 0.5, 0.0, 1.0);
			if (cov <= 0.0) {
				continue;
			}
			float u = clamp((w.x - xc) / max(breite, 0.2), -1.0, 1.0);
			float licht = 0.86 - u * 0.22 + (1.0 - smoothstep(-1.0, -0.55, u)) * 0.12;
			vec3 c = farbe * licht * mix(0.72, 1.16, t) * mix(0.9, 1.1, h.w);
			// gelbliche und bläuliche Halme gemischt
			c *= mix(vec3(1.06, 1.02, 0.86), vec3(0.94, 1.0, 1.08), h.z);
			// kleine Blüten auf manchen vorderen Halmen
			if (lage == 2 && h.w > 0.94 && t > 0.72) {
				vec3 bl = h.z < 0.33 ? vec3(1.0, 0.96, 0.88) : (h.z < 0.66 ? vec3(1.0, 0.72, 0.1) : vec3(0.96, 0.34, 0.55));
				c = mix(c, bl * 1.1, smoothstep(0.72, 0.8, t));
			}
			erg = ueber(vec4(c * cov, cov), erg);
		}
	}
	return erg;
}

// Grasnarbe (im Boden, unter der Oberkante)
vec4 narbe(vec2 w, float dy, float ub, vec2 g, float sd, float pxw) {
	vec3 oben = lin(farbe_oben.rgb);
	vec3 hell = lin(farbe_oben_hell.rgb);
	float t = clamp(dy / ub, 0.0, 1.0);
	vec3 c = mix(hell * 0.98, oben * 0.8, t * t);
	// Halmstruktur in der Narbe
	float streif = rausch(vec2(w.x / 2.3, dy / 6.0 + w.x * 0.013));
	c *= 0.88 + 0.24 * streif;
	// Lappen unten rund und dunkler
	c *= 1.0 - smoothstep(ub - 6.0, ub, dy) * 0.3;
	vec3 n = kissen(g, 1.0 - (-sd) / KISSEN);
	vec3 lc = beleuchte(c, n, 1.0);
	float cov = clamp((ub - dy) / pxw + 0.5, 0.0, 1.0);
	return vec4(lc * cov, cov);
}

// ---------------------------------------------------------------- Brett "="

vec4 brett(vec2 w, ivec2 c, float pxw) {
	vec2 l = w - vec2(c) * T;
	bool links = brett_zelle(c + ivec2(-1, 0));
	bool rechts = brett_zelle(c + ivec2(1, 0));
	const float DICKE = 23.0;
	const float RUND = 8.0;
	float sd = brett_abstand(l, links, rechts, DICKE, RUND);
	vec4 erg = vec4(0.0);
	// weicher Schatten unter dem Brett
	if (l.y > DICKE - 3.0) {
		float sch = clamp(1.0 - (l.y - DICKE + 2.0) / 16.0, 0.0, 1.0);
		float sch_x = clamp(min(links ? 99.0 : l.x - 3.0, rechts ? 99.0 : 45.0 - l.x) / 7.0, 0.0, 1.0);
		float a = sch * sch * 0.24 * sch_x;
		erg = vec4(vec3(0.06, 0.03, 0.12) * a, a);
	}
	if (sd > pxw) {
		return erg;
	}
	float cov = clamp(0.5 - sd / pxw, 0.0, 1.0);
	// Bretter unterschiedlicher Länge: Fuge an manchen Zellgrenzen
	bool fuge_l = links && hash12(vec2(c) + 0.5) < 0.4;
	bool fuge_r = rechts && hash12(vec2(c + ivec2(1, 0)) + 0.5) < 0.4;
	float seed = hash12(vec2(float(c.x) * 0.37 + float(c.y), 3.0));
	vec3 holz = lin(farbe_brett.rgb);
	vec3 dunkel = lin(farbe_brett_dunkel.rgb);
	// Maserung: feine, leicht wellige Linien entlang des Bretts
	float yy = l.y + sin(w.x / 31.0 + float(c.y)) * 2.2 + rausch(vec2(w.x / 14.0, float(c.y))) * 2.5;
	float linien = 0.5 + 0.5 * sin(yy * 1.7);
	linien = smoothstep(0.55, 1.0, linien);
	vec3 a = mix(holz * 1.04, holz * 0.8, linien * 0.6);
	a = mix(a, dunkel, smoothstep(0.55, 1.0, rausch(vec2(w.x / 40.0, l.y / 6.0 + float(c.y) * 3.0))) * 0.35);
	// von oben nach unten dunkler (Unterseite im Schatten)
	a *= mix(1.06, 0.72, smoothstep(4.0, DICKE, l.y));
	// Ast
	vec2 ast = vec2(8.0 + fract(seed * 13.0) * 32.0, 12.0);
	float ad = length((l - ast) * vec2(0.55, 1.25));
	if (seed > 0.5) {
		a = mix(a, dunkel * 0.85, (1.0 - smoothstep(1.2, 3.0, ad)) * 0.85);
		a *= 1.0 - 0.1 * (1.0 - smoothstep(3.0, 7.0, ad)) * (0.5 + 0.5 * sin(ad * 2.4));
	}
	// gerundete Kanten als Kissen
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
	// Fuge: dunkle Rille, rechts davon eine helle Kante (Licht von links)
	float fx = fuge_l && l.x < 24.0 ? l.x : (fuge_r ? l.x - T : 99.0);
	float rille = 1.0 - smoothstep(0.4, 1.6, abs(fx));
	float lichtkante = (1.0 - smoothstep(0.0, 1.2, abs(fx - 1.8))) * 0.25;
	vec3 lc = beleuchte(a, n, 1.0 - rille * 0.6) * (1.0 + lichtkante);
	// Oberseite: schmaler heller Streifen, man sieht ein wenig darauf
	lc = mix(lc, holz * 1.5, (1.0 - smoothstep(0.5, 3.5, l.y)) * 0.5);
	// Nägel an Fugen und Enden
	float nagel = 99.0;
	if (fuge_l || !links) {
		nagel = min(nagel, length(l - vec2(7.0, 11.0)));
	}
	if (fuge_r || !rechts) {
		nagel = min(nagel, length(l - vec2(41.0, 11.0)));
	}
	if (nagel < 3.6) {
		float nc = clamp((2.5 - nagel) / pxw + 0.5, 0.0, 1.0);
		vec3 metall = vec3(0.24, 0.23, 0.27) * (1.15 - nagel * 0.2) + vec3(0.55, 0.53, 0.5) * (1.0 - smoothstep(0.0, 1.2, nagel)) * 0.35;
		lc = mix(lc * (1.0 - 0.3 * (1.0 - smoothstep(2.5, 3.6, nagel))), metall, nc);
	}
	lc += holz * glanz(n, 16.0) * 0.1;
	return ueber(vec4(lc * cov, cov), erg);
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
	float dy = ok0.w > 0.5 ? welt.y - ok0.x : -999.0;
	float ub = narbe_unten(welt.x);
	vec4 erg = vec4(0.0);

	// Filzflaum an Seiten und unten: die Kante franst ganz leicht aus
	float flaum = (rausch(welt / 1.5) - 0.5) * 1.3 * (1.0 - smoothstep(0.2, 0.7, -g.y));
	float sdf = sd + flaum;

	// ---- unter Decken und Überhängen: hängende Wurzeln
	if (sd > -1.0 && sd < 22.5 && g.y > 0.6) {
		vec4 hw = haengewurzeln(welt, max(sd, 0.0), pxw);
		erg = hw * smoothstep(0.6, 0.85, g.y);
	}

	// ---- Bodenmasse
	if (sdf < pxw) {
		float boden = clamp(0.5 - sdf / pxw, 0.0, 1.0);
		vec4 gb = grob(p);
		float tiefe = max(-sd, (gb.g * 6.0 - 0.5) * T);
		vec3 a = erde_albedo(welt);
		a *= 1.0 + kruemel(welt, pxw) * 0.26;
		// Kante: Seiten und unten etwas dunkler (Randfarbe), mit Kissenwölbung
		float randnah = 1.0 - smoothstep(0.0, KISSEN, -sd);
		a = mix(a, lin(farbe_kante.rgb), randnah * 0.35 * (1.0 - smoothstep(0.3, 0.8, -g.y)));
		vec3 n = kissen(g, randnah);
		// Schollen: weiche Beulen
		vec3 sc = schollen(welt + vec2(rausch(welt / 23.0), rausch(welt / 23.0 + 7.0)) * 18.0);
		vec2 beule = sc.xy * 0.5;
		n = normalize(n + vec3(beule, 0.0) * smoothstep(8.0, 30.0, -sd));
		float ao = 1.0 - sc.z * 0.1;
		// Wurzeln nur oben unter der Narbe
		if (dy > 6.0 && dy < 72.0) {
			vec3 wn;
			vec4 wu = wurzel(welt, dy, pxw, wn);
			if (wu.a > 0.0) {
				a = mix(a, wu.rgb, wu.a);
				n = normalize(mix(n, wn, wu.a));
			}
		}
		// Kiesel nicht in der Narbe und nicht ganz am Rand
		if (dy > ub + 3.0 || dy < -100.0) {
			vec3 kn;
			float kontakt;
			vec4 ki = kiesel(welt, pxw, kn, kontakt);
			float rand_ok = smoothstep(7.0, 15.0, -sd);
			ki.a *= rand_ok;
			kontakt = mix(1.0, kontakt, rand_ok);
			a = mix(a, ki.rgb, ki.a);
			n = normalize(mix(n, kn, ki.a));
			ao *= mix(kontakt, 1.0, ki.a);
			if (ki.a > 0.0) {
				a += vec3(0.55, 0.52, 0.48) * glanz(kn, 20.0) * 0.4 * ki.a;
			}
		}
		// Schatten der Grasnarbe auf der Erde
		if (dy > 0.0 && dy < ub + 10.0) {
			float s = clamp((dy - ub) / 10.0, 0.0, 1.0);
			ao *= mix(0.5, 1.0, s * s);
		}
		// Schatten nach innen: tiefer = dunkler und kühler
		float innen = smoothstep(10.0, 140.0, tiefe);
		a *= mix(vec3(1.0), vec3(0.62, 0.53, 0.72), innen);
		// Unterseiten (Decken, Überhänge) liegen im Schatten: kühler und dunkler
		// (stetig gemessen: wie schnell der Abstand zur Luft nach unten hin abnimmt)
		float unten = 0.0;
		if (-sd < 24.0) {
			float sd_tiefer = kante(p + vec2(0.0, 12.0 / T), RA, RI).x * T;
			unten = smoothstep(0.25, 0.9, (sd_tiefer - sd) / 12.0) * (1.0 - smoothstep(2.0, 24.0, -sd));
		}
		a *= mix(vec3(1.0), vec3(0.6, 0.52, 0.82), unten);
		vec3 c = beleuchte(a, n, ao);
		// heller Randschein
		c += lin(farbe_erde.rgb) * (1.0 - smoothstep(0.0, 2.5, -sd)) * 0.3;
		// Lavaschein
		c += vec3(2.2, 0.75, 0.18) * gb.b * gb.b * 0.55 * (0.85 + 0.15 * sin(TIME * 2.0 + welt.x * 0.01));
		erg = ueber(vec4(c * boden, boden), erg);
	}

	// ---- Grasnarbe und Halme
	if (dy >= 0.0 && dy < ub + 2.0 && sd < pxw) {
		vec4 na = narbe(welt, dy, ub, g, sd, pxw);
		na *= clamp(0.5 - sd / pxw, 0.0, 1.0);
		erg = ueber(na, erg);
	}
	vec4 ok1 = oberkante(zc + ivec2(nb, 0));
	float dy1 = ok1.w > 0.5 ? welt.y - ok1.x : -999.0;
	if ((dy > -22.0 && dy < 5.0) || (dy1 > -22.0 && dy1 < 5.0)) {
		vec4 ha = halme(welt, zc.x, nb, ok0, ok1, pxw);
		erg = ueber(ha, erg);
	}

	// ---- Plattform
	if (brett_zelle(zc)) {
		erg = ueber(brett(welt, zc, pxw), erg);
	}

	vec3 gerade = erg.rgb / max(erg.a, 1e-4);
	gerade = aus(stimmung_farbe(gerade));
	COLOR = vec4(gerade * erg.a, erg.a);
}
