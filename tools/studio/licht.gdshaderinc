// Strahlen, Fell und Licht. Wird NACH map() und farbe() eingebunden:
//   vec3 map(vec3 p)                       -> Abstand, Material, Felllänge
//   vec4 farbe(vec3 p, vec3 n, float mat)  -> Farbe (linear), Glanz 0..1 (über 1 = leuchtet selbst)
//   float maske(float mat)                 -> 1 = im Spiel einfärbbar
//   vec3 kaemmen(vec3 p, float mat)        -> Richtung, in die das Fell fällt

vec3 normale(vec3 p) {
	vec2 e = vec2(0.002, -0.002);
	return normalize(e.xyy * map(p + e.xyy).x + e.yyx * map(p + e.yyx).x + e.yxy * map(p + e.yxy).x + e.xxx * map(p + e.xxx).x);
}

float schatten(vec3 ro, vec3 rd) {
	float res = 1.0;
	float t = 0.05;
	for (int i = 0; i < 30; i++) {
		float h = map(ro + rd * t).x;
		res = min(res, 0.5 + 0.5 * h / (0.16 * t));
		if (res <= 0.0 || t > 3.0) {
			break;
		}
		t += clamp(h, 0.025, 0.25);
	}
	res = max(res, 0.0);
	return res * res * (3.0 - 2.0 * res);
}

float verdeckung(vec3 p, vec3 n) {
	float o = 0.0;
	float w = 1.0;
	for (int i = 1; i <= 5; i++) {
		float d = 0.055 * float(i);
		o += w * max(0.0, d - map(p + n * d).x);
		w *= 0.72;
	}
	return clamp(1.0 - 1.9 * o, 0.0, 1.0);
}

// Beleuchtung: warmes Hauptlicht oben links vorne, kühler Himmel, warmer Boden, heller Randschein von hinten
vec3 beleuchten(vec3 n, vec3 v, vec3 alb, float glanz, float flausch, float sch, float ao, mat3 cam) {
	vec3 l_haupt = cam * normalize(vec3(-0.42 * licht_x, 0.82, 0.62));
	vec3 l_rand = cam * normalize(vec3(0.55 * licht_x, 0.55, -0.75));
	vec3 l_fuell = cam * normalize(vec3(0.75 * licht_x, 0.15, 0.65));
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float wick = 0.35 * flausch + 0.12;
	float diff = clamp((dot(n, l_haupt) + wick) / (1.0 + wick), 0.0, 1.0);
	float s = mix(sch, 1.0, 0.12);
	vec3 licht = vec3(2.35, 2.12, 1.80) * diff * s;
	float oben = 0.5 + 0.5 * n.y;
	licht += vec3(0.50, 0.58, 0.82) * oben * ao;
	licht += vec3(0.42, 0.26, 0.30) * (1.0 - oben) * ao;
	licht += vec3(0.30, 0.32, 0.42) * clamp(dot(n, l_fuell) * 0.6 + 0.4, 0.0, 1.0) * ao;
	vec3 c = alb * licht;
	// Licht dringt am Schattenrand in Stoff und Fell ein
	float saum = diff * (1.0 - diff) * 4.0;
	c += alb * alb * vec3(0.55, 0.22, 0.12) * saum * flausch * 0.55 * s;
	// Randschein
	float rand = pow(1.0 - ndv, 2.6);
	float hinten = clamp(dot(n, l_rand) * 0.7 + 0.45, 0.0, 1.0);
	c += mix(alb, vec3(1.0), 0.35) * vec3(0.95, 0.98, 1.15) * rand * hinten * mix(0.55, 1.15, flausch) * ao;
	// Glanz
	if (glanz > 0.0) {
		vec3 h = normalize(l_haupt + v);
		float g = clamp(glanz, 0.0, 1.0);
		float sp = pow(clamp(dot(n, h), 0.0, 1.0), mix(12.0, 180.0, g));
		c += vec3(1.0, 0.97, 0.9) * sp * mix(0.12, 2.4, g * g) * sch;
		vec3 r = reflect(-v, n);
		float himmel = smoothstep(-0.1, 0.9, r.y);
		float fres = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
		c += mix(vec3(0.25, 0.2, 0.28), vec3(0.9, 1.0, 1.25), himmel) * fres * g * ao;
	}
	return c;
}

vec3 tonwert(vec3 c) {
	// sanft in die Lichter rollen, Farben kräftig lassen
	c *= 0.80;
	vec3 x = c * (1.0 + c * 0.16) / (1.0 + c * 0.62);
	float h = dot(c, vec3(0.299, 0.587, 0.114));
	return clamp(mix(vec3(dot(x, vec3(0.299, 0.587, 0.114))), x, 1.02 + 0.04 * h), 0.0, 1.0);
}

vec3 nach_srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}

