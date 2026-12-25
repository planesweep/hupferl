// Boden der Wolkenwelt: dicke Watte aus vielen Bäuschen, oben weiß und sonnig, nach innen flieder.
// Die Bäusche stehen ein Stück über die Bodenkante hinaus, deshalb wirkt alles rund und weich.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/boden.gdshaderinc"

const float RA = 0.36;       // Radius der Außenecken in Kacheln
const float RI = 0.20;       // Radius der Innenecken in Kacheln

void vertex() {
	welt = VERTEX;
}

// Ein Bausch: Kugel um m mit Radius r. Sammelt Höhe, Normale und Deckung (weich verschmolzen).
void bausch(vec2 w, vec2 m, float r, float pxw, float haerte, inout vec4 summe, inout float hoch, inout float deckung) {
	vec2 d = w - m;
	float l = dot(d, d) / (r * r);
	if (l < 1.0) {
		float h = sqrt(1.0 - l) * r;
		float g = exp(h * haerte);
		summe += vec4(d / r, sqrt(1.0 - l), 1.0) * g;
		hoch = max(hoch, h);
	}
	deckung = max(deckung, clamp((r - sqrt(l) * r) / pxw + 0.5, 0.0, 1.0));
}

// Alle Bäusche in der Nähe. Kleine (24 px) bilden den Rand, große (48 px) die Beulen innen.
void watte(vec2 w, float pxw, out vec3 n, out float hoch, out float deckung, out vec3 n_gross) {
	ivec2 k = ivec2(floor(w / T));
	vec4 s = vec4(0.0, 0.0, 0.02, 0.02);
	vec4 sg = vec4(0.0, 0.0, 0.02, 0.02);
	hoch = 0.0;
	deckung = 0.0;
	float hg = 0.0;
	float dg = 0.0;
	ivec2 z0 = ivec2(floor(w / 24.0));
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			// kleine Bäusche
			ivec2 z = z0 + ivec2(i, j);
			ivec2 kz = ivec2(floor(vec2(z) * 0.5));
			if (fest(kz) > 0.5) {
				vec4 h = hash42(vec2(z) + 5.0);
				vec2 m = (vec2(z) + 0.5) * 24.0 + (h.xy - 0.5) * vec2(11.0, 8.0);
				float r = mix(15.5, 21.5, h.z) + sin(TIME * 0.7 + h.w * 6.3) * 0.5;
				// oben flacher, damit man sieht, wo man steht
				if (fest(kz + ivec2(0, -1)) < 0.5 && (z.y & 1) == 0) {
					m.y += 3.0;
				}
				bausch(w, m, r, pxw, 0.34, s, hoch, deckung);
			}
			// große Bäusche
			ivec2 g = k + ivec2(i, j);
			if (fest(g) > 0.5) {
				vec4 h = hash42(vec2(g) + 77.0);
				bausch(w, (vec2(g) + 0.5) * T + (h.xy - 0.5) * 26.0, mix(28.0, 46.0, h.z), pxw, 0.13, sg, hg, dg);
			}
		}
	}
	n = normalize(s.xyz / s.w);
	n_gross = normalize(sg.xyz / sg.w);
}

// Feine Fasern wie bei echter Watte
float fasern(vec2 w) {
	vec2 q = w + vec2(rausch(w / 9.0), rausch(w / 9.0 + 5.0)) * 9.0;
	return rausch(q / vec2(3.4, 1.7)) * 0.55 + rausch(q / 1.3 + 3.0) * 0.45;
}

// Kleine Sterne, die in der Watte glitzern: x = Helligkeit
float sternchen(vec2 w, float pxw) {
	const float Z = 58.0;
	vec2 zi = floor(w / Z);
	vec4 h = hash42(zi + 23.0);
	if (h.w > 0.5) {
		return 0.0;
	}
	vec2 d = abs(w - (zi + 0.25 + 0.5 * h.xy) * Z);
	float r = mix(3.0, 5.5, h.z);
	// vierzackig
	float s = pow(max(1.0 - d.x / r, 0.0), 2.0) * pow(max(1.0 - d.y / r, 0.0), 2.0);
	float blinken = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * mix(0.9, 1.9, h.z) + h.x * 40.0), 3.0);
	return s * blinken;
}

