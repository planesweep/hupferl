// Kopfputz, Kleidung und Werkzeug der besonderen Bewohner. Wird von held.gdshaderinc eingebunden (ART 6 bis 10):
//   6 = Buddel (Maulwurf), 7 = Oma Yeti, 8 = Löschi (Feuerwehrfrosch), 9 = Ritter Igel, 10 = Schweini (Konditorin)
//   vec3 kopfputz(vec3 q, vec3 s, vec3 r)           q = Punkt im Kopf, s = dasselbe mit |x|
//   vec3 kleidung(vec3 p, vec3 k, float q, vec3 r)  k = Punkt im Rumpf, q = Streckung
//   vec4 teilfarbe(vec3 p, vec3 n, float m)         a < 0 = gehört nicht dazu
// Zusätzliche Gelenke: j[20] = Strickzeug (xyz Mitte, w = an) oder Helm (x = 1: über die Augen gerutscht, y = Kippen)
//                      j[21] = Klappern der Nadeln oder Richtung des Holzschwerts (w = an)

#if ART == 6
// Gelber Bauhelm mit Krempe, Rippen und Stirnlampe
vec3 kopfputz(vec3 q, vec3 s, vec3 r) {
	vec3 h = dreh(vec3(-0.12, 0.0, 0.05)) * (q - vec3(0.0, 0.215, -0.035));
	float d = smax(ell(h, vec3(0.575, 0.500, 0.590)), 0.055 - h.y, 0.04);
	vec3 k = vec3(h.x, h.y - 0.075, h.z - 0.075);
	d = smin(d, length(vec2(max(length(k.xz * vec2(1.0, 0.93)) - 0.585, -0.10) * 0.55, k.y)) - 0.034, 0.045);
	float rip = smax(ell(h, vec3(0.62, 0.548, 0.638)), abs(abs(h.x) - 0.205) - 0.028, 0.03);
	rip = min(rip, smax(ell(h, vec3(0.62, 0.560, 0.650)), abs(h.x) - 0.050, 0.03));
	d = smin(d, smax(rip, 0.12 - h.y, 0.03), 0.02);
	r = uu(r, vec3(d * 0.85, M_HELM, 0.0));
	vec3 l = h - vec3(0.0, 0.245, 0.555);
	r = uu(r, vec3(smax(length(l.xy) - 0.142, abs(l.z) - 0.075, 0.03), M_METALL, 0.0));
	r = uu(r, vec3(ell(l - vec3(0.0, 0.0, 0.055), vec3(0.108, 0.108, 0.060)), M_LAMPE, 0.0));
	return r;
}

vec3 kleidung(vec3 p, vec3 k, float q, vec3 r) {
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	if (m == M_HELM) {
		return vec4(mix(hex(0xf0a010), hex(0xffd83a), smoothstep(-0.2, 0.9, n.y)) * (0.96 + 0.08 * fbm(p * 7.0)), 0.62);
	}
	if (m == M_METALL) {
		return vec4(hex(0x5a5a6a), 0.55);
	}
	if (m == M_PFOTE) {
		return vec4(mix(hex(0xf08a86), hex(0xffb4a6), fbm(p * 6.0)), 0.0);
	}
	return vec4(-1.0);
}
#endif

