// Gemeinsame Teile für Vulkan, Drachenwelt und Finale: Steinblöcke, Buckel auf der Oberkante,
// Hängendes an Unterseiten, Steinplatten als Plattform. Erst boden.gdshaderinc einbinden.

// Rauschen mit Steigung: x = Wert, yz = Ableitung. Kostet so viel wie rausch(), spart zwei weitere Aufrufe
vec3 rausch_steig(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	float k = a - b - c + d;
	return vec3(a + (b - a) * u.x + (c - a) * u.y + k * u.x * u.y, du * vec2(b - a + k * u.y, c - a + k * u.x));
}

// Runde Blöcke: xy = Richtung zur nächsten Fuge, z = Abstand zur Fuge in Pixeln, w = Zufallszahl des Blocks
vec4 brocken(vec2 w, float z, float streck, float weich) {
	vec2 q = vec2(w.x, w.y * streck);
	vec2 zi = floor(q / z);
	vec3 f = vec3(1e9);
	vec2 m1 = vec2(0.0);
	vec2 m2 = vec2(0.0);
	vec2 m3 = vec2(0.0);
	vec2 i1 = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			vec2 m = (id + 0.14 + 0.72 * hash22(id + 11.0)) * z;
			vec2 d = m - q;
			float l = dot(d, d);
			if (l < f.x) {
				f = vec3(l, f.xy);
				m3 = m2;
				m2 = m1;
				m1 = m;
				i1 = id;
			} else if (l < f.y) {
				f = vec3(f.x, l, f.y);
				m3 = m2;
				m2 = m;
			} else if (l < f.z) {
				f.z = l;
				m3 = m;
			}
		}
	}
	vec2 r2 = normalize(m2 - m1);
	vec2 r3 = normalize(m3 - m1);
	float e2 = dot(0.5 * (m1 + m2) - q, r2);
	float e3 = dot(0.5 * (m1 + m3) - q, r3);
	// weiches Minimum: die Ecken der Blöcke werden rund
	float h = clamp(0.5 + 0.5 * (e3 - e2) / weich, 0.0, 1.0);
	float e = mix(e3, e2, h) - weich * h * (1.0 - h);
	return vec4(normalize(mix(r3, r2, h) + vec2(1e-4)), e, hash12(i1 + 3.3));
}

// Unterkante einer Schicht mit runden Lappen, in Pixeln unter der Oberkante
float lappen(float x, float grund, float klein, float gross, float z, float saat) {
	float xi = floor(x / z);
	float u = grund;
	for (int i = -1; i <= 1; i++) {
		float id = xi + float(i);
		vec2 h = hash22(vec2(id, saat));
		float t = (x - (id + 0.5 + (h.x - 0.5) * 0.35) * z) / (z * mix(0.55, 0.85, h.y));
		if (abs(t) < 1.0) {
			u = max(u, grund + mix(klein, gross, h.y * h.y) * sqrt(1.0 - t * t));
		}
	}
	return u;
}

// Runde Buckel auf der Oberkante (Steinchen, Mooskissen). hoehe = Höhe zu Breite.
// Ergebnis: x = Deckung, y/z = Zufall, w = Höhe im Buckel (1 oben, 0 Mitte, negativ unten)
vec4 buckel(vec2 w, int spalte, int nb, vec4 ok0, vec4 ok1, float abst, float rmin, float rmax, float hoehe, float saat, float pxw, out vec3 n) {
	vec4 erg = vec4(0.0);
	n = vec3(0.0, 0.0, 1.0);
	float best = -9.0;
	float xi = floor(w.x / abst);
	for (int k = -1; k <= 1; k++) {
		float id = xi + float(k);
		vec4 h = hash42(vec2(id, saat));
		float xb = (id + 0.2 + 0.6 * h.x) * abst;
		int sp = int(floor(xb / T));
		vec4 ok = sp == spalte ? ok0 : (sp == spalte + nb ? ok1 : vec4(0.0));
		if (ok.w < 0.5) {
			continue;
		}
		float lx = xb - float(sp) * T;
		float rand = min(ok.y > 0.5 ? lx : 99.0, ok.z > 0.5 ? T - lx : 99.0);
		float r = min(mix(rmin, rmax, h.y * h.y), rand - 3.0);
		if (r < 1.5) {
			continue;
		}
		vec2 d = vec2(w.x - xb, (w.y - ok.x - 1.0) / hoehe) / r;
		float l = length(d);
		float innen = (1.0 - l) * r;
		if (innen > best) {
			best = innen;
			erg = vec4(clamp(innen * min(hoehe, 1.0) / pxw + 0.5, 0.0, 1.0), h.z, h.w, -d.y);
			vec2 nd = d * min(1.0, 0.95 / max(l, 1e-3));
			n = vec3(nd, sqrt(max(1.0 - dot(nd, nd), 0.05)));
		}
	}
	return erg;
}