// Plattform "=": eine flache, feste Wolkenbank
vec4 bank(vec2 w, ivec2 c, float pxw) {
	vec2 l = w - vec2(c) * T;
	bool links = brett_zelle(c + ivec2(-1, 0));
	bool rechts = brett_zelle(c + ivec2(1, 0));
	vec4 erg = vec4(0.0);
	// weicher Schatten darunter
	if (l.y > 18.0) {
		float sx = clamp(min(links ? 99.0 : l.x - 4.0, rechts ? 99.0 : 44.0 - l.x) / 9.0, 0.0, 1.0);
		float sch = clamp(1.0 - (l.y - 20.0) / 17.0, 0.0, 1.0);
		float a = sch * sch * 0.22 * sx;
		erg = vec4(vec3(0.10, 0.05, 0.25) * a, a);
	}
	float sd = brett_abstand(l, links, rechts, 20.0, 9.5) + (l.y > 9.0 ? 3.0 : 0.0);
	vec4 s = vec4(0.0, 0.0, 0.02, 0.02);
	float hoch = 0.0;
	float deckung = clamp(0.5 - sd / pxw, 0.0, 1.0);
	float zi = floor(w.x / 12.0);
	for (int i = -2; i <= 2; i++) {
		float id = zi + float(i);
		// nur Bäusche, deren Mitte wirklich auf der Bank liegt
		float mx = (id + 0.5) * 12.0;
		if (!brett_zelle(ivec2(int(floor(mx / T)), c.y))) {
			continue;
		}
		vec4 h = hash42(vec2(id, float(c.y) * 3.0 + 1.0));
		bausch(l, vec2(mx - float(c.x) * T + (h.x - 0.5) * 4.0, 12.0 + h.y * 4.0), mix(7.5, 13.0, h.z), pxw, 0.3, s, hoch, deckung);
	}
	if (deckung <= 0.0) {
		return erg;
	}
	vec3 n = normalize(s.xyz / s.w);
	float tief = smoothstep(2.0, 24.0, l.y);
	vec3 a = mix(lin(farbe_brett.rgb), lin(farbe_brett_dunkel.rgb) * vec3(0.86, 0.80, 1.0), tief);
	a *= 0.93 + 0.12 * fasern(w);
	vec3 lc = beleuchte(a, n, mix(0.85, 1.0, smoothstep(0.0, 8.0, hoch)));
	// klare helle Oberkante zum Daraufspringen, zarter goldener Saum
	lc = mix(lc, vec3(1.0, 0.97, 0.90) * 1.02, (1.0 - smoothstep(1.0, 6.0, l.y)) * 0.65);
	lc += vec3(0.9, 0.45, 0.6) * pow(1.0 - n.z, 2.0) * 0.14 * tief;
	return ueber(vec4(lc * deckung, deckung), erg);
}