#if ART == 7
// Oma: Dutt mit Schleife, runde Goldbrille, zwei winzige Zähnchen
vec3 kopfputz(vec3 q, vec3 s, vec3 r) {
	// das Gesicht ist fast kahl und blau, drumherum lange Zotteln
	float ge = length((q - vec3(0.0, -0.085, 0.0)).xy / vec2(0.415, 0.330));
	if (r.y == M_FELL) {
		r.z *= mix(0.13, 1.0, max(smoothstep(0.86, 1.16, ge), step(q.z, 0.0)));
	}
	vec3 b = q - vec3(0.0, 0.665 + 0.02 * j[16].x, -0.10);
	r = su(r, vec3(ell(b, vec3(0.235, 0.205, 0.225)), M_HAAR, 0.050), 0.03);
	vec3 bq = b + vec3(0.0, 0.150, 0.0);
	r = uu(r, vec3(length(vec2(length(bq.xz) - 0.170, bq.y)) - 0.042, M_STOFF, 0.0));
	// Pony: zwei weiche Büschel
	float po = kapsel(q, vec3(0.0, 0.50, 0.26), vec3(0.10, 0.335, 0.475), 0.105, 0.030);
	po = smin(po, kapsel(q, vec3(-0.10, 0.50, 0.24), vec3(-0.13, 0.345, 0.460), 0.100, 0.030), 0.04);
	r = uu(r, vec3(po, M_HAAR, 0.055));
	// Brille
	vec3 g = s - vec3(AUGE_POS.x, AUGE_POS.y - 0.020, 0.600 - 0.10 * (s.x - AUGE_POS.x));
	float br = length(vec2(length(g.xy) - 0.182, g.z)) - 0.0185;
	br = min(br, kapsel(s, vec3(0.0, 0.045, 0.625), vec3(0.035, 0.035, 0.620), 0.0165, 0.0165));
	br = min(br, kapsel(s, vec3(0.385, 0.035, 0.575), vec3(0.560, 0.075, 0.180), 0.016, 0.014));
	r = uu(r, vec3(br, M_METALL, 0.0));
	vec3 z = s - vec3(0.082, -0.262, 0.615);
	r = uu(r, vec3(kapsel(z, vec3(0.0), vec3(0.004, 0.070, 0.010), 0.030, 0.010), M_ZAHN, 0.0));
	return r;
}

// Stricknadeln und das angefangene Stück Schal
vec3 kleidung(vec3 p, vec3 k, float q, vec3 r) {
	if (j[20].w < 0.5) {
		return r;
	}
	vec3 l = p - j[20].xyz;
	float w = j[21].x;
	float na = kapsel(l, vec3(0.330, -0.060, -0.080), vec3(-0.200, 0.190 + 0.06 * w, 0.070), 0.020, 0.012);
	na = min(na, kapsel(l, vec3(-0.330, -0.060, -0.080), vec3(0.200, 0.190 - 0.06 * w, 0.110), 0.020, 0.012));
	na = min(na, min(length(l - vec3(0.340, -0.065, -0.085)), length(l - vec3(-0.340, -0.065, -0.085))) - 0.045);
	r = uu(r, vec3(na, M_HOLZ, 0.0));
	// gestrickter Lappen hängt von den Nadeln
	vec3 s = l - vec3(0.0, -0.190, 0.085);
	s.z += 0.030 * sin(s.y * 11.0 + j[21].y) + 0.10 * s.x * s.x;
	float ma = 0.008 * (abs(sin(s.x * 46.0)) + abs(sin(s.y * 34.0 + 1.6 * abs(sin(s.x * 23.0)))));
	return uu(r, vec3((rbox(s, vec3(0.170, 0.225, 0.040), 0.035) - ma) * 0.75, M_WOLLE, 0.0));
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	if (m == M_HAAR) {
		return vec4(mix(hex(0xaab4dc), hex(0xe4e8fa), fbm(p * 7.0)), 0.0);
	}
	if (m == M_STOFF) {
		return vec4(hex(0xff6f9a), 0.12);
	}
	if (m == M_METALL) {
		return vec4(hex(0xffc23a), 0.75);
	}
	if (m == M_PFOTE) {
		return vec4(mix(hex(0x86a8e0), hex(0xb0ccf4), fbm(p * 6.0)), 0.0);
	}
	if (m == M_HOLZ) {
		return vec4(length(p - j[20].xyz) > 0.325 ? hex(0xff5a7a) : hex(0xf2c27a), 0.45);
	}
	if (m == M_WOLLE) {
		float st = mod(floor((p.y - j[20].y + 0.60) / 0.082), 3.0);
		vec3 c = st < 0.5 ? hex(0xff5f7a) : (st < 1.5 ? hex(0xfff0dc) : hex(0x46b8e8));
		return vec4(c * (0.80 + 0.30 * abs(sin(p.x * 46.0))), 0.0);
	}
	return vec4(-1.0);
}
#endif

