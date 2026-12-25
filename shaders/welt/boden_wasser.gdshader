// Boden der Wasserwelt: runder Riff-Fels mit Poren, Korallentupfen und Algen, oben eine dicke Sandhaube mit Rippeln.
// Das Lichtnetz der Wellen wandert über Sand und Kanten.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/boden.gdshaderinc"

const float RA = 0.34;       // Radius der Außenecken in Kacheln
const float RI = 0.24;       // Radius der Innenecken in Kacheln
const float KISSEN = 17.0;   // Breite der gerundeten Kante in Pixeln

void vertex() {
	welt = VERTEX;
}

// Lichtnetz auf dem Meeresgrund (0..1)
float lichtnetz(vec2 w) {
	vec2 p = mod(w / 150.0 * 6.28318, 6.28318) - 250.0;
	vec2 i = p;
	float c = 1.0;
	for (int n = 0; n < 4; n++) {
		float t = TIME * 0.45 * (1.0 - 3.5 / float(n + 1));
		i = p + vec2(cos(t - i.x) + sin(t + i.y), sin(t - i.y) + cos(t + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + t) / 0.005), p.y / (cos(i.y + t) / 0.005)));
	}
	c = 1.17 - pow(c / 4.0, 1.4);
	return clamp(pow(abs(c), 8.0), 0.0, 1.0);
}

// Runde Felsbrocken: xy = Neigung, z = Fuge 0..1, w = Zufall des Brockens
vec4 brocken(vec2 w) {
	const float Z = 62.0;
	vec2 zi = floor(w / Z);
	float f1 = 99.0;
	float f2 = 99.0;
	vec2 d1 = vec2(0.0);
	float zuf = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			vec2 d = w - (id + 0.12 + 0.76 * hash22(id + 41.0)) * Z;
			d.y *= 1.2;
			float l = length(d);
			if (l < f1) {
				f2 = f1;
				f1 = l;
				d1 = d;
				zuf = hash12(id + 8.0);
			} else if (l < f2) {
				f2 = l;
			}
		}
	}
	return vec4(d1 / Z, 1.0 - smoothstep(0.0, 11.0, f2 - f1), zuf);
}

// Kleine Löcher im Riff: x = Tiefe 0..1, yz = Richtung zur Lochmitte
vec3 poren(vec2 w, float z, float anteil) {
	vec2 zi = floor(w / z);
	vec3 erg = vec3(0.0);
	for (int j = 0; j <= 1; j++) {
		for (int i = 0; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j)) - step(fract(w / z), vec2(0.5));
			vec4 h = hash42(id + 61.0);
			if (h.w > anteil) {
				continue;
			}
			vec2 d = w - (id + 0.5 + (h.xy - 0.5) * 0.5) * z;
			d.y *= 1.25;
			float r = z * mix(0.12, 0.27, h.z);
			float t = 1.0 - smoothstep(r * 0.55, r, length(d));
			if (t > erg.x) {
				erg = vec3(t, d / r);
			}
		}
	}
	return erg;
}

// Korallentupfen: kleine Halbkugeln in Grüppchen. rgb = Farbe, a = Deckung, n = Normale
vec4 tupfen(vec2 w, float pxw, out vec3 n) {
	const float Z = 13.0;
	vec2 zi = floor(w / Z);
	vec4 erg = vec4(0.0);
	n = vec3(0.0, 0.0, 1.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			vec4 h = hash42(id + 17.0);
			vec2 m = (id + 0.2 + 0.6 * h.xy) * Z;
			// nur in Flecken
			float fleck = rausch(m / 74.0 + 3.0);
			if (fleck < 0.62 + h.w * 0.22) {
				continue;
			}
			float r = mix(2.8, 6.4, h.z);
			vec2 d = w - m;
			float l = length(d);
			float cov = clamp((r - l) / pxw + 0.5, 0.0, 1.0);
			if (cov > erg.a) {
				float art = rausch(m / 210.0 + 40.0);
				vec3 farbe = art < 0.42 ? vec3(0.95, 0.30, 0.36) : (art < 0.6 ? vec3(0.98, 0.52, 0.16) : vec3(0.60, 0.32, 0.86));
				// heller Punkt in der Mitte wie bei Polypen
				farbe = mix(farbe, vec3(1.0, 0.88, 0.78), (1.0 - smoothstep(0.12, 0.42, l / r)) * 0.75);
				erg = vec4(farbe * mix(0.82, 1.1, h.w), cov);
				vec2 u = d / r * 0.92;
				n = vec3(u, sqrt(max(1.0 - dot(u, u), 0.05)));
			}
		}
	}
	return erg;
}

