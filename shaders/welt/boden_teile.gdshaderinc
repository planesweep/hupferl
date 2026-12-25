// Gemeinsame Teile der Boden-Schattierer für Schnee, Wasser und Wolken (Bereich welt).
// Kommt nach boden.gdshaderinc. Die Namen hier sind neu, damit Kopien von boden_wiese.gdshader nicht kollidieren.

// Wie sehr eine Stelle im Boden zu einer Unterseite gehört (Decke, Überhang), 0..1.
// Stetig gemessen: wie schnell der Abstand zur Luft nach unten hin abnimmt.
float unterseite(vec2 p, float sd, float ra, float ri) {
	float u = 0.0;
	if (-sd < 24.0) {
		float sd_tiefer = kante(p + vec2(0.0, 12.0 / T), ra, ri).x * T;
		u = smoothstep(0.25, 0.9, (sd_tiefer - sd) / 12.0) * (1.0 - smoothstep(2.0, 24.0, -sd));
	}
	return u;
}

// Abstand in Pixeln unter einer waagrechten Bodenunterseite über (x0, y), bis knapp zwei Kacheln; sonst -1.
// An gerundeten Ecken gibt es keine Unterseite (dort hängt nichts herab).
float unter_decke(float x0, float y, float ra, float ri) {
	ivec2 c = ivec2(floor(vec2(x0, y) / T));
	float basis = 0.0;
	bool hat = false;
	if (fest(c) < 0.5) {
		if (fest(c + ivec2(0, -1)) > 0.5) {
			basis = float(c.y) * T;
			hat = true;
		} else if (fest(c + ivec2(0, -2)) > 0.5) {
			basis = float(c.y - 1) * T;
			hat = true;
		}
	}
	float erg = -1.0;
	if (hat) {
		vec3 kw = kante(vec2(x0, basis + 2.0) / T, ra, ri);
		if (kw.z > 0.92) {
			erg = y - basis;
		}
	}
	return erg;
}

// Gerundete Schnittmenge zweier Abstandsfelder (Radius r)
float schnitt_rund(float a, float b, float r) {
	vec2 u = max(vec2(r + a, r + b), vec2(0.0));
	return min(-r, max(a, b)) + length(u);
}

// Bauschige Beulen (Wattebäusche): x = Höhe 0..1, yz = Lage im Bausch (-1..1, für die Kugelnormale),
// z = Zellgröße in Pixeln, salz verschiebt das Muster
vec3 bausch(vec2 w, float z, float salz) {
	vec2 zi = floor(w / z);
	float best = 9.0;
	vec2 bd = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			vec3 h = vec3(hash22(id + salz), hash12(id + salz * 1.7));
			vec2 m = (id + 0.2 + 0.6 * h.xy) * z;
			float r = z * mix(0.62, 0.86, h.z);
			vec2 d = (w - m) / r;
			float l = dot(d, d);
			if (l < best) {
				best = l;
				bd = d;
			}
		}
	}
	return vec3(max(1.0 - best, 0.0), bd);
}

// Normale aus einer Bauschlage (Kugelkappe)
vec3 bausch_normale(vec2 d, float staerke) {
	vec2 q = d * staerke;
	return vec3(q, sqrt(max(1.0 - dot(q, q), 0.05)));
}

// Steinchen in Zellen der Größe z: vec4(Zufall für die Farbe, Rundung, Wölbung unten, Deckung),
// n = Normale, kontakt = Schatten daneben (1 = keiner). anteil = wie viele Zellen einen Stein haben.
vec4 steinchen(vec2 w, float pxw, float z, float anteil, float rmin, float rmax, float salz, out vec3 n, out float kontakt) {
	vec2 zi = floor(w / z);
	float best = 9.0;
	vec2 bd = vec2(0.0, -1.0);
	vec4 bh = vec4(0.0);
	float br = 6.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = zi + vec2(float(i), float(j));
			vec4 h = hash42(id + salz);
			if (h.w > anteil) {
				continue;
			}
			vec2 m = (id + 0.2 + 0.6 * h.xy) * z;
			float r = mix(rmin, rmax, h.z * h.z);
			float a = h.x * 6.2832;
			vec2 d = w - m;
			vec2 dr = vec2(cos(a) * d.x + sin(a) * d.y, -sin(a) * d.x + cos(a) * d.y);
			dr.y /= mix(0.6, 0.95, h.y);
			float l = length(dr) / r;
			if (l < best) {
				best = l;
				bd = d;
				bh = h;
				br = r;
			}
		}
	}
	float cov = clamp((1.0 - best) * br * 0.75 / pxw + 0.5, 0.0, 1.0);
	vec2 dir = normalize(bd + vec2(0.001));
	float richtung = dot(dir, vec2(0.42, 0.9)) * 0.5 + 0.5;
	kontakt = 1.0 - (1.0 - smoothstep(0.92, 1.6, best)) * mix(0.15, 0.6, richtung);
	float rund = min(best, 1.0);
	vec2 nxy = dir * pow(rund, 1.6) * 0.95;
	n = vec3(nxy, sqrt(max(1.0 - dot(nxy, nxy), 0.0)));
	return vec4(fract(bh.z * 7.0 + bh.w * 3.0), rund, smoothstep(0.2, 1.0, dir.y * rund), cov);
}

// Funkeln in Zellen der Größe z: kleine vierstrahlige Glitzerpunkte, die nacheinander aufblitzen
float glitzern(vec2 w, float z, float anteil, float salz) {
	vec2 zi = floor(w / z);
	vec4 h = hash42(zi + salz);
	float erg = 0.0;
	if (h.w < anteil) {
		vec2 m = (zi + 0.25 + 0.5 * h.xy) * z;
		float puls = pow(max(sin(TIME * mix(1.2, 2.4, h.z) + h.x * 40.0), 0.0), 6.0);
		vec2 q = abs(w - m);
		float r = mix(2.0, 4.5, h.y) * puls;
		float strahl = exp(-q.x * q.x / 0.35 - q.y * q.y / (r * r * 0.25 + 0.01))
				+ exp(-q.y * q.y / 0.35 - q.x * q.x / (r * r * 0.25 + 0.01));
		float kern = exp(-dot(q, q) / 1.2) * puls;
		erg = clamp(strahl * 0.8 + kern, 0.0, 1.0);
	}
	return erg;
}