#if ART == 8
// Frosch: Augen sitzen oben auf dem Kopf, dahinter der rote Feuerwehrhelm
vec3 kopfputz(vec3 q, vec3 s, vec3 r) {
	r = su(r, vec3(ell(s - AUGE_POS + vec3(0.0, 0.010, 0.080), vec3(0.232, 0.245, 0.195)), M_FELL, 0.0), 0.10);
	vec3 h = dreh(vec3(0.16, 0.0, 0.0)) * (q - vec3(0.0, 0.330, -0.140));
	float d = smax(ell(h, vec3(0.480, 0.445, 0.480)), 0.030 - h.y, 0.03);
	// Krempe, hinten lang wie bei der Feuerwehr
	vec3 k = vec3(h.x, h.y - 0.040 + 0.16 * min(h.z, 0.0) * min(h.z, 0.0), h.z + 0.095);
	d = smin(d, length(vec2(max(length(k.xz * vec2(1.02, 0.86)) - 0.520, -0.10) * 0.55, k.y)) - 0.030, 0.04);
	float kamm = smax(ell(h, vec3(0.54, 0.560, 0.570)), abs(h.x) - 0.042, 0.03);
	d = smin(d, smax(kamm, 0.10 - h.y, 0.03), 0.02);
	r = uu(r, vec3(d * 0.85, M_HELM, 0.0));
	// goldenes Schild vorne
	vec3 l = dreh(vec3(-0.42, 0.0, 0.0)) * (h - vec3(0.0, 0.300, 0.430));
	float sch = smax(ell(l, vec3(0.135, 0.165, 0.075)), abs(l.x) * 0.85 - (l.y + 0.17) * 0.95, 0.03);
	return uu(r, vec3(sch, M_METALL, 0.0));
}

vec3 kleidung(vec3 p, vec3 k, float q, vec3 r) {
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	if (m == M_HELM) {
		return vec4(mix(hex(0xc01c1c), hex(0xff4a34), smoothstep(-0.3, 0.9, n.y)), 0.70);
	}
	if (m == M_METALL) {
		return vec4(hex(0xffcc3a), 0.72);
	}
	if (m == M_PFOTE) {
		return vec4(hex(0x7ed048), 0.42);
	}
	if (m == M_STOFF) {
		vec3 k = im_koerper(p);
		vec3 c = mix(hex(0x20305e), hex(0x3a5596), smoothstep(-0.5, 0.6, n.y));
		// gelbe Leuchtstreifen: um den Bauch und an den Ärmeln
		float st = smoothstep(0.052, 0.040, abs(k.y + 0.115));
		float bl = smoothstep(0.022, 0.012, abs(k.y + 0.115));
		for (int i = 4; i < 6; i++) {
			float a = length(p - j[i].xyz);
			float nah = step(0.32, length(k.xz * vec2(1.0, 0.8)));
			st = max(st, smoothstep(0.040, 0.030, abs(a - 0.205)) * nah);
			bl = max(bl, smoothstep(0.016, 0.008, abs(a - 0.205)) * nah);
		}
		c = mix(c, hex(0xe6ff3a), st);
		c = mix(c, hex(0xf4f6ff), bl);
		float kn = smoothstep(0.036, 0.028, length(vec2(k.x, abs(k.y - 0.03) - 0.055))) * step(0.0, k.z);
		c = mix(c, hex(0xffcc3a), kn);
		return vec4(c * (0.95 + 0.05 * sin(p.x * 120.0) * sin(p.y * 120.0)), 0.08);
	}
	return vec4(-1.0);
}
#endif

#if ART == 9
// Stacheln auf einer Kugel: Ringe um die Achse, jede Reihe versetzt
float stacheln(vec3 p, vec3 achse, float rk, float lang, float dick, int reihen) {
	vec3 a = normalize(achse);
	vec3 b = normalize(cross(vec3(1.0, 0.0, 0.0), a));
	vec3 c = cross(a, b);
	vec3 l = vec3(dot(p, c), dot(p, b), dot(p, a));
	float w = atan(l.y, l.x);
	float d = kapsel(l, vec3(0.0, 0.0, rk * 0.7), vec3(0.0, 0.0, rk + lang), dick, 0.012);
	for (int i = 1; i <= reihen; i++) {
		float t = float(i) * 0.385;
		float n = floor(TAU * sin(t) / 0.42 + 0.5);
		float seg = TAU / n;
		float vers = 0.5 * mod(float(i), 2.0);
		float wi = (floor(w / seg + 0.5 + vers) - vers) * seg;
		vec3 ri = vec3(cos(wi) * sin(t), sin(wi) * sin(t), cos(t));
		// Spitzen legen sich etwas nach hinten
		vec3 sp = ri * (rk + lang * (1.0 - 0.05 * float(i))) + vec3(0.0, 0.0, 0.05 * float(i));
		d = min(d, kapsel(l, ri * rk * 0.7, sp, dick, 0.012));
	}
	return d;
}