// Muscheln und Seesterne im Sandstein, selten: rgb, a = Deckung
vec4 fund(vec2 w, float pxw, out vec3 n) {
	const float Z = 118.0;
	vec2 id = floor(w / Z);
	vec4 h = hash42(id + 29.0);
	n = vec3(0.0, 0.0, 1.0);
	if (h.w > 0.42) {
		return vec4(0.0);
	}
	vec2 d = w - (id + 0.25 + 0.5 * h.xy) * Z;
	float a = h.z * 6.2832;
	d = vec2(cos(a) * d.x + sin(a) * d.y, -sin(a) * d.x + cos(a) * d.y);
	float l = length(d);
	float wi = atan(d.x, -d.y);
	if (h.w < 0.2) {
		// Schneckenhaus: Spirale mit Rippen
		float r = 13.0;
		float cov = clamp((r - l) / pxw + 0.5, 0.0, 1.0);
		float s = fract(log(max(l, 0.6) / r) * 1.05 + wi / 6.2832);
		float rippe = 0.5 + 0.5 * sin(wi * 13.0 + l * 0.5);
		vec3 c = mix(vec3(0.95, 0.86, 0.74), vec3(0.86, 0.56, 0.46), smoothstep(0.55, 1.0, s)) * (0.86 + 0.16 * rippe);
		vec2 u = d / r * (0.35 + 0.6 * abs(s - 0.5) * 2.0) * 0.8;
		n = normalize(vec3(cos(a) * u.x - sin(a) * u.y, sin(a) * u.x + cos(a) * u.y, 0.75));
		return vec4(c * mix(0.55, 1.0, smoothstep(0.0, 0.2, s)), cov);
	}
	// Seestern
	float zack = abs(fract(wi / 6.2832 * 5.0 + 0.5) - 0.5) * 2.0;
	float r5 = mix(15.0, 6.2, smoothstep(0.0, 0.95, zack));
	float cov5 = clamp((r5 - l) * 0.8 / pxw + 0.5, 0.0, 1.0);
	vec3 cs = mix(vec3(1.0, 0.55, 0.24), vec3(0.95, 0.36, 0.42), step(0.31, h.w));
	cs = mix(cs, vec3(1.0, 0.9, 0.72), (1.0 - smoothstep(0.7, 1.5, length(vec2(zack * l * 0.55, mod(l, 4.2) - 2.1)))) * 0.7);
	vec2 v = d / 15.0 * 0.6 + vec2(sin(wi), -cos(wi)) * zack * 0.35;
	n = normalize(vec3(cos(a) * v.x - sin(a) * v.y, sin(a) * v.x + cos(a) * v.y, 0.8));
	return vec4(cs, cov5);
}

// Sandhaube: wie weit sie über die Oberkante steht und wie tief sie herunterhängt (Pixel)
float haube_oben(float x) {
	return 1.0 + 4.5 * rausch(vec2(x / 31.0, 2.0)) + 1.4 * rausch(vec2(x / 7.0, 8.0));
}

float haube_unten(float x) {
	float u = 12.0 + 7.0 * rausch(vec2(x / 38.0, 5.0));
	// einzelne Sandnasen
	const float Z = 27.0;
	float id = floor(x / Z);
	vec2 h = hash22(vec2(id, 3.0));
	float t = (x - (id + 0.5 + (h.x - 0.5) * 0.4) * Z) / (Z * 0.3);
	return u + (abs(t) < 1.0 ? mix(1.0, 9.0, h.y) * (1.0 - t * t) * (1.0 - t * t) : 0.0);
}

vec3 sand(vec2 w, float dy, out vec3 n) {
	vec3 a = mix(lin(farbe_oben_hell.rgb), lin(farbe_oben.rgb), smoothstep(0.0, 14.0, dy));
	// Rippeln laufen fast waagrecht
	float ph = w.y * 0.62 + sin(w.x / 27.0) * 1.6 + rausch(w / 21.0) * 4.0;
	float ri = sin(ph);
	n = normalize(vec3(cos(w.x / 27.0) * 0.08, -cos(ph) * 0.30 - 0.18, 1.0));
	a *= 0.95 + 0.06 * ri;
	// Körner, einzelne funkeln
	float korn = hash12(floor(w * 1.1));
	a *= 0.92 + 0.13 * korn;
	a += vec3(1.0, 0.95, 0.8) * step(0.992, korn) * 0.35;
	return a;
}