void fragment() {
	vec2 p = welt / T;
	float pxw = max(fwidth(welt.x), 0.05);
	ivec2 zc = ivec2(floor(p));
	vec4 erg = vec4(0.0);

	vec3 k = kante(p, RA, RI);
	float sd = k.x * T;
	if (sd < 14.0) {
		vec3 n;
		vec3 ng;
		float hoch;
		float deckung;
		watte(welt, pxw, n, hoch, deckung, ng);
		deckung = max(deckung, clamp(0.5 - (sd + 6.0) / pxw, 0.0, 1.0));
		if (deckung > 0.0) {
			vec4 gb = grob(p);
			float tiefe = max(-sd, (gb.g * 6.0 - 0.5) * T);
			vec4 ok = oberkante(zc);
			if (ok.w < 0.5) {
				// Bausch ragt seitlich über die Kante: Höhe von der Spalte daneben nehmen
				ok = oberkante(zc + ivec2((p.x - floor(p.x)) < 0.5 ? -1 : 1, 0));
			}
			float dy = ok.w > 0.5 ? welt.y - ok.x : 200.0;
			vec3 weiss = lin(farbe_oben_hell.rgb);
			vec3 flieder = mix(lin(farbe_oben.rgb), lin(farbe_erde.rgb), 0.45);
			vec3 innen = lin(farbe_erde.rgb) * vec3(1.05, 0.98, 1.08);
			// oben weiß, darunter flieder, in der Tiefe violett; die Grenzen folgen den Bäuschen
			float welle = (fbm3(welt / 70.0) - 0.5) * 46.0 - n.y * 9.0;
			vec3 a = mix(weiss, flieder, smoothstep(6.0, 44.0, dy + welle * 0.6));
			a = mix(a, innen, smoothstep(34.0, 130.0, tiefe + welle));
			a = mix(a, lin(farbe_erde_dunkel.rgb), smoothstep(120.0, 260.0, tiefe + welle) * 0.8);
			// Seiten bleiben hell wie Zuckerwatte
			float rand = 1.0 - smoothstep(4.0, 34.0, -sd);
			a = mix(a, mix(weiss, flieder, 0.35), rand * 0.65 * smoothstep(-0.9, 0.2, -k.z + 0.4));
			a *= 0.92 + 0.14 * fasern(welt);
			// große Beulen und kleine Bäusche zusammen
			float klein = mix(0.34, 0.86, rand);
			vec3 nn = normalize(mix(ng, n, klein));
			float ao = mix(0.72, 1.0, smoothstep(1.0, 16.0, hoch));
			ao = mix(ao, 1.0, smoothstep(60.0, 200.0, tiefe) * 0.5);
			// Unterseiten liegen im Schatten
			float unten = smoothstep(0.2, 0.9, k.z) * (1.0 - smoothstep(2.0, 26.0, -sd));
			a *= mix(vec3(1.0), vec3(0.72, 0.64, 0.92), unten);
			vec3 c = beleuchte(a, nn, ao);
			c *= mix(vec3(1.0), vec3(0.86, 0.78, 1.04), smoothstep(0.1, 0.9, nn.y));
			c *= mix(vec3(1.0), vec3(1.10, 1.08, 1.05), smoothstep(0.2, 0.8, -nn.y));
			// Watte streut das Licht: oben fast ohne Schatten
			c = mix(c, a * vec3(1.04, 1.0, 1.0), 0.28 * (1.0 - smoothstep(10.0, 90.0, dy)));
			// Licht scheint am Rand durch: rosa Saum
			c += vec3(1.0, 0.48, 0.66) * pow(1.0 - n.z, 2.0) * (0.05 + 0.16 * rand);
			// helle Lauffläche
			c = mix(c, vec3(1.0, 0.98, 0.95), (1.0 - smoothstep(-6.0, 9.0, dy)) * 0.5);
			c += vec3(1.0, 0.92, 0.72) * sternchen(welt, pxw) * smoothstep(26.0, 60.0, tiefe) * 0.9;
			c += vec3(2.2, 0.75, 0.18) * gb.b * gb.b * 0.45 * (0.85 + 0.15 * sin(TIME * 2.0 + welt.x * 0.01));
			erg = vec4(c * deckung, deckung);
		}
	}

	if (brett_zelle(zc)) {
		erg = ueber(bank(welt, zc, pxw), erg);
	}

	vec3 gerade = erg.rgb / max(erg.a, 1e-4);
	gerade = aus(stimmung_farbe(gerade));
	COLOR = vec4(gerade * erg.a, erg.a);
}