// Stachelkleid, runde Öhrchen und ein Ritterhelm, der ihm über die Augen rutschen kann
vec3 kopfputz(vec3 q, vec3 s, vec3 r) {
	float unten = j[20].x;
	r = uu(r, vec3(stacheln(q - vec3(0.0, 0.02, -0.02), vec3(0.0, 0.10, -1.0), 0.47, 0.33, 0.092, 4) * 0.70, M_STACHEL, 0.0));
	vec3 oq = s - vec3(0.435, 0.265, 0.130);
	r = su(r, vec3(ell(oq, vec3(0.140, 0.140, 0.075)), M_FELL, 0.028), 0.05);
	r = uu(r, vec3(ell(oq - vec3(-0.005, -0.008, 0.055), vec3(0.090, 0.090, 0.042)), M_OHR, 0.012));
	// Helm
	vec3 h = dreh(vec3(mix(-0.30, 0.04, unten) + j[20].y, 0.0, 0.0)) * (q - vec3(0.0, mix(0.330, 0.040, unten), mix(-0.010, 0.060, unten)));
	float offen = mix(0.045, -0.34, unten);
	float d = smax(ell(h, vec3(0.545, 0.470, 0.560)), offen - h.y, 0.03);
	// Wulst am unteren Rand und Grat
	float rr = sqrt(max(0.0, 1.0 - offen * offen / 0.2209));
	d = smin(d, length(vec2(length(h.xz * vec2(1.0, 0.973)) - 0.550 * rr, h.y - offen)) - 0.040, 0.02);
	float grat = smax(ell(h, vec3(0.60, 0.515, 0.612)), abs(h.x) - 0.045, 0.02);
	d = smin(d, smax(grat, offen - h.y, 0.02), 0.02);
	r = uu(r, vec3(d * 0.85, M_METALL, 0.0));
	// roter Federbusch
	vec3 f = h - vec3(0.0, 0.470, -0.020);
	float w = 0.10 * sin(j[15].w * 0.5 + 1.0) + 0.25 * j[16].x;
	float fe = kapsel(f, vec3(0.0), vec3(0.03 * w, 0.200, -0.060), 0.050, 0.105);
	fe = smin(fe, kapsel(f, vec3(0.03 * w, 0.200, -0.060), vec3(0.10 * w, 0.215, -0.300 + 0.10 * w), 0.115, 0.095), 0.05);
	fe = smin(fe, kapsel(f, vec3(0.10 * w, 0.215, -0.300 + 0.10 * w), vec3(0.18 * w, 0.040, -0.450 + 0.16 * w), 0.095, 0.035), 0.05);
	return uu(r, vec3(fe, M_FEDER, 0.055));
}

