// Boden des Finales: Torte. Biskuit, Creme und Keks liegen in Schichten, rosa Zuckerguss läuft über
// die Kante und trägt bunte Streusel. Plattformen sind Schokoladentafeln. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/boden.gdshaderinc"
#include "res://shaders/welt/boden_stein.gdshaderinc"

uniform vec4 creme : source_color = vec4(1.0, 0.95, 0.86, 1.0);
uniform vec4 erdbeer : source_color = vec4(0.98, 0.56, 0.68, 1.0);
uniform vec4 keks : source_color = vec4(0.62, 0.36, 0.17, 1.0);
uniform vec4 schoko : source_color = vec4(0.30, 0.14, 0.08, 1.0);

const float RA = 0.30;
const float RI = 0.22;
const float KISSEN = 14.0;

void vertex() {
	welt = VERTEX;
}

vec3 streusel_farbe(float h) {
	vec3 c;
	if (h < 0.2) {
		c = vec3(0.98, 0.10, 0.22);
	} else if (h < 0.4) {
		c = vec3(1.0, 0.72, 0.05);
	} else if (h < 0.6) {
		c = vec3(0.08, 0.62, 0.95);
	} else if (h < 0.8) {
		c = vec3(0.20, 0.80, 0.22);
	} else {
		c = vec3(1.0, 0.98, 0.94);
	}
	return c;
}

// Zuckerstreusel: rgb = Farbe, a = Deckung; n = Normale, schatten = Kontaktschatten (1 = keiner)
vec4 streusel(vec2 w, float dichte, float pxw, out vec3 n, out float schatten) {
	const float Z = 9.5;
	vec2 zi = floor(w / Z);
	vec4 erg = vec4(0.0);
	n = vec3(0.0, 0.0, 1.0);
	schatten = 1.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			vec4 h = hash42(id + 61.0);
			if (h.w > dichte) {
				continue;
			}
			vec2 d = w - (id + 0.15 + 0.7 * h.xy) * Z;
			float a = h.z * 6.2832;
			vec2 r = vec2(cos(a) * d.x + sin(a) * d.y, -sin(a) * d.x + cos(a) * d.y);
			r.x -= clamp(r.x, -2.6, 2.6);
			float l = length(r);
			vec2 ds = d - vec2(0.7, 1.3);
			vec2 rs = vec2(cos(a) * ds.x + sin(a) * ds.y, -sin(a) * ds.x + cos(a) * ds.y);
			rs.x -= clamp(rs.x, -2.6, 2.6);
			schatten = min(schatten, 0.62 + 0.38 * smoothstep(1.0, 2.6, length(rs)));
			float cov = clamp((1.45 - l) / pxw + 0.5, 0.0, 1.0);
			if (cov > erg.a) {
				erg = vec4(streusel_farbe(fract(h.x * 13.0 + h.y * 7.0)), cov);
				vec2 nr = vec2(cos(a) * r.x - sin(a) * r.y, sin(a) * r.x + cos(a) * r.y) / 1.7;
				n = vec3(nr, sqrt(max(1.0 - dot(nr, nr), 0.1)));
			}
		}
	}
	return erg;
}