// Hängendes unter einer Bodenkante, immer mit runder Spitze. Ergebnis: x = Deckung, y/z = Zufall, w = 0 oben .. 1 Spitze
vec4 haenger(vec2 w, ivec2 zc, int nb, float abst, float lmin, float lmax, float breite, float saat, float pxw, out vec3 n) {
	n = vec3(0.0, 0.0, 1.0);
	bool eigen = fest(zc) < 0.5 && fest(zc + ivec2(0, -1)) > 0.5;
	bool nachbar = fest(zc + ivec2(nb, 0)) < 0.5 && fest(zc + ivec2(nb, -1)) > 0.5;
	if (!eigen && !nachbar) {
		return vec4(0.0);
	}
	float dy = w.y - float(zc.y) * T;
	float grenze = float(zc.x) * T + (nb > 0 ? T : 0.0);
	vec4 erg = vec4(0.0);
	float xi = floor(w.x / abst);
	for (int k = -1; k <= 1; k++) {
		float id = xi + float(k);
		vec4 h = hash42(vec2(id, saat + float(zc.y) * 1.7));
		float xb = (id + 0.2 + 0.6 * h.x) * abst;
		int sp = int(floor(xb / T));
		bool da = sp == zc.x ? eigen : (sp == zc.x + nb ? nachbar : false);
		if (!da) {
			continue;
		}
		// an der offenen Ecke ist der Boden rund: dort nichts aufhängen
		float rand = eigen != nachbar ? smoothstep(6.0, 20.0, abs(xb - grenze)) : 1.0;
		float lang = mix(lmin, lmax, h.y * h.y) * rand;
		float b = breite * mix(0.7, 1.25, h.z);
		if (lang < b * 1.2 || dy > lang) {
			continue;
		}
		float t = clamp(dy / lang, 0.0, 1.0);
		float x = w.x - xb - wind(xb) * 1.6 * t * t;
		b *= mix(1.45, 0.75, smoothstep(0.0, 0.5, t));
		float kappe = lang - b;
		float bb = dy < kappe ? b : sqrt(max(b * b - (dy - kappe) * (dy - kappe), 0.0));
		float cov = clamp((bb - abs(x)) / pxw + 0.5, 0.0, 1.0);
		if (cov > erg.x) {
			erg = vec4(cov, h.z, h.w, t);
			float u = clamp(x / max(bb, 0.3), -1.0, 1.0) * 0.9;
			n = normalize(vec3(u, dy > kappe ? (dy - kappe) / b * 0.8 : 0.0, sqrt(1.0 - u * u)));
		}
	}
	return erg;
}

// Form einer Plattform "=": Deckung, Ort in der Zelle, Normale und weicher Schatten darunter
float platte(vec2 w, ivec2 c, float dicke, float rund, float fase, float pxw, out vec2 l, out vec3 n, out bvec2 weiter, out vec4 schatten) {
	l = w - vec2(c) * T;
	weiter = bvec2(brett_zelle(c + ivec2(-1, 0)), brett_zelle(c + ivec2(1, 0)));
	float sd = brett_abstand(l, weiter.x, weiter.y, dicke, rund);
	schatten = vec4(0.0);
	if (l.y > dicke - 3.0) {
		float s = clamp(1.0 - (l.y - dicke + 2.0) / 16.0, 0.0, 1.0);
		float sx = clamp(min(weiter.x ? 99.0 : l.x - 3.0, weiter.y ? 99.0 : 45.0 - l.x) / 7.0, 0.0, 1.0);
		float a = s * s * 0.28 * sx;
		schatten = vec4(vec3(0.05, 0.02, 0.12) * a, a);
	}
	float ende_l = weiter.x ? 99.0 : l.x;
	float ende_r = weiter.y ? 99.0 : T - l.x;
	float seite = min(ende_l, ende_r);
	vec2 g = l.y < dicke * 0.5 ? vec2(0.0, -1.0) : vec2(0.0, 1.0);
	float ab = min(l.y, dicke - l.y);
	if (seite < ab) {
		g = vec2(ende_l < ende_r ? -1.0 : 1.0, 0.0);
		ab = seite;
	}
	n = kissen(g, 1.0 - ab / fase);
	return clamp(0.5 - sd / pxw, 0.0, 1.0);
}