// Brustpanzer, Rückenstacheln, Holzschild am linken Arm, Holzschwert in der rechten Pfote
vec3 kleidung(vec3 p, vec3 k, float q, vec3 r) {
	float pa = smax(ell(k, vec3(0.432 / sqrt(q), 0.450 * q, 0.402 / sqrt(q))), -0.13 - k.y, 0.03);
	pa = smin(pa, length(vec2(length(k.xz * vec2(1.0, 1.08)) - 0.412 / sqrt(q), k.y + 0.13)) - 0.034, 0.02);
	r = uu(r, vec3(pa * 0.9, M_HELM, 0.0));
	r = uu(r, vec3(stacheln(k - vec3(0.0, 0.0, -0.02), vec3(0.0, 0.05, -1.0), 0.30, 0.290, 0.085, 3) * 0.70, M_STACHEL, 0.0));
	vec3 n = normalize(dreh(j[1].xyz) * vec3(0.55, 0.05, 0.85));
	vec3 l = p - j[4].xyz - n * 0.135;
	float t = dot(l, n);
	float rad = length(l - n * t);
	r = uu(r, vec3(smax(rad - 0.275, abs(t + 0.30 * rad * rad) - 0.030, 0.025), M_HOLZ, 0.0));
	r = uu(r, vec3(length(vec2(rad - 0.270, t + 0.020)) - 0.034, M_METALL, 0.0));
	r = uu(r, vec3(ell(vec3(rad, t - 0.020, 0.0), vec3(0.085, 0.060, 0.085)), M_METALL, 0.0));
	if (j[21].w > 0.5) {
		vec3 ri = normalize(j[21].xyz);
		vec3 qu = normalize(cross(ri, vec3(0.0, 0.0, 1.0)));
		vec3 h = p - j[5].xyz;
		vec3 e = vec3(dot(h, qu), dot(h, ri), dot(h, cross(ri, qu)));
		float kl = smax(rbox(e - vec3(0.0, 0.430, 0.0), vec3(0.062, 0.310, 0.026), 0.024), abs(e.x) + (e.y - 0.76) * 0.9, 0.03);
		kl = min(kl, kapsel(e, vec3(0.0, -0.12, 0.0), vec3(0.0, 0.14, 0.0), 0.034, 0.034));
		kl = min(kl, kapsel(e, vec3(-0.135, 0.135, 0.0), vec3(0.135, 0.135, 0.0), 0.038, 0.038));
		r = uu(r, vec3(kl, M_HOLZ, 0.0));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	if (m == M_STACHEL) {
		vec3 q = im_kopf(p);
		vec3 k = im_koerper(p);
		float l = min(length(q - vec3(0.0, 0.02, -0.02)) - 0.50, length(k - vec3(0.0, 0.0, -0.02)) - 0.30);
		vec3 c = mix(hex(0x432818), hex(0x8a5530), smoothstep(0.02, 0.16, l));
		return vec4(mix(c, hex(0xffe6bc), smoothstep(0.170, 0.250, l)), 0.12);
	}
	if (m == M_METALL || m == M_HELM) {
		vec3 c = mix(hex(0x7c88a4), hex(0xe2e9f6), smoothstep(-0.6, 0.9, n.y)) * (0.95 + 0.10 * fbm(p * 9.0));
		if (m == M_HELM) {
			// goldener Stern auf der Brust
			vec3 k = im_koerper(p);
			float w = atan(k.x, k.y + 0.035);
			float r = length(vec2(k.x, k.y + 0.035));
			float z = abs(fract(w / TAU * 5.0 + 0.5) - 0.5) * 2.0;
			c = mix(c, hex(0xffc42e), smoothstep(0.006, -0.006, r - mix(0.125, 0.062, z)) * step(0.0, k.z));
		} else if (j[20].x > 0.3) {
			// Sehschlitze
			vec3 q = im_kopf(p);
			float sl = max(abs(abs(q.x) - 0.215) - 0.125, abs(q.y - 0.055) - 0.038);
			c = mix(c, hex(0x18141c), smoothstep(0.012, -0.004, sl) * step(0.0, q.z));
		}
		return vec4(c, 0.72);
	}
	if (m == M_FEDER) {
		return vec4(mix(hex(0xb8141c), hex(0xff4a3c), fbm(p * 6.0)), 0.0);
	}
	if (m == M_HOLZ) {
		vec3 n2 = normalize(dreh(j[1].xyz) * vec3(0.55, 0.05, 0.85));
		vec3 l = p - j[4].xyz - n2 * 0.135;
		if (length(l) < 0.34) {
			// Schild: rot und weiß geviertelt
			vec3 re = normalize(cross(vec3(0.0, 1.0, 0.0), n2));
			float vi = step(0.0, dot(l, re) * l.y);
			return vec4(mix(hex(0xe8413c), hex(0xfff4e0), vi) * (0.92 + 0.12 * fbm(p * vec3(4.0, 22.0, 4.0))), 0.30);
		}
		return vec4(mix(hex(0xc88a48), hex(0xf2c684), fbm(p * vec3(8.0, 3.0, 8.0))), 0.20);
	}
	return vec4(-1.0);
}
#endif

#if ART == 10
// Schwein: geknickte Ohren und eine riesige Kochmütze
vec3 kopfputz(vec3 q, vec3 s, vec3 r) {
	float w = j[16].x * 0.5;
	vec3 a0 = vec3(0.350, 0.330, 0.060);
	vec3 a1 = vec3(0.555, 0.480 + 0.10 * w, 0.110);
	vec3 a2 = vec3(0.640 + 0.05 * w, 0.300 + 0.20 * w, 0.260);
	vec3 oq = s;
	oq.z = (oq.z - 0.10) * 1.35 + 0.10;
	float ohr = smin(kapsel(oq, a0, a1, 0.150, 0.125), kapsel(oq, a1, a2, 0.125, 0.030), 0.07) * 0.80;
	r = su(r, vec3(ohr, M_FELL, 0.016), 0.05);
	r = uu(r, vec3(smin(kapsel(oq, a0 + vec3(0.03, 0.0, 0.11), a1 + vec3(-0.01, -0.03, 0.09), 0.070, 0.060), kapsel(oq, a1 + vec3(-0.01, -0.03, 0.09), a2 + vec3(-0.01, 0.0, 0.03), 0.060, 0.010), 0.03) * 0.80, M_OHR, 0.010));
	vec3 h = dreh(vec3(0.10, 0.0, 0.14)) * (q - vec3(-0.030, 0.445, -0.030));
	float band = smax(length(h.xz) - 0.335 - 0.05 * h.y, abs(h.y - 0.080) - 0.105, 0.03);
	float puff = ell(h - vec3(0.0, 0.330, 0.0), vec3(0.385, 0.185, 0.385));
	float wi = atan(h.z, h.x);
	float seg = TAU / 7.0;
	float wz = (floor(wi / seg) + 0.5) * seg;
	puff = smin(puff, length(h - vec3(cos(wz) * 0.300, 0.330, sin(wz) * 0.300)) - 0.185, 0.06);
	puff = smin(puff, ell(h - vec3(0.02, 0.455, 0.0), vec3(0.260, 0.150, 0.260)), 0.08);
	// Falten laufen ins Band
	band -= 0.010 * cos(wi * 14.0) * smoothstep(0.05, 0.18, h.y);
	return uu(r, vec3(smin(band, puff, 0.05) * 0.85, M_STOFF, 0.0));
}

// Weiße Schürze mit Latz und Band um den Bauch
vec3 kleidung(vec3 p, vec3 k, float q, vec3 r) {
	float sch = ell(k, vec3(0.455 / sqrt(q), 0.440 * q, 0.430 / sqrt(q)));
	float br = mix(0.36, 0.215, smoothstep(-0.02, 0.10, k.y));
	sch = smax(sch, max(abs(k.x) - br, max(0.02 - k.z, k.y - 0.215)), 0.03);
	r = uu(r, vec3(sch * 0.9, M_STOFF, 0.0));
	return uu(r, vec3(length(vec2(length(k.xz * vec2(1.0, 1.06)) - 0.415 / sqrt(q), (k.y + 0.02) * 0.65)) - 0.026, M_STOFF, 0.0));
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	if (m == M_STOFF) {
		vec3 k = im_koerper(p);
		vec3 c = hex(0xfffaf6) * (0.95 + 0.05 * sin(p.x * 120.0) * sin(p.y * 120.0));
		if (p.y < j[2].y - 0.10) {
			// rosa Saum und Tasche mit Herz
			float ta = max(abs(k.x) - 0.130, abs(k.y + 0.135) - 0.085);
			c = mix(c, hex(0xff8fb4), smoothstep(0.016, 0.008, abs(ta)) * step(0.0, k.z));
			vec2 hz = vec2(abs(k.x), k.y + 0.125) / 0.062;
			float he = length(vec2(hz.x, hz.y - 0.62 * sqrt(hz.x + 0.0001))) - 1.0;
			c = mix(c, hex(0xff5f8f), smoothstep(0.10, -0.05, he) * step(0.0, k.z));
			c = mix(c, hex(0xff8fb4), smoothstep(0.415, 0.440, length(k.xz)) * step(abs(k.y + 0.02), 0.05));
		}
		return vec4(c, 0.05);
	}
	return vec4(-1.0);
}
#endif