// Eine Tortenschicht. Ergebnis: Farbe; n = Normale; ao; glatt = wie glänzend; bauch = wölbt sich an den Seiten vor
vec3 torte(vec2 w, float pxw, out vec3 n, out float ao, out float glatt, out float bauch) {
	// alles wiederholt sich alle 48 Pixel, damit Stufen im Boden zusammenpassen
	float yw = w.y + (rausch(vec2(w.x / 23.0, floor(w.y / 24.0 + 0.5))) - 0.5) * 3.4;
	float reihe = floor(yw / T);
	float y = yw - reihe * T;
	n = vec3(0.0, 0.0, 1.0);
	ao = 1.0;
	glatt = 0.0;
	bauch = 0.0;
	bool cremig = (y >= 24.0 && y < 31.0) || y >= 42.0;
	if (cremig) {
		// Creme quillt rund hervor
		float a = y < 40.0 ? 24.0 : 42.0;
		float b = y < 40.0 ? 31.0 : 48.0;
		float t = (y - a) / (b - a) * 2.0 - 1.0;
		float welle = sin(w.x / 5.5 + rausch(vec2(w.x / 17.0, reihe)) * 5.0);
		n = normalize(vec3(welle * 0.22, t * 0.95, sqrt(max(1.0 - t * t * 0.85, 0.06))));
		glatt = 0.5;
		bauch = 1.4 * (1.0 - t * t);
		return (y < 40.0 ? lin(creme.rgb) * 0.92 : lin(erdbeer.rgb)) * (0.96 + 0.06 * rausch(w / 3.0));
	}
	if (y >= 31.0) {
		// Keks: dunkler, gröber, mit Schokostückchen
		vec3 a = lin(keks.rgb) * (0.66 + 0.42 * fbm3(w / 7.0) + 0.34 * rausch(w / 1.8));
		n = normalize(vec3((vec2(rausch(w / 2.8), rausch(w / 2.8 + 17.0)) - 0.5) * 1.1, 1.0));
		ao = 0.55 + 0.45 * smoothstep(31.0, 34.5, y);
		vec2 zi = vec2(floor(w.x / 17.0), reihe);
		vec2 h = hash22(zi + 5.0);
		vec2 m = vec2((zi.x + 0.25 + 0.5 * h.x) * 17.0, reihe * T + 36.5 + (h.y - 0.5) * 3.0);
		vec2 d = vec2(w.x - m.x, yw - m.y);
		float r = mix(1.8, 3.6, fract(h.x * 9.0));
		float l = length(d * vec2(0.9, 1.15)) * (1.0 + 0.25 * (rausch(w / 1.9) - 0.5));
		float cov = clamp((r - l) / pxw + 0.5, 0.0, 1.0) * step(h.y, 0.8);
		a = mix(a, lin(schoko.rgb) * 0.8, cov);
		n = normalize(mix(n, vec3(d / r * 0.7, 0.8), cov));
		glatt = cov * 0.5;
		bauch = 0.4;
		return a;
	}
	// Biskuit: luftig, mit Poren. Drei Sorten im Wechsel
	float sorte = mod(reihe, 3.0);
	vec3 a = lin(farbe_erde.rgb);
	if (sorte > 1.5) {
		a = mix(lin(erdbeer.rgb), lin(farbe_erde.rgb), 0.30) * 0.92;
	} else if (sorte > 0.5) {
		a = lin(farbe_erde_dunkel.rgb) * vec3(0.72, 0.60, 0.52);
	}
	a *= 0.80 + 0.22 * fbm3(w / 21.0) + 0.17 * rausch(w / 1.9);
	n = normalize(vec3((vec2(rausch(w / 3.6), rausch(w / 3.6 + 17.0)) - 0.5) * 0.55, 1.0));
	ao = 0.66 + 0.34 * smoothstep(0.0, 4.5, y);
	// zwei Lagen Poren, flach gedrückt
	for (int i = 0; i < 2; i++) {
		float z = i == 0 ? 9.0 : 5.0;
		vec2 q = vec2(w.x, yw * 1.45) + float(i) * 31.0;
		vec2 zi = floor(q / z);
		vec4 h = hash42(zi + 19.0);
		if (h.w > 0.55) {
			continue;
		}
		vec2 d = q - (zi + 0.28 + 0.44 * h.xy) * z;
		float r = mix(0.10, 0.27, h.z) * z;
		float loch = 1.0 - smoothstep(r * 0.55, r, length(d));
		a *= 1.0 - loch * 0.42;
		// untere Lochkante fängt Licht
		a *= 1.0 + 0.22 * (1.0 - smoothstep(0.0, 0.9, abs(length(d) - r))) * step(0.0, d.y);
	}
	return a;
}