// Plattform "=": Korallenast mit heller Oberseite
vec4 ast(vec2 w, ivec2 c, float pxw) {
	vec2 l = w - vec2(c) * T;
	bool links = brett_zelle(c + ivec2(-1, 0));
	bool rechts = brett_zelle(c + ivec2(1, 0));
	vec4 erg = vec4(0.0);
	if (l.y > 18.0) {
		float sx = clamp(min(links ? 99.0 : l.x - 4.0, rechts ? 99.0 : 44.0 - l.x) / 9.0, 0.0, 1.0);
		float sch = clamp(1.0 - (l.y - 20.0) / 16.0, 0.0, 1.0);
		float a = sch * sch * 0.22 * sx;
		erg = vec4(vec3(0.0, 0.05, 0.14) * a, a);
	}
	float dicke = 20.0 + 2.6 * sin(w.x / 13.0) + 2.0 * rausch(vec2(w.x / 9.0, float(c.y)));
	float sd = brett_abstand(l, links, rechts, dicke, 9.5);
	float deckung = clamp(0.5 - sd / pxw, 0.0, 1.0);
	if (deckung <= 0.0) {
		return erg;
	}
	float v = clamp((l.y - dicke * 0.5) / (dicke * 0.5), -1.0, 1.0);
	float u = 0.0;
	if (!links && l.x < 9.0) {
		u = -(1.0 - l.x / 9.0);
	} else if (!rechts && l.x > 39.0) {
		u = (l.x - 39.0) / 9.0;
	}
	vec3 n = normalize(vec3(u * 0.8, v * 0.85, sqrt(max(1.0 - v * v * 0.72, 0.1))));
	vec3 a = mix(lin(farbe_brett.rgb) * 1.08, lin(farbe_brett_dunkel.rgb), smoothstep(-0.2, 1.0, v));
	vec3 po = poren(w, 11.0, 0.6);
	a *= 1.0 - po.x * 0.42;
	n = normalize(n - vec3(po.yz * po.x * 0.5, 0.0));
	a *= 0.92 + 0.14 * rausch(w / 2.2);
	vec3 lc = beleuchte(a, n, 1.0);
	// feiner Sand liegt obenauf: klare Kante zum Draufspringen
	float sk = 4.0 + 2.5 * rausch(vec2(w.x / 11.0, 9.0));
	lc = mix(lc, lin(farbe_oben_hell.rgb) * 1.02, 1.0 - smoothstep(sk - 1.5, sk + 1.0, l.y));
	lc += vec3(0.75, 1.0, 1.0) * lichtnetz(w) * 0.35 * smoothstep(0.5, -0.7, v);
	return ueber(vec4(lc * deckung, deckung), erg);
}