// Plattform aus gefügten Steinplatten. tupfen = Farbe kleiner eingelegter Kristalle, .a = Leuchten (0 = keine)
vec4 brett_stein(vec2 w, ivec2 c, vec4 tupfen, float pxw) {
	vec2 l;
	vec3 n;
	bvec2 weiter;
	vec4 schatten;
	const float D = 24.0;
	float cov = platte(w, c, D, 8.0, 7.0, pxw, l, n, weiter, schatten);
	if (cov <= 0.0) {
		return schatten;
	}
	float seed = hash12(vec2(c) + 0.7);
	vec3 a = mix(lin(farbe_brett.rgb) * 1.15, lin(farbe_brett_dunkel.rgb) * 1.5, seed * 0.45);
	a *= 0.72 + 0.32 * fbm3(w / 9.0) + 0.24 * rausch(w / 1.7);
	a *= mix(1.12, 0.66, smoothstep(5.0, D, l.y));
	// Fugen zwischen den Platten, leicht schräg
	float f1 = weiter.x ? l.x + (l.y - 12.0) * (hash12(vec2(c) + 0.5) - 0.5) * 0.3 : 99.0;
	float f2 = weiter.y ? T - l.x - (l.y - 12.0) * (hash12(vec2(c + ivec2(1, 0)) + 0.5) - 0.5) * 0.3 : 99.0;
	float fu = min(f1, f2);
	float seite = f1 < f2 ? -1.0 : 1.0;
	n = normalize(n + vec3(seite * (1.0 - smoothstep(0.5, 5.0, fu)) * 0.9, 0.0, 0.0));
	float ao = smoothstep(0.2, 2.2, fu) * 0.7 + 0.3;
	// Nieten: kleine runde Steine
	vec2 p1 = l - vec2(24.0, 13.0);
	float r = length(p1);
	vec3 glut = vec3(0.0);
	if (r < 7.0 && seed > 0.45) {
		float kc = clamp((4.3 - r) / pxw + 0.5, 0.0, 1.0);
		vec3 kn = normalize(vec3(p1 / 4.6, 0.75));
		a = mix(a * mix(0.55, 1.0, smoothstep(4.0, 7.0, r)), mix(a * 1.7, lin(tupfen.rgb), step(0.01, tupfen.a)), kc);
		n = normalize(mix(n, kn, kc));
		glut = tupfen.rgb * tupfen.a * kc * (0.6 + 0.4 * sin(TIME * 1.6 + seed * 20.0)) + vec3(0.6) * glanz(kn, 26.0) * kc;
	}
	vec3 lc = beleuchte(a, n, ao);
	lc = mix(lc, lin(farbe_brett.rgb) * 2.3, (1.0 - smoothstep(0.5, 3.2, l.y)) * 0.5);
	lc += lin(farbe_brett.rgb) * glanz(n, 14.0) * 0.25 + glut;
	return ueber(vec4(lc * cov, cov), schatten);
}

// Läuft eine Deckschicht gegen eine Stufenwand, wird sie dort dünner, statt hart zu enden (1 = volle Dicke)
float an_wand(vec2 w, ivec2 zc, int nb, vec4 ok0, vec4 ok1) {
	if (fest(zc + ivec2(nb, 0)) < 0.5 || (ok1.w > 0.5 && abs(ok1.x - ok0.x) < 1.0)) {
		return 1.0;
	}
	float x = w.x - float(zc.x) * T;
	float d = nb < 0 ? x : T - x;
	return mix(0.30, 1.0, sqrt(clamp(d / 15.0, 0.0, 1.0)));
}