// Schokoladentafel als Plattform
vec4 tafel(vec2 w, ivec2 c, float pxw) {
	vec2 l;
	vec3 n;
	bvec2 weiter;
	vec4 schatten;
	float cov = platte(w, c, 24.0, 6.0, 5.0, pxw, l, n, weiter, schatten);
	if (cov <= 0.0) {
		return schatten;
	}
	vec3 a = mix(lin(farbe_brett.rgb), lin(farbe_brett_dunkel.rgb), smoothstep(4.0, 24.0, l.y) * 0.7);
	a *= 0.94 + 0.10 * rausch(w / 3.0);
	// je Kachel zwei erhabene Stücke mit schrägen Kanten
	vec2 q = vec2(fract(l.x / 24.0) * 24.0 - 12.0, l.y - 12.0);
	vec2 ab = vec2(9.8, 7.8) - abs(q);
	float innen = min(ab.x, ab.y);
	vec2 s = ab.x < ab.y ? vec2(sign(q.x), 0.0) : vec2(0.0, sign(q.y));
	float fase = smoothstep(-0.4, 0.4, innen) * (1.0 - smoothstep(2.2, 3.0, innen));
	n = normalize(n * 0.6 + vec3(s * fase * 1.1, 0.5));
	float rille = 1.0 - smoothstep(-2.2, 0.0, innen);
	vec3 lc = beleuchte(a * 1.18, n, 1.0 - 0.35 * rille);
	lc += vec3(1.0, 0.82, 0.70) * glanz(n, 24.0) * 0.30;
	lc += lin(farbe_brett.rgb) * (1.0 - smoothstep(0.4, 2.4, l.y)) * 0.8;
	return ueber(vec4(lc * cov, cov), schatten);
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

	// ---- Tortenschichten
	if (sd < 2.5) {
		vec3 n;
		float ao;
		float glatt;
		float bauch;
		vec3 a = torte(welt, pxw, n, ao, glatt, bauch);
		// an den Seiten quillt die Creme vor, Krümel machen den Rest uneben
		float seite = 1.0 - smoothstep(0.2, 0.7, abs(g.y));
		float sdf = sd - (bauch - 0.4) * seite + (rausch(welt / 2.2) - 0.5) * 1.3 * (1.0 - glatt) * (1.0 - smoothstep(0.2, 0.7, -g.y));
		if (sdf < pxw) {
			float boden = clamp(0.5 - sdf / pxw, 0.0, 1.0);
			vec4 gb = grob(p);
			float tiefe = max(-sd, (gb.g * 6.0 - 0.5) * T);
			float randnah = 1.0 - smoothstep(0.0, KISSEN, -sdf);
			// unten ist die Torte knusprig gebacken
			a = mix(a, lin(keks.rgb) * 0.8, smoothstep(0.5, 0.9, g.y) * (1.0 - smoothstep(3.0, 8.0, -sd)) * 0.85);
			n = normalize(mix(n, kissen(g, randnah), randnah * 0.7));
			if (dy > 0.0 && dy < 56.0) {
				float ub = lappen(welt.x - 1.5, 13.0, 3.0, 27.0, 27.0, 2.3) * an_wand(welt, zc, nb, ok0, ok1);
				ao *= mix(0.62, 1.0, smoothstep(-1.0, 8.0, dy - ub));
			}
			float innen = smoothstep(14.0, 170.0, tiefe);
			a *= mix(vec3(1.0), vec3(0.72, 0.58, 0.74), innen);
			vec3 c = beleuchte(a, n, ao);
			c += vec3(1.0, 0.94, 0.90) * glanz(n, 18.0) * glatt * 0.35;
			c += a * (1.0 - smoothstep(0.0, 2.5, -sdf)) * 0.25;
			c += a * vec3(1.0, 0.55, 0.80) * max(n.y, 0.0) * randnah * 0.35;
			erg = vec4(c * boden, boden);
		}
	}

	// ---- Zuckerguss mit Tropfnasen
	vec3 guss = lin(farbe_oben.rgb);
	vec3 guss_hell = lin(farbe_oben_hell.rgb);
	if (dy >= -1.0 && dy < 46.0 && sd < pxw) {
		float ub = lappen(welt.x, 13.0, 3.0, 27.0, 27.0, 2.3) * an_wand(welt, zc, nb, ok0, ok1);
		float cov = clamp((ub - dy) / pxw + 0.5, 0.0, 1.0) * clamp(0.5 - sd / pxw, 0.0, 1.0);
		if (cov > 0.0) {
			// Wölbung aus der Lappenform: an der Unterkante rund, seitlich über die Steigung
			float steig = clamp((lappen(welt.x + 1.0, 13.0, 3.0, 27.0, 27.0, 2.3) - lappen(welt.x - 1.0, 13.0, 3.0, 27.0, 27.0, 2.3)) * 0.5, -2.5, 2.5);
			float ab = (ub - dy) / sqrt(1.0 + steig * steig);
			float u = 1.0 - smoothstep(0.0, 7.5, ab);
			vec2 gn = normalize(vec2(-steig, 1.0)) * u * 0.92;
			float uo = (1.0 - smoothstep(0.0, 9.0, -sd)) * 0.9;
			gn += g * uo;
			vec3 n = normalize(vec3(gn, sqrt(max(1.0 - min(dot(gn, gn), 0.94), 0.06))));
			vec3 a = mix(guss_hell, guss, smoothstep(-2.0, 13.0, dy) * 0.88);
			a *= 0.97 + 0.05 * rausch(welt / 4.0);
			vec3 sn;
			float ss;
			vec4 st = streusel(welt, 0.36, pxw, sn, ss);
			float platz = smoothstep(0.5, 1.5, ab) * smoothstep(0.3, 1.2, -sd);
			st.a *= platz;
			vec3 c = beleuchte(a, n, mix(1.0, ss, platz));
			// nasser Glanz
			c += vec3(1.0, 0.95, 0.96) * (glanz(n, 34.0) * 0.75 + glanz(n, 7.0) * 0.10);
			vec3 sc = beleuchte(st.rgb, sn, 1.0) + vec3(0.5) * glanz(sn, 20.0) * 0.6;
			c = mix(c, sc, st.a);
			erg = ueber(vec4(c * cov, cov), erg);
		}
	}
	// ---- Sahnetupfen auf der Kante
	float dy1 = ok1.w > 0.5 ? welt.y - ok1.x : -999.0;
	if ((dy > -12.0 && dy < 9.0) || (dy1 > -12.0 && dy1 < 9.0)) {
		vec3 n;
		vec4 bu = buckel(welt, zc.x, nb, ok0, ok1, 37.0, 3.5, 11.0, 0.80, 21.0, pxw, n);
		if (bu.x > 0.0) {
			// gespritzte Rillen
			float rille = sin(bu.w * 5.0 + n.x * 4.5);
			vec3 a = mix(lin(creme.rgb), guss_hell, step(0.72, bu.y)) * vec3(1.16, 1.12, 1.10);
			vec3 c = beleuchte(a, normalize(n + vec3(rille * 0.16, rille * 0.22, 0.0)), 0.80 + 0.20 * smoothstep(-0.9, 0.0, bu.w));
			c += vec3(1.0) * glanz(n, 26.0) * 0.22;
			erg = ueber(vec4(c * bu.x, bu.x), erg);
		}
	}

	// ---- Plattform
	if (brett_zelle(zc)) {
		erg = ueber(tafel(welt, zc, pxw), erg);
	}

	vec3 gerade = erg.rgb / max(erg.a, 1e-4);
	gerade = aus(stimmung_farbe(gerade));
	COLOR = vec4(gerade * erg.a, erg.a);
}