void fragment() {
	vec2 p = welt / T;
	float pxw = max(fwidth(welt.x), 0.05);
	vec3 k = kante(p, RA, RI);
	float sd = k.x * T;
	vec2 g = k.yz;
	ivec2 zc = ivec2(floor(p));
	vec4 ok = oberkante(zc);
	float dy = ok.w > 0.5 ? welt.y - ok.x : -999.0;
	vec4 erg = vec4(0.0);

	// Kante etwas unregelmäßig wie gewachsener Fels (nicht oben, dort liegt der Sand)
	float buckel = (rausch(welt / 13.0 + 2.0) - 0.45) * 6.0 * (1.0 - smoothstep(0.2, 0.8, -g.y));
	float sdf = sd - buckel;

	if (sdf < pxw && sd < 20.0) {
		float boden = clamp(0.5 - sdf / pxw, 0.0, 1.0);
		vec4 gb = grob(p);
		float tiefe = max(-sd, (gb.g * 6.0 - 0.5) * T);
		vec4 br = brocken(welt + vec2(rausch(welt / 19.0), rausch(welt / 19.0 + 7.0)) * 14.0);
		vec3 a = mix(lin(farbe_erde.rgb), lin(farbe_erde_dunkel.rgb), smoothstep(0.25, 0.8, fbm3(welt / 90.0)));
		a *= mix(vec3(1.10, 0.98, 0.90), vec3(0.90, 1.0, 1.06), br.w);
		a *= 0.88 + 0.22 * (rausch(welt / 2.1) * 0.5 + rausch(welt / 5.0 + 3.0) * 0.5);
		float randnah = 1.0 - smoothstep(0.0, KISSEN, -sdf);
		vec3 n = kissen(g, randnah);
		n = normalize(n + vec3(br.xy * 1.25, 0.0) * mix(0.55, 1.0, smoothstep(4.0, 26.0, -sd)));
		float ao = 1.0 - br.z * 0.42;
		// Poren
		vec3 po = poren(welt, 17.0, 0.5);
		vec3 pk = poren(welt + 7.0, 8.0, 0.34);
		a *= 1.0 - max(po.x * 0.5, pk.x * 0.34);
		n = normalize(n - vec3(po.yz * po.x * 0.55 + pk.yz * pk.x * 0.3, 0.0));
		// Algen wachsen in Flecken, gern an Kanten
		float alge = smoothstep(0.50, 0.66, fbm3(welt / 58.0 + 90.0) + randnah * 0.13);
		a = mix(a, vec3(0.10, 0.36, 0.27) * (0.8 + 0.5 * rausch(welt / vec2(2.2, 5.0))), alge * 0.62);
		// Fundstücke und Korallentupfen
		float frei = smoothstep(26.0, 34.0, dy < 0.0 ? 99.0 : dy);
		vec3 fn;
		vec4 fu = fund(welt, pxw, fn);
		fu.a *= frei * smoothstep(17.0, 22.0, -sd);
		vec3 tn;
		vec4 tu = tupfen(welt, pxw, tn);
		tu.a *= frei * smoothstep(3.0, 7.0, -sdf) * (1.0 - fu.a);
		a = mix(a, tu.rgb, tu.a);
		n = normalize(mix(n, tn, tu.a * 0.8));
		a = mix(a, fu.rgb, fu.a);
		n = normalize(mix(n, fn, fu.a));
		ao = mix(ao, 1.0, max(tu.a, fu.a));
		// Schatten der Sandhaube
		float ub = haube_unten(welt.x);
		if (dy > 0.0 && dy < ub + 14.0) {
			float s = clamp((dy - ub) / 14.0, 0.0, 1.0);
			ao *= mix(0.5, 1.0, s * s);
		}
		// nach innen blaugrün und dunkler: Wasser schluckt das Licht
		float innen = smoothstep(14.0, 170.0, tiefe);
		a *= mix(vec3(1.0), vec3(0.50, 0.66, 0.78), innen);
		float unten = smoothstep(0.2, 0.9, g.y) * (1.0 - smoothstep(2.0, 26.0, -sd));
		a *= mix(vec3(1.0), vec3(0.52, 0.66, 0.86), unten);
		vec3 c = beleuchte(a, n, ao);
		// Lichtnetz auf allem, was nach oben schaut oder nah am Wasser liegt
		float netz = lichtnetz(welt);
		c += vec3(0.62, 0.95, 1.0) * netz * (0.10 + 0.30 * clamp(-n.y, 0.0, 1.0)) * (1.0 - innen) * (1.0 - unten);
		// kühler Saum gegen das Wasser
		c += vec3(0.16, 0.42, 0.52) * (1.0 - smoothstep(0.0, 4.0, -sdf)) * 0.45;
		c += vec3(2.2, 0.75, 0.18) * gb.b * gb.b * 0.5;
		erg = vec4(c * boden, boden);
	}

	// Sandhaube, steht ein paar Pixel über
	float ho = 0.0;
	if (ok.w > 0.5) {
		// zu offenen Seiten hin läuft sie rund aus
		float lx = welt.x - floor(p.x) * T;
		float r = min(ok.y > 0.5 ? lx : 99.0, ok.z > 0.5 ? T - lx : 99.0);
		float rand = smoothstep(0.0, 14.0, r);
		ho = haube_oben(welt.x) * rand;
		float senke = (1.0 - sqrt(clamp(1.0 - pow(1.0 - min(r / 15.0, 1.0), 2.0), 0.0, 1.0))) * 15.0;
		float o = dy + ho - senke;
		float ub = haube_unten(welt.x) * mix(0.75, 1.0, rand);
		if (o > -pxw && dy < ub + pxw) {
			vec3 sn;
			vec3 a = sand(welt, max(o, 0.0), sn);
			// Wulst: oben hell, unten rund in den Schatten
			float v = clamp(o / max(ub + ho, 1.0), 0.0, 1.0);
			vec3 n = normalize(sn + vec3((r < 14.0 ? (lx < 24.0 ? -1.0 : 1.0) * (1.0 - rand) * 0.7 : 0.0), mix(-0.75, 0.85, v * v), 0.0));
			vec3 c = beleuchte(a, n, 1.0);
			c += vec3(0.75, 1.0, 1.0) * lichtnetz(welt) * 0.42 * (1.0 - v);
			float cov = clamp(o / pxw + 0.5, 0.0, 1.0) * clamp((ub - dy) / pxw + 0.5, 0.0, 1.0);
			erg = ueber(vec4(c * cov, cov), erg);
		}
	}

	if (brett_zelle(zc)) {
		erg = ueber(ast(welt, zc, pxw), erg);
	}

	vec3 gerade = erg.rgb / max(erg.a, 1e-4);
	gerade = aus(stimmung_farbe(gerade));
	COLOR = vec4(gerade * erg.a, erg.a);
}