// Ein Strahl: vormultiplizierte Farbe und Deckkraft
vec4 strahl(vec3 ro, vec3 rd, mat3 cam) {
	float t = 0.0;
	vec3 sum = vec3(0.0);
	float durch = 1.0;
	bool im_fell = false;
	float sch = 1.0;
	float ao = 1.0;
	for (int i = 0; i < 190; i++) {
		vec3 p = ro + rd * t;
		vec3 h = map(p);
		if (h.x < 0.0012) {
			// Haut oder hartes Teil getroffen
			vec3 n = normale(p);
			vec4 f = farbe(p, n, h.y);
			vec3 c;
			if (modus == 1) {
				c = vec3(maske(h.y));
			} else if (f.a > 1.0) {
				c = f.rgb;
			} else {
				float fl = h.z > 0.001 ? 1.0 : 0.0;
				float grund = mix(0.96, 0.74, clamp((h.z - 0.010) / 0.035, 0.0, 1.0));   // keine dunklen Punkte zwischen kurzen Haaren
				c = beleuchten(n, -rd, f.rgb * mix(1.0, grund, fl), f.a, fl, schatten(p + n * 0.01, cam * normalize(vec3(-0.42 * licht_x, 0.82, 0.62))), verdeckung(p, n), cam);
				c = tonwert(c);
			}
			sum += durch * c;
			durch = 0.0;
			break;
		}
		float aussen = h.x - h.z;
		if (h.z > 0.001 && aussen < 0.0) {
			vec3 n = normale(p);
			if (!im_fell) {
				im_fell = true;
				sch = schatten(p + n * 0.02, cam * normalize(vec3(-0.42 * licht_x, 0.82, 0.62)));
				ao = verdeckung(p, n);
			}
			float hoch = clamp(h.x / h.z, 0.0, 1.0);
			// Haare: auf die Haut zurückrechnen und nach unten gekämmt verschieben
			vec3 unten = kaemmen(p, h.y);
			vec3 kamm = unten - n * dot(unten, n);
			// feine Haare statt Büschel: dichter, länger gekämmt, kaum grobe Flecken
			vec3 wurzel = p - n * h.x - kamm * hoch * (0.35 + hoch) * h.z * 1.05;
			float weite = fell_dichte * 1.45 * clamp(0.075 / max(h.z, 0.02), 0.62, 1.10);
			float a = rausch(wurzel * weite);
			float b = rausch(wurzel * weite * 0.42 + 11.3);
			float laenge = smoothstep(0.08, 0.72, a * 0.80 + b * 0.20);
			float dicht = smoothstep(0.0, 0.22, laenge - hoch);
			float schritt = max(h.z / 13.0, 0.0035);
			if (dicht > 0.0) {
				float al = 1.0 - exp(-dicht * schritt / h.z * 11.0);
				vec4 f = farbe(p, n, h.y);
				vec3 c;
				if (modus == 1) {
					c = vec3(maske(h.y));
				} else {
					// kurzes Fell (Schnauze, Pfoten) bleibt glatt und samtig
					float lang = clamp((h.z - 0.010) / 0.035, 0.0, 1.0);
					vec3 alb = f.rgb * mix(1.0, mix(0.66, 1.08, hoch) * (0.90 + 0.22 * a), 0.25 + 0.75 * lang);
					vec3 nn = normalize(n + (vec3(a, b, rausch(wurzel * weite + 3.3)) - 0.5) * mix(0.12, 0.50, lang));
					c = tonwert(beleuchten(nn, -rd, alb, 0.0, 1.0, sch, ao, cam));
				}
				sum += durch * al * c;
				durch *= 1.0 - al;
				if (durch < 0.02) {
					sum /= (1.0 - durch);
					durch = 0.0;
					break;
				}
			}
			t += schritt;
		} else {
			im_fell = false;
			t += max(aussen * 0.82, 0.003);
		}
		if (t > 9.0) {
			break;
		}
	}
	return vec4(sum, 1.0 - durch);
}

void fragment() {
	float cy = cos(cam_yaw);
	float sy = sin(cam_yaw);
	vec3 rechts = vec3(cy, 0.0, sy);
	vec3 zurueck = vec3(-sy, 0.0, cy);
	float cp = cos(cam_pitch);
	float sp = sin(cam_pitch);
	vec3 hoch = vec3(0.0, cp, 0.0) - zurueck * sp;
	vec3 zu_uns = zurueck * cp + vec3(0.0, sp, 0.0);
	mat3 cam = mat3(rechts, hoch, zu_uns);
	vec4 summe = vec4(0.0);
	vec2 px = floor(UV * bild);
	for (int a = 0; a < proben; a++) {
		for (int b = 0; b < proben; b++) {
			vec2 q = (px + (vec2(float(a), float(b)) + 0.5) / float(proben)) / bild;
			vec2 s = vec2((q.x - 0.5) * cam_hoehe * bild.x / bild.y, (0.5 - q.y) * cam_hoehe);
			vec3 ro = cam_ziel + rechts * s.x + hoch * s.y + zu_uns * 4.5;
			summe += strahl(ro, -zu_uns, cam);
		}
	}
	summe /= float(proben * proben);
	vec3 c = summe.a > 0.001 ? summe.rgb / summe.a : vec3(0.0);
	COLOR = vec4(modus == 1 ? clamp(c, 0.0, 1.0) : nach_srgb(clamp(c, 0.0, 1.0)), summe.a);
}
