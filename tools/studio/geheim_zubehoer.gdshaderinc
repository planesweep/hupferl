// Requisiten der sieben Geheimräume und Kostüme der versteckten Scherze (scripts/geheim/, scripts/witze.gd).
// j[0].z = Nummer des Bildes, j[0].x / .y = Takt (sin, cos). Vorne ist +z, Fisch und U-Boot schauen nach rechts (+x).
//   60 Tür          61 Fackel       62 Stein          63 Excalibürste   64 Bart           65 Liegestuhl     66 Sonnenschirm
//   67 Sonnencreme  68 Sonnenbrille 69 Eis            70 Sonne          71 Ananas-Haus    72 Clownfisch     73 U-Boot
//   75 Ballon       76 Häuschen     77 Opas Brille    78 (Zwiebel-)Ring 79 Sockel         80 Felskugel      81 Hut
//   82 Steintor     83 Spielautomat 84 Goldhaufen     85 Schreibtisch   86 Tasse          87 Torte          88 Lichtschalter
//   89 Roter Knopf  90 Weihnachtsmütze  91 Partyhut   92 Discokugel     94 Holzschild
#include "res://tools/studio/sdf.gdshaderinc"

float zyl(vec3 p, float r, float h, float k) {
	vec2 d = vec2(length(p.xz) - r, abs(p.y) - h) + k;
	return min(max(d.x, d.y), 0.0) + length(max(d, vec2(0.0))) - k;
}

// 2D-Form d2 zu einer Platte der halben Dicke h machen, Kanten mit Radius k gerundet
float platte(float d2, float z, float h, float k) {
	vec2 w = vec2(d2, abs(z) - h) + k;
	return min(max(w.x, w.y), 0.0) + length(max(w, vec2(0.0))) - k;
}

float seg2(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

float box2(vec2 p, vec2 b) {
	vec2 q = abs(p) - b;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
}

float fleck(vec2 p, float r) {
	return smoothstep(r + 0.012, r - 0.012, length(p));
}

vec3 holz(vec3 p, vec3 hell, vec3 dunkel) {
	float m = fbm(vec3(p.x * 9.0, p.y * 1.3, p.z * 9.0) + 3.0);
	return mix(hell, dunkel, smoothstep(0.35, 0.75, m)) * (0.90 + 0.16 * fbm(p * 14.0));
}

vec3 fels(vec3 p, vec3 hell, vec3 dunkel) {
	return mix(dunkel, hell, smoothstep(0.25, 0.75, fbm(p * 3.4))) * (0.86 + 0.24 * fbm(p * 13.0));
}

vec3 bunt(float h) {
	return 0.60 + 0.40 * cos(TAU * (h + vec3(0.0, 0.33, 0.67)));
}

#if ART == 60
// Runde Holztür im Steinbogen. Bild 0 zu, Bild 1 offen (warmes Licht)
float bogen(vec2 p, float r, float h) {
	return p.y > h ? length(p - vec2(0.0, h)) - r : max(abs(p.x) - r, -p.y);
}

vec3 map(vec3 p) {
	float b = bogen(p.xy, 0.56, 0.86);
	float st = p.y > 0.86 ? atan(p.x, p.y - 0.86) * 1.75 : p.y * 2.6;
	float fuge = 0.020 * smoothstep(0.42, 0.50, abs(fract(st) - 0.5));
	vec3 r = vec3(max(platte(abs(b - 0.10) - 0.10, p.z, 0.20, 0.07) + fuge, -p.y), 1.0, 0.0);
	r = uu(r, vec3(rbox(p - vec3(0.0, -0.03, 0.10), vec3(0.90, 0.08, 0.34), 0.06), 1.0, 0.0));
	if (j[0].z < 0.5) {
		r = uu(r, vec3(platte(b + 0.01, p.z - 0.02, 0.07, 0.03) + 0.014 * smoothstep(0.43, 0.50, abs(fract(p.x * 4.4 + 0.5) - 0.5)), 2.0, 0.0));
		r = uu(r, vec3(length(p - vec3(0.34, 0.76, 0.16)) - 0.075, 4.0, 0.0));
		// Beschläge
		r = uu(r, vec3(rbox(p - vec3(-0.18, 0.42, 0.09), vec3(0.34, 0.045, 0.03), 0.02), 5.0, 0.0));
		r = uu(r, vec3(rbox(p - vec3(-0.18, 1.02, 0.09), vec3(0.34, 0.045, 0.03), 0.02), 5.0, 0.0));
	} else {
		r = uu(r, vec3(platte(b + 0.01, p.z + 0.14, 0.03, 0.01), 3.0, 0.0));
		// Türblatt steht nach vorne offen, Angel links
		vec3 q = dreh(vec3(0.0, 1.95, 0.0)) * (p - vec3(-0.56, 0.0, 0.14));
		q.x -= 0.56;
		r = uu(r, vec3(platte(bogen(q.xy, 0.55, 0.86), q.z, 0.06, 0.03), 2.0, 0.0));
	}
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		vec3 c = fels(p, hex(0xd8cbb6), hex(0x9a8f92));
		return vec4(mix(c, hex(0x7ec85a), smoothstep(0.55, 0.9, n.y + 0.5 * fbm(p * 6.0) - 0.25)), 0.1);
	}
	if (m == 2.0) {
		return vec4(holz(p, hex(0xc4783c), hex(0x8a4a22)), 0.25);
	}
	if (m == 3.0) {
		float g = smoothstep(1.5, 0.0, length(p.xy - vec2(0.0, 0.55)));
		return vec4(mix(vec3(0.80, 0.24, 0.03), vec3(1.0, 0.84, 0.36), g), 1.5);
	}
	return vec4(m == 4.0 ? hex(0xffc42e) : hex(0x6a5a70), m == 4.0 ? 0.85 : 0.5);
}
#endif

#if ART == 61
vec3 map(vec3 p) {
	vec3 r = vec3(kapsel(p, vec3(0.0, -0.55, 0.0), vec3(0.0, 0.30, 0.16), 0.070, 0.090), 1.0, 0.0);
	vec3 q = p - vec3(0.0, 0.42, 0.20);
	float k = max(abs(length(q) - 0.24) - 0.035, q.y - 0.05);
	r = uu(r, vec3(k * 0.8, 2.0, 0.0));
	r = uu(r, vec3(ell(q - vec3(0.0, 0.02, 0.0), vec3(0.20, 0.12, 0.20)), 3.0, 0.0));
	return uu(r, vec3(rbox(p - vec3(0.0, -0.18, -0.02), vec3(0.17, 0.20, 0.06), 0.05), 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		return vec4(holz(p, hex(0xb87440), hex(0x7a4424)), 0.1);
	}
	return m == 2.0 ? vec4(hex(0x7a6a86) * (0.85 + 0.3 * fbm(p * 9.0)), 0.55) : vec4(1.0, 0.45, 0.08, 1.5);
}
#endif

#if ART == 62
vec3 map(vec3 p) {
	vec3 q = p - vec3(0.0, 0.52, 0.0);
	float d = ell(q, vec3(1.08, 0.66, 0.74));
	d = smin(d, ell(q - vec3(-0.62, -0.24, 0.22), vec3(0.50, 0.36, 0.42)), 0.18);
	d = smin(d, ell(q - vec3(0.70, -0.26, 0.10), vec3(0.46, 0.34, 0.44)), 0.18);
	d = smax(d, -kapsel(p, vec3(0.0, 0.95, 0.0), vec3(0.0, 1.4, 0.0), 0.13, 0.15), 0.08);
	d = (d - 0.09 * (fbm(p * 2.4) - 0.5) - 0.02 * fbm(p * 9.0)) * 0.80;
	vec3 r = vec3(max(d, -p.y), 1.0, 0.0);
	vec3 s = vec3(abs(p.x - 0.04), p.y, p.z);
	return uu(r, vec3(ell(s - vec3(0.27, 0.62, 0.70), vec3(0.115, 0.145, 0.08)), 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		// die Augen schielen nach oben zum Griff
		vec2 q = vec2(abs(p.x - 0.04) - 0.27, p.y - 0.62);
		vec3 c = mix(vec3(1.0), hex(0x3a2a40), fleck(q - vec2(-0.02, 0.045), 0.068));
		return vec4(mix(c, vec3(1.0), fleck(q - vec2(-0.040, 0.075), 0.022)), 0.7);
	}
	vec3 c = fels(p, hex(0xc3bcd0), hex(0x847c98));
	vec2 q = p.xy - vec2(0.04, 0.42);
	float mund = smoothstep(0.034, 0.016, abs(length(q - vec2(0.0, 0.12)) - 0.24)) * step(q.y, -0.03) * step(0.0, p.z);
	c = mix(c, hex(0x4a3a58), mund);
	c = mix(c, hex(0xe8a0a8), 0.55 * smoothstep(0.16, 0.05, length(vec2(abs(q.x) - 0.52, q.y - 0.06))) * step(0.0, p.z));
	return vec4(mix(c, hex(0x74bc52), smoothstep(0.50, 0.85, n.y + 0.55 * fbm(p * 5.0) - 0.28)), 0.08);
}
#endif

#if ART == 63
#define EIGEN_KAMM
// steckt mit den Borsten nach unten im Stein, erst beim Herausziehen sieht man, was es ist
vec3 map(vec3 p) {
	vec3 r = vec3(ell(p - vec3(0.0, 0.42, 0.0), vec3(0.24, 0.36, 0.24)), 1.0, 0.150);
	r = uu(r, vec3(kapsel(p, vec3(0.0, 0.70, 0.0), vec3(0.0, 1.72, 0.0), 0.062, 0.075), 2.0, 0.0));
	float s = rbox(p - vec3(0.0, 1.78, 0.0), vec3(0.44, 0.075, 0.11), 0.06);
	s = smin(s, length(vec3(abs(p.x) - 0.44, p.y - 1.80, p.z)) - 0.115, 0.05);
	r = uu(r, vec3(s, 3.0, 0.0));
	r = uu(r, vec3((kapsel(p, vec3(0.0, 1.85, 0.0), vec3(0.0, 2.28, 0.0), 0.090, 0.085) - 0.010 * sin(p.y * 42.0)) * 0.9, 4.0, 0.0));
	r = uu(r, vec3(length(p - vec3(0.0, 2.44, 0.0)) - 0.150, 5.0, 0.0));
	return uu(r, vec3(ring(p - vec3(0.0, 2.34, 0.0), 0.100, 0.045), 3.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		return vec4(mix(hex(0x58b8ff), hex(0xffffff), smoothstep(0.24, 0.42, length(p - vec3(0.0, 0.42, 0.0)) + 0.10 * rausch(p * 16.0))), 0.0);
	}
	if (m == 2.0) {
		return vec4(mix(hex(0xe8f2ff), hex(0xb8d4f4), smoothstep(0.02, 0.07, abs(p.x))), 0.85);
	}
	if (m == 4.0) {
		return vec4(hex(0x9a3a4a), 0.25);
	}
	return m == 5.0 ? vec4(hex(0xff3a6a), 0.95) : vec4(mix(hex(0xf0980c), hex(0xffdc4a), smoothstep(1.6, 1.95, p.y)), 0.85);
}

vec3 kaemmen(vec3 p, float m) {
	return normalize(p - vec3(0.0, 0.55, 0.0) + vec3(0.0, 0.001, 0.0));
}
#endif

#if ART == 64
// Bart, Schnurrbart und Augenbrauen im Maßstab der Figuren: gleiche Kamera, gleicher Bildausschnitt
vec3 map(vec3 p) {
	vec3 s = vec3(abs(p.x), p.y, p.z);
	float d = ell(p - vec3(0.0, 1.02, 0.60), vec3(0.25, 0.30, 0.13));
	d = smin(d, ell(p - vec3(0.0, 0.76, 0.62), vec3(0.15, 0.25, 0.10)), 0.10);
	d = smin(d, ell(s - vec3(0.20, 1.14, 0.55), vec3(0.15, 0.17, 0.13)), 0.10);
	vec3 r = vec3(d, 1.0, 0.075);
	vec3 q = transpose(dreh(vec3(0.0, 0.0, -0.45))) * (s - vec3(0.15, 1.265, 0.73));
	r = uu(r, vec3(ell(q, vec3(0.17, 0.065, 0.070)), 1.0, 0.050));
	q = transpose(dreh(vec3(0.0, 0.0, -0.25))) * (s - vec3(0.27, 1.72, 0.63));
	return uu(r, vec3(ell(q, vec3(0.17, 0.060, 0.060)), 1.0, 0.060));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	return vec4(hex(0xf6f4f8) * (0.92 + 0.10 * fbm(p * 8.0)), 0.0);
}
#endif

#if ART == 65
float tuch(vec2 p) {
	float d = seg2(p, vec2(-1.02, 1.34), vec2(-0.55, 0.62));
	d = min(d, seg2(p, vec2(-0.55, 0.62), vec2(-0.05, 0.40)));
	return min(d, seg2(p, vec2(-0.05, 0.40), vec2(1.02, 0.52)));
}

vec3 map(vec3 p) {
	vec3 r = vec3(platte(tuch(p.xy) - 0.055, p.z, 0.46, 0.035), 1.0, 0.0);
	vec3 s = vec3(p.x, p.y, abs(p.z));
	float g = kapsel(s, vec3(-1.10, 1.42, 0.50), vec3(0.62, 0.05, 0.50), 0.055, 0.055);
	g = min(g, kapsel(s, vec3(1.10, 0.55, 0.50), vec3(-0.72, 0.05, 0.50), 0.055, 0.055));
	g = min(g, kapsel(p, vec3(-1.08, 1.42, -0.54), vec3(-1.08, 1.42, 0.54), 0.060, 0.060));
	g = min(g, kapsel(p, vec3(1.08, 0.55, -0.54), vec3(1.08, 0.55, 0.54), 0.060, 0.060));
	r = uu(r, vec3(g, 2.0, 0.0));
	// Kopfkissen
	vec3 q = dreh(vec3(0.0, 0.0, 0.99)) * (p - vec3(-0.80, 1.14, 0.0));
	return uu(r, vec3(ell(q, vec3(0.24, 0.13, 0.40)), 3.0, 0.030));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		float st = smoothstep(0.44, 0.50, abs(fract(p.z * 2.7) - 0.5) * 2.0);
		return vec4(mix(hex(0xffffff), hex(0xff5a6e), st) * (0.92 + 0.12 * rausch(p * 40.0)), 0.0);
	}
	return m == 2.0 ? vec4(holz(p, hex(0xe0a35e), hex(0xb0723a)), 0.3) : vec4(hex(0xffd23b), 0.0);
}
#endif

#if ART == 66
vec3 map(vec3 p) {
	vec3 q = transpose(dreh(vec3(0.0, 0.0, 0.16))) * p;
	vec3 r = vec3(kapsel(q, vec3(0.0, -0.05, 0.0), vec3(0.0, 2.62, 0.0), 0.050, 0.045), 2.0, 0.0);
	vec3 c = q - vec3(0.0, 0.92, 0.0);
	// jede der acht Bahnen wölbt sich ein wenig, unten Bögen
	float bahn = abs(fract(atan(c.x, c.z) / TAU * 8.0) - 0.5) * 2.0;
	float kugel = length(c) - 1.62 + 0.050 * bahn * bahn;
	float d = max(abs(kugel) - 0.030, 1.78 + 0.07 * bahn - q.y) * 0.75;
	r = uu(r, vec3(d - 0.012, 1.0, 0.0));
	r = uu(r, vec3(length(q - vec3(0.0, 2.64, 0.0)) - 0.095, 3.0, 0.0));
	return uu(r, vec3(ell(p, vec3(0.36, 0.16, 0.36)), 4.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = transpose(dreh(vec3(0.0, 0.0, 0.16))) * p;
	if (m == 1.0) {
		float i = floor(atan(q.x, q.z) / TAU * 8.0 + 8.0);
		return vec4((mod(i, 2.0) < 0.5 ? hex(0xff8a3a) : hex(0xfff2c8)) * (0.92 + 0.12 * rausch(p * 34.0)), 0.05);
	}
	if (m == 4.0) {
		return vec4(hex(0xf2d9a0) * (0.88 + 0.2 * rausch(p * 40.0)), 0.0);
	}
	return m == 2.0 ? vec4(hex(0xfdfdfd), 0.5) : vec4(hex(0xffd23b), 0.6);
}
#endif

#if ART == 67
vec3 map(vec3 p) {
	// Tube steht auf dem Deckel, oben platt gefalzt
	float t = clamp((p.y - 0.30) / 1.10, 0.0, 1.0);
	float ry = mix(0.36, 0.09, t);
	float d = (length(vec2(p.x / mix(0.40, 0.58, t), p.z / ry)) - 1.0) * ry;
	vec3 r = vec3((max(d, max(0.28 - p.y, p.y - 1.42)) - 0.03) * 0.8, 1.0, 0.0);
	r = uu(r, vec3(rbox(p - vec3(0.0, 1.46, 0.0), vec3(0.62, 0.07, 0.05), 0.03), 2.0, 0.0));
	return uu(r, vec3((zyl(p - vec3(0.0, 0.14, 0.0), 0.34, 0.15, 0.05) + 0.010 * sin(atan(p.x, p.z) * 26.0)) * 0.9, 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		return vec4(hex(0xffffff), 0.5);
	}
	vec3 c = mix(hex(0xff9a1a), hex(0xffd23a), smoothstep(0.3, 1.4, p.y));
	if (p.z > 0.0) {
		// Etikett: kleine Sonne, darunter ein verschmitztes Gesicht
		vec2 s = p.xy - vec2(0.0, 1.14);
		float w = atan(s.x, s.y);
		c = mix(c, vec3(1.0), max(fleck(s, 0.13), smoothstep(0.240, 0.225, length(s)) * smoothstep(0.160, 0.175, length(s)) * smoothstep(0.1, 0.4, cos(w * 8.0))));
		vec2 q = vec2(abs(p.x), p.y - 0.74);
		c = mix(c, hex(0x4a2010), fleck(q - vec2(0.145, 0.05), 0.055));
		c = mix(c, vec3(1.0), fleck(q - vec2(0.130, 0.075), 0.018));
		c = mix(c, hex(0x4a2010), smoothstep(0.026, 0.012, abs(length(q) - 0.10)) * step(q.y, -0.02));
		c = mix(c, hex(0xff6a5a), 0.7 * smoothstep(0.08, 0.04, length(q - vec2(0.27, -0.03))));
	}
	return vec4(c, 0.65);
}
#endif

#if ART == 68
vec3 map(vec3 p) {
	vec3 s = vec3(abs(p.x), p.y, p.z);
	float g = box2(s.xy - vec2(0.47, 0.0), vec2(0.28, 0.15)) - 0.10;
	vec3 r = vec3(platte(g, p.z, 0.06, 0.05), 1.0, 0.0);
	r = uu(r, vec3(kapsel(s, vec3(0.0, 0.10, 0.0), vec3(0.22, 0.12, 0.0), 0.055, 0.060), 2.0, 0.0));
	return uu(r, vec3(platte(abs(g) - 0.045, p.z, 0.085, 0.04), 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		return vec4(hex(0xff4f7a), 0.8);
	}
	float glanz = smoothstep(0.14, 0.11, abs(fract((p.x + p.y) * 1.25) - 0.5)) * step(0.0, p.y + 0.1);
	return vec4(mix(mix(hex(0x1a1430), hex(0x4a3a8a), smoothstep(-0.25, 0.25, p.y)), hex(0xbfd8ff), glanz * 0.45), 0.95);
}
#endif

#if ART == 69
vec3 map(vec3 p) {
	vec3 q = vec3(p.x, -(p.y - 0.95), p.z);
	float w = atan(p.x, p.z);
	float rau = 0.016 * (smoothstep(0.35, 0.0, abs(sin(w * 5.0 + p.y * 9.0))) + smoothstep(0.35, 0.0, abs(sin(w * 5.0 - p.y * 9.0))));
	vec3 r = vec3((kegel(q, 1.05, 0.42, 0.05) - 0.03 + rau) * 0.85, 1.0, 0.0);
	r = uu(r, vec3(length(p - vec3(-0.20, 1.18, 0.05)) - 0.36 - 0.035 * fbm(p * 5.0), 2.0, 0.0));
	r = uu(r, vec3(length(p - vec3(0.24, 1.20, 0.0)) - 0.35 - 0.035 * fbm(p * 5.0 + 4.0), 3.0, 0.0));
	r = uu(r, vec3(length(p - vec3(0.0, 1.62, 0.02)) - 0.36 - 0.035 * fbm(p * 5.0 + 9.0), 4.0, 0.0));
	r = uu(r, vec3(length(p - vec3(0.04, 2.05, 0.05)) - 0.12, 5.0, 0.0));
	return uu(r, vec3(kapsel(p, vec3(0.04, 2.14, 0.05), vec3(0.16, 2.32, 0.05), 0.022, 0.018), 6.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		return vec4(hex(0xe8a850), 0.15);
	}
	vec3 c = m == 2.0 ? hex(0xff8ab8) : (m == 3.0 ? hex(0xfff2d8) : hex(0x8a4a2a));
	if (m == 4.0) {
		vec3 z = floor(p * 9.0);
		c = mix(c, bunt(hash31(z + 5.0)), smoothstep(0.24, 0.16, length(fract(p * 9.0) - 0.5)) * step(0.66, hash31(z)));
	}
	return m == 5.0 ? vec4(hex(0xe8203a), 0.9) : (m == 6.0 ? vec4(hex(0x4a8a2a), 0.2) : vec4(c, 0.35));
}
#endif

#if ART == 70
vec3 map(vec3 p) {
	vec3 r = vec3(ell(p, vec3(0.66, 0.66, 0.42)), 1.0, 0.030);
	float w = atan(p.x, p.y);
	float s = TAU / 12.0;
	float i = floor(w / s + 0.5);
	vec2 q = length(p.xy) * vec2(sin(w - i * s), cos(w - i * s));
	float lang = mod(i, 2.0) < 0.5 ? 1.10 : 0.98;
	return uu(r, vec3(kapsel(vec3(q, p.z * 1.5), vec3(0.0, 0.62, 0.0), vec3(0.0, lang, 0.0), 0.150, 0.055) * 0.62, 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		return vec4(mix(hex(0xff9a1a), hex(0xffc83a), smoothstep(0.65, 1.1, length(p.xy))), 0.35);
	}
	vec3 c = mix(hex(0xffc01a), hex(0xfff06a), smoothstep(-0.6, 0.6, p.y));
	vec2 q = vec2(abs(p.x), p.y);
	c = mix(c, hex(0x5a2a10), smoothstep(0.030, 0.014, abs(length(q - vec2(0.24, 0.02)) - 0.10)) * step(0.03, q.y));
	c = mix(c, hex(0x5a2a10), smoothstep(0.032, 0.016, abs(length(q - vec2(0.0, -0.06)) - 0.19)) * step(q.y, -0.13));
	c = mix(c, hex(0xff7a5a), 0.7 * smoothstep(0.13, 0.05, length(q - vec2(0.40, -0.12))));
	return vec4(c, 0.0);
}
#endif

#if ART == 71
float raute(vec3 p) {
	float w = atan(p.x, p.z);
	return abs(sin(w * 5.0 + p.y * 4.6)) * abs(sin(w * 5.0 - p.y * 4.6));
}

vec3 map(vec3 p) {
	vec3 q = p - vec3(0.0, 1.36, 0.0);
	float d = ell(q, vec3(1.06, 1.36, 1.00)) - 0.075 * smoothstep(0.0, 0.7, raute(p));
	vec3 r = vec3(smax(d, 0.02 - p.y, 0.06) * 0.75, 1.0, 0.0);
	// Blätterschopf
	for (int i = 0; i < 11; i++) {
		float a = float(i) * 2.4;
		float k = float(i) / 11.0;
		vec3 fuss = vec3(sin(a) * 0.22, 2.58, cos(a) * 0.20);
		vec3 spitze = vec3(sin(a) * mix(0.95, 0.12, k), 2.95 + 0.62 * k, cos(a) * mix(0.70, 0.10, k));
		r = uu(r, vec3(kapsel(p, fuss, spitze, 0.135, 0.030) * 0.9, 2.0, 0.0));
	}
	// Tür mit Rahmen und Knauf
	vec3 t = p - vec3(0.0, 0.0, 0.86);
	float tb = t.y > 0.62 ? length(t.xy - vec2(0.0, 0.62)) - 0.38 : max(abs(t.x) - 0.38, -t.y);
	r = uu(r, vec3(platte(tb, t.z - 0.02, 0.16, 0.05), 3.0, 0.0));
	r = uu(r, vec3(platte(abs(tb - 0.02) - 0.055, t.z - 0.06, 0.18, 0.05), 4.0, 0.0));
	r = uu(r, vec3(length(t - vec3(0.24, 0.52, 0.20)) - 0.055, 5.0, 0.0));
	// zwei runde Fenster
	for (int i = 0; i < 2; i++) {
		vec3 f = i == 0 ? p - vec3(-0.50, 1.62, 0.82) : p - vec3(0.52, 1.88, 0.72);
		f = dreh(vec3(-0.10, i == 0 ? 0.50 : -0.52, 0.0)) * f;
		r = uu(r, vec3(platte(length(f.xy) - 0.25, f.z, 0.07, 0.03), 6.0, 0.0));
		r = uu(r, vec3(ring(vec3(f.x, f.z - 0.06, f.y), 0.260, 0.060), 5.0, 0.0));
		r = uu(r, vec3(min(rbox(f - vec3(0.0, 0.0, 0.07), vec3(0.24, 0.022, 0.03), 0.01), rbox(f - vec3(0.0, 0.0, 0.07), vec3(0.022, 0.24, 0.03), 0.01)), 5.0, 0.0));
	}
	// Klingel und Ofenrohr
	vec3 k = p - vec3(0.62, 0.66, 0.84);
	r = uu(r, vec3(platte(length(k.xy) - 0.125, k.z, 0.07, 0.03), 5.0, 0.0));
	r = uu(r, vec3(length(k - vec3(0.0, 0.0, 0.08)) - 0.070, 7.0, 0.0));
	float o = kapsel(p, vec3(0.88, 1.70, 0.10), vec3(1.24, 1.78, 0.10), 0.090, 0.090);
	o = min(o, kapsel(p, vec3(1.24, 1.78, 0.10), vec3(1.26, 2.26, 0.10), 0.090, 0.090));
	return uu(r, vec3(min(o, zyl(p - vec3(1.26, 2.30, 0.10), 0.145, 0.07, 0.03)), 4.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		float ra = raute(p);
		vec3 c = mix(hex(0xc87414), hex(0xffc238), smoothstep(0.03, 0.40, ra));
		c = mix(c, hex(0x8a5a14), 0.7 * smoothstep(0.86, 0.97, ra));
		return vec4(c * (0.92 + 0.12 * fbm(p * 9.0)), 0.25);
	}
	if (m == 2.0) {
		return vec4(mix(hex(0x2f8a3a), hex(0x9ade4a), smoothstep(2.5, 3.5, p.y)), 0.3);
	}
	if (m == 3.0) {
		return vec4(holz(p, hex(0x4aa8c8), hex(0x2f7a9a)), 0.35);
	}
	if (m == 6.0) {
		return vec4(vec3(1.0, 0.70, 0.22) * (0.86 + 0.2 * fbm(p * 5.0)), 1.5);
	}
	if (m == 7.0) {
		return vec4(hex(0xff3a4a), 0.9);
	}
	return m == 4.0 ? vec4(hex(0x9aa8b8) * (0.85 + 0.25 * fbm(p * 8.0)), 0.6) : vec4(hex(0xffc42e), 0.8);
}
#endif

#if ART == 72
// der Schwanz schlägt mit j[0].x, sorgenvolle Augenbrauen
vec3 map(vec3 p) {
	float sch = j[0].x;
	vec3 q = p;
	q.z += 0.10 * sch * smoothstep(0.1, -1.0, p.x);
	float d = ell(q, vec3(0.70, 0.46, 0.33));
	d = smin(d, ell(q - vec3(0.34, 0.02, 0.0), vec3(0.42, 0.40, 0.31)), 0.12);
	d = smin(d, ell(q - vec3(-0.62, 0.0, 0.0), vec3(0.22, 0.18, 0.12)), 0.10);
	vec3 r = vec3(d, 1.0, 0.0);
	vec3 s = dreh(vec3(0.0, 0.55 * sch, 0.0)) * (q - vec3(-0.80, 0.0, 0.0));
	float fl = ell(s - vec3(-0.20, 0.14, 0.0), vec3(0.26, 0.22, 0.05));
	fl = smin(fl, ell(s - vec3(-0.20, -0.14, 0.0), vec3(0.26, 0.22, 0.05)), 0.06);
	fl = min(fl, ell(q - vec3(0.02, 0.48, 0.0), vec3(0.34, 0.20, 0.05)));
	fl = min(fl, ell(q - vec3(-0.14, -0.46, 0.0), vec3(0.18, 0.16, 0.05)));
	vec3 f = transpose(dreh(vec3(0.5 + 0.25 * sch, 0.6, 0.3))) * vec3(q.x - 0.10, q.y + 0.12, abs(q.z) - 0.36);
	fl = min(fl, ell(f - vec3(-0.14, -0.02, 0.02), vec3(0.22, 0.15, 0.045)));
	r = uu(r, vec3(fl * 0.8, 2.0, 0.0));
	vec3 a = vec3(q.x, q.y, abs(q.z));
	r = uu(r, vec3(length(a - vec3(0.50, 0.17, 0.21)) - 0.160, 3.0, 0.0));
	return uu(r, vec3(kapsel(a, vec3(0.40, 0.36, 0.30), vec3(0.62, 0.42, 0.24), 0.034, 0.030), 4.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 3.0) {
		vec3 b = normalize(vec3(p.x, p.y, abs(p.z)) - vec3(0.50, 0.17, 0.21));
		vec3 c = mix(vec3(1.0), hex(0x3a1a10), smoothstep(0.80, 0.84, dot(b, normalize(vec3(0.50, 0.10, 0.86)))));
		return vec4(mix(c, vec3(1.0), smoothstep(0.960, 0.972, dot(b, normalize(vec3(0.38, 0.40, 0.84))))), 0.85);
	}
	if (m == 4.0) {
		return vec4(hex(0x5a2410), 0.2);
	}
	vec3 c = mix(hex(0xff6a10), hex(0xffa030), smoothstep(-0.4, 0.4, p.y));
	if (m == 2.0) {
		return vec4(mix(c, hex(0x2a1420), 0.85 * smoothstep(0.98, 1.12, length(p.xy * vec2(1.0, 1.7)))), 0.35);
	}
	// drei weiße Streifen mit dunklem Rand
	float x = p.x + 0.10 * p.y * p.y;
	float s = min(abs(x - 0.18 + 0.06 * cos(p.y * 6.0)) - 0.085, min(abs(x + 0.26) - 0.075, abs(x + 0.62) - 0.045));
	c = mix(c, hex(0x2a1420), smoothstep(0.045, 0.030, s));
	c = mix(c, vec3(1.0), smoothstep(0.012, -0.004, s));
	// besorgter Mund und rosa Backen
	vec2 q = vec2(p.x - 0.62, p.y + 0.22);
	c = mix(c, hex(0x5a1a10), smoothstep(0.026, 0.012, abs(length(q) - 0.075)) * step(0.0, q.y));
	return vec4(mix(c, hex(0xff5a6a), 0.55 * smoothstep(0.09, 0.03, length(vec2(p.x - 0.42, p.y + 0.08)))), 0.45);
}
#endif

#if ART == 73
// hinten zwei runde Backen (der berühmte Popo), die Schraube dreht mit j[0].z
vec3 map(vec3 p) {
	vec3 q = p - vec3(0.0, 0.80, 0.0);
	float d = ell(q, vec3(1.55, 0.74, 0.72));
	d = smin(d, length(vec3(q.x + 1.18, q.y + 0.02, abs(q.z) - 0.30)) - 0.42, 0.10);
	d = smin(d, zyl(q - vec3(0.18, 0.86, 0.0), 0.40, 0.30, 0.10), 0.10);
	vec3 r = vec3(d, 1.0, 0.0);
	r = uu(r, vec3(zyl(q - vec3(0.18, 1.18, 0.0), 0.34, 0.05, 0.03), 2.0, 0.0));
	// Sehrohr
	float s = kapsel(q, vec3(0.10, 1.10, 0.0), vec3(0.10, 1.66, 0.0), 0.070, 0.070);
	s = min(s, kapsel(q, vec3(0.10, 1.66, 0.0), vec3(0.34, 1.72, 0.0), 0.080, 0.110));
	r = uu(r, vec3(s, 3.0, 0.0));
	r = uu(r, vec3(length(q - vec3(0.42, 1.73, 0.0)) - 0.085, 4.0, 0.0));
	// Bullaugen
	for (int i = 0; i < 3; i++) {
		vec3 f = q - vec3(-0.52 + 0.56 * float(i), 0.12, 0.64 - 0.05 * abs(float(i) - 1.0) - 0.03 * float(i));
		r = uu(r, vec3(ring(vec3(f.x, f.z, f.y), 0.195, 0.055), 2.0, 0.0));
		r = uu(r, vec3(platte(length(f.xy) - 0.19, f.z - 0.01, 0.05, 0.02), 4.0, 0.0));
	}
	// Kiel und Flossen
	r = uu(r, vec3(rbox(q - vec3(0.0, -0.72, 0.0), vec3(0.72, 0.10, 0.13), 0.06), 5.0, 0.0));
	r = uu(r, vec3(ell(vec3(q.x + 1.05, abs(q.y) - 0.62, q.z), vec3(0.28, 0.32, 0.07)) * 0.8, 5.0, 0.0));
	// Schraube zwischen den Backen
	vec3 pr = q - vec3(-1.74, 0.0, 0.0);
	float w = j[0].z * TAU / 12.0;
	pr.yz = vec2(cos(w) * pr.y - sin(w) * pr.z, sin(w) * pr.y + cos(w) * pr.z);
	float se = TAU / 3.0;
	float a = mod(atan(pr.y, pr.z) + se * 0.5, se) - se * 0.5;
	vec2 pz = length(pr.yz) * vec2(cos(a), sin(a));
	r = uu(r, vec3(ell(vec3(pr.x + pz.y * 0.5, pz.y, pz.x - 0.26), vec3(0.06, 0.13, 0.24)) * 0.7, 2.0, 0.0));
	return uu(r, vec3(kapsel(q, vec3(-1.40, 0.0, 0.0), vec3(-1.84, 0.0, 0.0), 0.080, 0.075), 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = p - vec3(0.0, 0.80, 0.0);
	if (m == 1.0) {
		vec3 c = mix(hex(0xf7a80c), hex(0xffe23a), smoothstep(-0.6, 0.7, q.y));
		c = mix(c, vec3(1.0), smoothstep(0.050, 0.035, abs(q.y + 0.26)) * step(abs(q.x), 1.3));
		// Nieten
		vec2 z = vec2(fract(q.x * 4.2) - 0.5, (q.y - 0.44) * 4.2);
		c = mix(c, hex(0xc87808), smoothstep(0.17, 0.11, length(z)) * step(abs(q.x), 1.0));
		// Auge und Lächeln vorne
		vec2 g = vec2(q.x - 1.12, q.y - 0.02);
		c = mix(c, hex(0x5a2a08), smoothstep(0.034, 0.018, abs(length(g - vec2(0.0, 0.02)) - 0.17)) * step(g.y, -0.06));
		c = mix(c, hex(0x3a2010), fleck((g - vec2(0.0, 0.16)) * vec2(1.25, 1.0), 0.075));
		c = mix(c, vec3(1.0), fleck(g - vec2(0.022, 0.19), 0.024));
		// zwischen den Backen dunkler
		c *= 1.0 - 0.35 * smoothstep(0.10, 0.0, abs(q.z)) * smoothstep(-1.1, -1.4, q.x);
		return vec4(c, 0.65);
	}
	if (m == 3.0) {
		return vec4(hex(0xeef2f8), 0.6);
	}
	if (m == 4.0) {
		return vec4(mix(hex(0x2a7ac0), hex(0xa8f0ff), smoothstep(-0.2, 0.25, q.y - 0.12 + q.x * 0.1)), 0.95);
	}
	return m == 5.0 ? vec4(hex(0xe8413c), 0.5) : vec4(hex(0xf0a850), 0.85);
}
#endif

#if ART == 75
vec3 map(vec3 p) {
	float d = ell(p - vec3(0.0, 0.08, 0.0), vec3(0.50, 0.58, 0.50));
	d = smin(d, ell(p - vec3(0.0, -0.26, 0.0), vec3(0.26, 0.30, 0.26)), 0.14);
	return uu(vec3(d, 1.0, 0.0), vec3(kegel(p - vec3(0.0, -0.68, 0.0), 0.10, 0.10, 0.03), 1.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	return vec4(vec3(0.86), 0.90);
}
#endif

#if ART == 76
vec3 map(vec3 p) {
	vec3 r = vec3(rbox(p - vec3(0.0, 0.72, 0.0), vec3(1.05, 0.72, 0.66), 0.05), 1.0, 0.0);
	// Satteldach mit dem Giebel nach vorne
	vec2 g = vec2(abs(p.x), p.y - 1.40);
	float dach = dot(g, normalize(vec2(0.80, 1.0)));
	r = uu(r, vec3(platte(max(dach - 0.66, -g.y), p.z, 0.64, 0.03) * 0.9, 2.0, 0.0));
	float da = platte(abs(dach - 0.72) - 0.055, p.z, 0.84, 0.04);
	r = uu(r, vec3(max(max(da, abs(p.x) - 1.32), -g.y - 0.24), 3.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(0.66, 2.02, -0.10), vec3(0.17, 0.42, 0.17), 0.04), 4.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(0.66, 2.44, -0.10), vec3(0.22, 0.06, 0.22), 0.04), 4.0, 0.0));
	// großes Fenster links, Tür rechts, Veranda
	vec3 f = p - vec3(-0.38, 0.84, 0.66);
	float fe = box2(f.xy, vec2(0.40, 0.34));
	r = uu(r, vec3(platte(fe, f.z, 0.03, 0.01), 5.0, 0.0));
	r = uu(r, vec3(platte(abs(fe - 0.03) - 0.045, f.z, 0.08, 0.03), 6.0, 0.0));
	r = uu(r, vec3(rbox(f - vec3(0.0, -0.47, 0.08), vec3(0.54, 0.07, 0.16), 0.04), 6.0, 0.0));
	vec3 t = p - vec3(0.55, 0.52, 0.66);
	float tu = box2(t.xy, vec2(0.24, 0.50));
	r = uu(r, vec3(platte(tu, t.z, 0.05, 0.03), 7.0, 0.0));
	r = uu(r, vec3(platte(abs(tu - 0.02) - 0.035, t.z, 0.07, 0.03), 6.0, 0.0));
	r = uu(r, vec3(length(t - vec3(0.15, 0.0, 0.07)) - 0.045, 8.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(0.0, -0.05, 0.10), vec3(1.22, 0.09, 0.90), 0.05), 9.0, 0.0));
	return uu(r, vec3(platte(length(p.xy - vec2(0.0, 1.76)) - 0.15, p.z - 0.64, 0.05, 0.02), 8.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	float brett = smoothstep(0.10, 0.0, fract(p.y * 5.4));
	if (m == 1.0) {
		return vec4(hex(0x7ed0c8) * (1.0 - 0.28 * brett) * (0.94 + 0.10 * fbm(p * 7.0)), 0.15);
	}
	if (m == 2.0) {
		return vec4(hex(0xffd87a) * (1.0 - 0.25 * brett), 0.15);
	}
	if (m == 3.0) {
		vec2 q = vec2(p.z * 4.0 + 0.5 * mod(floor(p.y * 5.4), 2.0), p.y * 5.4);
		float k = smoothstep(0.35, 0.05, fract(q.y)) + 0.4 * smoothstep(0.10, 0.02, abs(fract(q.x) - 0.5));
		return vec4(mix(hex(0xe0564a), hex(0xb03a3e), min(k, 1.0)), 0.15);
	}
	if (m == 5.0) {
		return vec4(mix(hex(0x5a3a2a), hex(0x8a5a3a), smoothstep(0.4, 1.2, p.y)) * 0.8, 0.0);
	}
	if (m == 7.0) {
		return vec4(holz(p, hex(0xff8ab0), hex(0xe0608a)), 0.35);
	}
	if (m == 9.0) {
		return vec4(holz(p.yxz, hex(0xe0a868), hex(0xb07a40)), 0.2);
	}
	return m == 4.0 ? vec4(fels(p, hex(0xd8806a), hex(0xa8564a)), 0.05) : (m == 6.0 ? vec4(vec3(0.95), 0.35) : vec4(hex(0xffc42e), 0.8));
}
#endif

#if ART == 77
// eckige Brille und buschiger Schnurrbart für Opa Grumpel
vec3 map(vec3 p) {
	vec3 s = vec3(abs(p.x), p.y, p.z);
	vec3 r = vec3(platte(abs(box2(s.xy - vec2(0.42, 0.0), vec2(0.27, 0.23)) - 0.04) - 0.055, p.z, 0.07, 0.04), 1.0, 0.0);
	r = uu(r, vec3(kapsel(s, vec3(0.0, 0.10, 0.02), vec3(0.14, 0.10, 0.0), 0.050, 0.050), 1.0, 0.0));
	vec3 q = transpose(dreh(vec3(0.0, 0.0, -0.32))) * (s - vec3(0.27, -0.52, 0.06));
	return uu(r, vec3(ell(q, vec3(0.36, 0.14, 0.12)), 2.0, 0.075));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	return m == 1.0 ? vec4(hex(0x2a2030), 0.75) : vec4(hex(0xf4f2f6) * (0.90 + 0.12 * fbm(p * 8.0)), 0.0);
}
#endif

#if ART == 78
// Bild 0: der goldene Ring, Bild 1: was er wirklich ist
vec3 map(vec3 p) {
	if (j[0].z < 0.5) {
		return vec3(length(vec2(length(p.xy) - 0.60, p.z * 0.75)) - 0.135, 1.0, 0.0);
	}
	float d = length(vec2(length(p.xy) - 0.58, p.z * 0.8)) - 0.20 - 0.10 * (fbm(p * 5.5) - 0.5) - 0.03 * rausch(p * 17.0);
	return vec3(d * 0.72, 2.0, 0.0);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		// geheimnisvolle Schrift: lauter kleine Kringel
		float w = atan(p.x, p.y) * 9.0;
		float z = smoothstep(0.30, 0.10, abs(sin(w) * 0.5 + 0.5 * sin(w * 2.3) - p.z * 9.0)) * step(abs(p.z), 0.085);
		return vec4(mix(mix(hex(0xf0980c), hex(0xffdc4a), smoothstep(-0.6, 0.6, p.y)), hex(0xff5a1a), z * 0.7), 0.92);
	}
	return vec4(mix(hex(0xb86a18), hex(0xffc858), smoothstep(0.25, 0.72, fbm(p * 6.0))) * (0.85 + 0.3 * rausch(p * 26.0)), 0.18);
}
#endif

#if ART == 79
vec3 map(vec3 p) {
	float d = rbox(p - vec3(0.0, 0.10, 0.0), vec3(0.66, 0.11, 0.46), 0.04);
	d = min(d, rbox(p - vec3(0.0, 0.52, 0.0), vec3(0.44, 0.36, 0.32), 0.05));
	d = min(d, rbox(p - vec3(0.0, 0.94, 0.0), vec3(0.60, 0.09, 0.44), 0.04));
	vec3 r = vec3(d + 0.02 * smoothstep(0.55, 0.75, fbm(p * 4.0)), 1.0, 0.0);
	vec3 q = p - vec3(0.0, 1.12, 0.0);
	r = uu(r, vec3(ell(q, vec3(0.50, 0.14, 0.38)), 2.0, 0.020));
	return uu(r, vec3(length(vec3(abs(q.x) - 0.46, q.y + 0.02, abs(q.z) - 0.30)) - 0.06, 3.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		vec3 c = fels(p, hex(0xb8a0a0), hex(0x7a6272));
		// eingemeißelter Kringel
		vec2 q = p.xy - vec2(0.0, 0.52);
		float w = atan(q.y, q.x) / TAU;
		c *= 1.0 - 0.45 * smoothstep(0.30, 0.42, abs(fract(length(q) * 9.0 - w) - 0.5)) * step(length(q), 0.24) * step(0.30, p.z);
		return vec4(c, 0.08);
	}
	return m == 2.0 ? vec4(hex(0xc82a4a), 0.0) : vec4(hex(0xffc42e), 0.8);
}
#endif

#if ART == 80
// rollt nach links (gegen den Uhrzeigersinn), acht Bilder für eine Umdrehung
vec3 gerollt(vec3 p) {
	float w = -j[0].z * TAU / 8.0;
	return vec3(cos(w) * p.x - sin(w) * p.y, sin(w) * p.x + cos(w) * p.y, p.z);
}

vec3 map(vec3 p) {
	vec3 q = gerollt(p);
	float d = length(q) - 0.92 - 0.12 * (fbm(q * 2.6) - 0.5) - 0.025 * rausch(q * 10.0);
	d += 0.035 * smoothstep(0.035, 0.0, abs(fbm(q * 2.1 + 9.0) - 0.5));
	vec3 r = vec3(d * 0.8, 1.0, 0.0);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	r = uu(r, vec3(ell(s - vec3(0.30, 0.16, 0.84), vec3(0.19, 0.23, 0.12)), 2.0, 0.0));
	// buschige Steinbrauen
	return uu(r, vec3(kapsel(s, vec3(0.12, 0.42, 0.88), vec3(0.50, 0.54, 0.74), 0.075, 0.065), 1.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = gerollt(p);
	if (m == 2.0) {
		return vec4(mix(vec3(1.0), hex(0x2a1a20), fleck(vec2(abs(q.x) - 0.28, q.y - 0.14), 0.078)), 0.7);
	}
	vec3 c = fels(q, hex(0xc09a80), hex(0x7a5850));
	// breites Zahnlücken-Grinsen
	vec2 g = q.xy - vec2(0.0, -0.22);
	float mu = max(length(g * vec2(0.62, 1.0)) - 0.25, g.y - 0.02);
	c = mix(c, hex(0x3a1418), smoothstep(0.015, -0.005, mu) * step(0.0, q.z));
	c = mix(c, hex(0xfff6e0), smoothstep(0.012, -0.002, max(mu, box2(vec2(abs(g.x) - 0.10, g.y + 0.02), vec2(0.075, 0.075)))) * step(0.0, q.z));
	return vec4(c, 0.08);
}
#endif

#if ART == 81
vec3 map(vec3 p) {
	vec3 q = p;
	q.y -= 0.16 * q.x * q.x - 0.10 * q.z * q.z;
	vec3 r = vec3(platte((length(vec2(q.x / 1.02, q.z / 0.74)) - 1.0) * 0.74, q.y, 0.04, 0.03) * 0.8, 1.0, 0.0);
	vec3 h = p - vec3(0.0, 0.34, 0.0);
	float w = 1.0 - 0.16 * smoothstep(-0.2, 0.45, h.y);
	float kr = ell(h / vec3(w, 1.0, w), vec3(0.56, 0.44, 0.44));
	kr = smax(kr, h.y - 0.34 + 0.14 * exp(-h.z * h.z * 26.0), 0.08);
	r = su(r, vec3(kr * 0.8, 1.0, 0.0), 0.06);
	float b = max(abs(length(vec2(p.x / 0.60, p.z / 0.48)) - 1.0) * 0.46 - 0.040, abs(p.y - 0.15) - 0.085);
	return uu(r, vec3(b * 0.9, 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	return m == 1.0 ? vec4(hex(0xa8703c) * (0.84 + 0.28 * fbm(p * 12.0)), 0.05) : vec4(hex(0x4a2a20), 0.2);
}
#endif

#if ART == 82
vec3 map(vec3 p) {
	float d = rbox(p - vec3(0.0, 1.70, 0.0), vec3(0.62, 1.70, 0.26), 0.07);
	d -= 0.05 * (fbm(p * 3.0) - 0.5);
	vec2 q = p.xy - vec2(0.0, 2.10);
	float sp = abs(fract(length(q) * 4.2 - atan(q.y, q.x) / TAU) - 0.5);
	d += 0.030 * smoothstep(0.16, 0.05, sp) * step(length(q), 0.44);
	d += 0.025 * smoothstep(0.05, 0.02, abs(abs(p.x) - 0.48)) + 0.025 * smoothstep(0.05, 0.02, abs(abs(p.y - 1.70) - 1.52));
	return vec3(d * 0.8, 1.0, 0.0);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 c = fels(p, hex(0xb49a92), hex(0x74606c));
	return vec4(mix(c, hex(0x6aa84a), smoothstep(0.62, 0.80, fbm(p * 3.1 + 5.0)) * 0.8), 0.06);
}
#endif

#if ART == 83
vec3 map(vec3 p) {
	// Seitenprofil in der z-y-Ebene
	vec2 q = vec2(p.z, p.y);
	float d2 = box2(q - vec2(-0.12, 1.45), vec2(0.46, 1.45));
	d2 = min(d2, box2(q - vec2(0.10, 0.50), vec2(0.42, 0.50)));
	d2 = min(d2, max(box2(q - vec2(0.20, 1.10), vec2(0.42, 0.14)), dot(q - vec2(0.62, 1.10), normalize(vec2(0.35, 1.0))) - 0.02));
	d2 = min(d2, box2(q - vec2(0.06, 2.66), vec2(0.40, 0.24)));
	vec3 r = vec3(platte(d2, p.x, 0.68, 0.045), 1.0, 0.0);
	// Bildschirm, Leuchtschild, Münzfach
	r = uu(r, vec3(rbox(p - vec3(0.0, 1.80, 0.34), vec3(0.52, 0.44, 0.03), 0.02), 2.0, 0.0));
	r = uu(r, vec3(platte(abs(box2(p.xy - vec2(0.0, 1.80), vec2(0.52, 0.44)) - 0.03) - 0.045, p.z - 0.36, 0.05, 0.02), 3.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(0.0, 2.66, 0.47), vec3(0.58, 0.17, 0.03), 0.02), 4.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(0.0, 0.52, 0.53), vec3(0.24, 0.20, 0.03), 0.02), 3.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(0.09, 0.56, 0.57), vec3(0.02, 0.07, 0.02), 0.01), 5.0, 0.0));
	// Knüppel und Knöpfe
	r = uu(r, vec3(kapsel(p, vec3(-0.34, 1.18, 0.42), vec3(-0.38, 1.46, 0.46), 0.030, 0.030), 3.0, 0.0));
	r = uu(r, vec3(length(p - vec3(-0.385, 1.50, 0.47)) - 0.095, 6.0, 0.0));
	r = uu(r, vec3(zyl(p - vec3(0.12, 1.24, 0.42), 0.085, 0.05, 0.03), 5.0, 0.0));
	return uu(r, vec3(zyl(p - vec3(0.38, 1.24, 0.42), 0.085, 0.05, 0.03), 7.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		vec3 c = mix(hex(0x5a2a9a), hex(0x8a4ad8), smoothstep(0.0, 2.8, p.y));
		// Zickzack an der Seite
		float z = abs(fract(p.y * 1.4) - 0.5) * 0.5 + p.z * 0.6;
		c = mix(c, hex(0xffc42e), step(0.64, abs(p.x)) * smoothstep(0.05, 0.03, abs(z - 0.12)));
		c = mix(c, hex(0x3ad0e0), step(0.64, abs(p.x)) * smoothstep(0.05, 0.03, abs(z - 0.24)));
		return vec4(c, 0.5);
	}
	if (m == 2.0) {
		// Bildschirm mit einer groben kleinen Landschaft
		vec2 q = floor((p.xy - vec2(-0.52, 1.36)) * 15.0);
		vec3 c = mix(vec3(0.03, 0.02, 0.16), vec3(0.08, 0.05, 0.34), q.y / 13.0);
		c = q.y < 2.0 ? vec3(0.06, 0.52, 0.08) : c;
		c = (q.y >= 2.0 && q.y < 4.0 && (q.x == 9.0 || q.x == 10.0)) ? vec3(0.90, 0.20, 0.04) : c;
		c = (q.y >= 2.0 && q.y < 5.0 && q.x >= 3.0 && q.x < 5.0) ? vec3(1.0, 0.62, 0.06) : c;
		c = (q.y == 8.0 && (q.x == 6.0 || q.x == 8.0 || q.x == 10.0)) ? vec3(1.0, 0.86, 0.16) : c;
		return vec4(c, 1.5);
	}
	if (m == 4.0) {
		return vec4(mix(vec3(1.0, 0.14, 0.08), vec3(1.0, 0.72, 0.12), smoothstep(-0.5, 0.5, p.x + 0.5 * sin(p.y * 14.0))), 1.5);
	}
	return m == 3.0 ? vec4(hex(0x2a2238), 0.5) : (m == 5.0 ? vec4(hex(0xffd23b), 0.8) : (m == 6.0 ? vec4(hex(0xff3a4a), 0.9) : vec4(hex(0x3ad06a), 0.8)));
}
#endif

#if ART == 84
vec3 map(vec3 p) {
	float d = ell(p - vec3(0.0, -0.10, 0.0), vec3(1.75, 0.92, 0.80));
	d = smin(d, ell(p - vec3(-1.05, -0.08, 0.12), vec3(0.95, 0.52, 0.70)), 0.20);
	d = smin(d, ell(p - vec3(1.15, -0.08, 0.10), vec3(0.90, 0.46, 0.68)), 0.20);
	vec3 r = vec3(d + 0.04, 1.0, 0.0);
	// Münzen als flache Schuppen auf dem Haufen, jede etwas anders geneigt
	for (int l = 0; l < 2; l++) {
		vec2 g = p.xy * 4.6 + vec2(0.5, 0.31) * float(l);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		float h = hash31(vec3(floor(g), float(l) * 7.0));
		vec2 f = fract(g) - 0.5 - 0.16 * vec2(h - 0.5, fract(h * 7.0) - 0.5);
		float s = length(f * vec2(1.0, 1.0 + 0.7 * fract(h * 13.0))) - 0.40;
		float neig = dot(f, vec2(cos(h * 40.0), sin(h * 40.0))) * 0.16;
		float mu = length(max(vec2(s / 4.6, abs(d - 0.035 - 0.03 * h - neig * 0.5) - 0.018), vec2(0.0))) - 0.010;
		r = uu(r, vec3(mu * 0.5, h > 0.90 ? 11.0 : 1.0, 0.0));
	}
	// Kelch und Edelsteine
	vec3 k = dreh(vec3(0.0, 0.0, 0.30)) * (p - vec3(0.74, 0.62, 0.42));
	float ke = max(abs(length(vec3(k.x, k.y - 0.34, k.z)) - 0.21) - 0.030, k.y - 0.38);
	r = uu(r, vec3(smin(ke, kapsel(k, vec3(0.0, -0.10, 0.0), vec3(0.0, 0.12, 0.0), 0.040, 0.050), 0.05), 3.0, 0.0));
	r = uu(r, vec3(length((p - vec3(-0.66, 0.62, 0.62)) * vec3(1.0, 1.25, 1.0)) - 0.150, 4.0, 0.0));
	r = uu(r, vec3(length((p - vec3(0.12, 0.42, 0.80)) * vec3(1.0, 1.25, 1.0)) - 0.125, 5.0, 0.0));
	r = uu(r, vec3(length((p - vec3(-1.36, 0.32, 0.68)) * vec3(1.0, 1.25, 1.0)) - 0.120, 6.0, 0.0));
	r.x = max(r.x, -p.y);
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 4.0) {
		return vec4(hex(0xff3a6a), 0.97);
	}
	if (m == 5.0) {
		return vec4(hex(0x38c8ff), 0.97);
	}
	if (m == 6.0) {
		return vec4(hex(0x4ae07a), 0.97);
	}
	if (m == 11.0) {
		return vec4(hex(0xe8ecf8), 0.85);
	}
	return vec4(mix(hex(0xe08a08), hex(0xffd83a), smoothstep(0.0, 0.8, p.y + 0.25 * n.y)), m == 3.0 ? 0.92 : 0.80);
}
#endif

#if ART == 85
vec3 map(vec3 p) {
	vec3 r = vec3(rbox(p - vec3(0.0, 1.06, 0.0), vec3(2.05, 0.085, 0.62), 0.05), 1.0, 0.0);
	r = uu(r, vec3(rbox(p - vec3(1.35, 0.50, 0.0), vec3(0.56, 0.50, 0.52), 0.05), 1.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(-1.86, 0.50, 0.0), vec3(0.09, 0.50, 0.48), 0.04), 1.0, 0.0));
	for (int i = 0; i < 3; i++) {
		vec3 s = p - vec3(1.35, 0.20 + 0.30 * float(i), 0.53);
		r = uu(r, vec3(rbox(s, vec3(0.47, 0.115, 0.03), 0.02), 2.0, 0.0));
		r = uu(r, vec3(rbox(s - vec3(0.0, 0.02, 0.04), vec3(0.11, 0.022, 0.03), 0.02), 3.0, 0.0));
	}
	// dicker alter Röhrenbildschirm
	vec3 m = p - vec3(-0.35, 1.76, -0.05);
	float g = rbox(m, vec3(0.82, 0.58, 0.40), 0.10);
	g = smax(g, -rbox(m - vec3(0.0, 0.03, 0.44), vec3(0.66, 0.42, 0.10), 0.06), 0.04);
	r = uu(r, vec3(g, 4.0, 0.0));
	r = uu(r, vec3(ell(m - vec3(0.0, 0.03, 0.28), vec3(0.72, 0.48, 0.12)), 5.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(-0.35, 1.15, 0.0), vec3(0.42, 0.05, 0.30), 0.03), 4.0, 0.0));
	r = uu(r, vec3(length(m - vec3(0.70, -0.47, 0.40)) - 0.045, 6.0, 0.0));
	// Tastatur und Maus (eine echte mit Ohren)
	vec3 k = p - vec3(-0.40, 1.20, 0.42);
	r = uu(r, vec3(rbox(k, vec3(0.60, 0.045, 0.16), 0.03), 7.0, 0.0));
	vec3 t = vec3((fract(k.x * 9.0) - 0.5) / 9.0, k.y - 0.045, (fract(k.z * 10.0 + 0.5) - 0.5) / 10.0);
	r = uu(r, vec3(max(rbox(t, vec3(0.044, 0.025, 0.036), 0.010), max(abs(k.x) - 0.54, abs(k.z) - 0.13)) * 0.7, 8.0, 0.0));
	vec3 u = p - vec3(0.42, 1.21, 0.42);
	r = uu(r, vec3(ell(u, vec3(0.13, 0.09, 0.15)), 9.0, 0.0));
	r = uu(r, vec3(ell(vec3(abs(u.x) - 0.09, u.y - 0.09, u.z + 0.04), vec3(0.065, 0.065, 0.03)), 9.0, 0.0));
	// Lampe
	float l = kapsel(p, vec3(1.55, 1.20, -0.10), vec3(1.72, 1.86, -0.10), 0.040, 0.040);
	l = min(l, kapsel(p, vec3(1.72, 1.86, -0.10), vec3(1.22, 2.26, 0.0), 0.040, 0.040));
	r = uu(r, vec3(l, 3.0, 0.0));
	r = uu(r, vec3(zyl(p - vec3(1.55, 1.18, -0.10), 0.22, 0.04, 0.03), 10.0, 0.0));
	vec3 s = dreh(vec3(0.0, 0.0, 0.75)) * (p - vec3(1.10, 2.22, 0.02));
	r = uu(r, vec3(max(abs(length(s) - 0.30) - 0.03, s.y - 0.06) * 0.9, 10.0, 0.0));
	return uu(r, vec3(length(s - vec3(0.0, -0.06, 0.0)) - 0.13, 11.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		return vec4(holz(p.yxz, hex(0xd89858), hex(0xa8683a)), 0.35);
	}
	if (m == 2.0) {
		return vec4(holz(p.yxz, hex(0xe8b070), hex(0xc08048)), 0.35);
	}
	if (m == 4.0) {
		return vec4(hex(0xe8dcc0) * (0.95 + 0.06 * fbm(p * 7.0)), 0.3);
	}
	if (m == 5.0) {
		return vec4(hex(0x14202a), 0.95);
	}
	if (m == 6.0) {
		return vec4(0.10, 1.0, 0.20, 1.5);
	}
	if (m == 7.0 || m == 8.0) {
		return vec4(m == 7.0 ? hex(0xb8ac94) : hex(0xfaf4e6), 0.3);
	}
	if (m == 9.0) {
		return vec4(hex(0x9a9ab8), 0.3);
	}
	return m == 3.0 ? vec4(hex(0x8a90a8), 0.7) : (m == 10.0 ? vec4(hex(0xe8413c), 0.6) : vec4(1.0, 0.82, 0.40, 1.5));
}
#endif

#if ART == 86
vec3 map(vec3 p) {
	float w = zyl(p - vec3(0.0, 0.42, 0.0), 0.40, 0.42, 0.06);
	w = smax(w, -zyl(p - vec3(0.0, 0.60, 0.0), 0.32, 0.42, 0.05), 0.03);
	vec3 h = p - vec3(0.42, 0.42, 0.0);
	w = min(w, max(length(vec2(length(h.xy * vec2(1.0, 0.85)) - 0.20, h.z)) - 0.055, -h.x));
	return uu(vec3(w * 0.9, 1.0, 0.0), vec3(zyl(p - vec3(0.0, 0.66, 0.0), 0.33, 0.02, 0.01), 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		return vec4(hex(0x4a2612), 0.7);
	}
	// kleines Herz vorne drauf
	vec2 h = vec2(abs(atan(p.x, p.z) * 0.40), p.y - 0.44);
	float he = min(length(h - vec2(0.055, 0.045)) - 0.070, max(h.x + abs(h.y + 0.01) * 0.95 - 0.115, h.y - 0.03));
	return vec4(mix(hex(0xf8f4ff), hex(0xff4f7a), smoothstep(0.012, -0.004, he) * step(0.0, p.z)), 0.7);
}
#endif

#if ART == 87
// Torte in sieben Bildern: mit jedem Bild fehlt ein Stück mehr, zuletzt ist nur noch der Teller da
vec3 map(vec3 p) {
	vec3 r = vec3(zyl(p - vec3(0.0, 0.06, 0.0), 1.25, 0.05, 0.04), 1.0, 0.0);
	r = uu(r, vec3(kapsel(p, vec3(0.0, -0.18, 0.0), vec3(0.0, 0.02, 0.0), 0.36, 0.16), 1.0, 0.0));
	float weg = j[0].z / 6.0;
	if (weg > 0.99) {
		return r;
	}
	float d = zyl(p - vec3(0.0, 0.46, 0.0), 1.05, 0.36, 0.07);
	d = min(d, zyl(p - vec3(0.0, 1.02, 0.0), 0.72, 0.26, 0.07));
	vec3 k = vec3(d, 2.0, 0.0);
	// Zuckerguss läuft über den Rand
	float w = atan(p.x, p.z);
	float lauf = 0.12 + 0.07 * sin(w * 7.0) + 0.04 * sin(w * 13.0 + 1.0);
	float g1 = max(zyl(p - vec3(0.0, 0.50, 0.0), 1.10, 0.38, 0.09), 0.86 - lauf - p.y);
	float g2 = max(zyl(p - vec3(0.0, 1.05, 0.0), 0.77, 0.28, 0.09), 1.30 - lauf * 0.9 - p.y);
	k = uu(k, vec3(min(g1, g2) * 0.9, 3.0, 0.0));
	float s = TAU / 8.0;
	float ww = mod(w + s * 0.5, s) - s * 0.5;
	vec3 t = vec3(length(p.xz) * sin(ww), p.y, length(p.xz) * cos(ww));
	k = uu(k, vec3(length(t - vec3(0.0, 0.94, 0.90)) - 0.105, 4.0, 0.0));
	k = uu(k, vec3(length(p - vec3(0.0, 1.48, 0.0)) - 0.17, 5.0, 0.0));
	k = uu(k, vec3(kapsel(p, vec3(0.0, 1.62, 0.0), vec3(0.09, 1.86, 0.0), 0.022, 0.020), 6.0, 0.0));
	if (weg > 0.01) {
		float halb = weg * PI;
		float ab = abs(mod(w - 0.20 - halb + PI, TAU) - PI);
		float keil = (ab - halb) * max(length(p.xz), 0.05);
		if (-keil > k.x) {
			k = vec3(-keil * 0.6, k.y > 3.5 ? k.y : 2.0, 0.0);
		}
		k.x *= 0.8;
	}
	return uu(r, k);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		return vec4(hex(0xd8e8ff), 0.8);
	}
	if (m == 2.0) {
		// innen Biskuit, Creme und Marmelade
		float s = fract(p.y * 3.6);
		vec3 c = mix(hex(0xf2c478), hex(0xffa8c8), smoothstep(0.60, 0.66, s));
		return vec4(mix(c, hex(0xd8304a), smoothstep(0.88, 0.92, s)) * (0.88 + 0.2 * rausch(p * 24.0)), 0.0);
	}
	if (m == 3.0) {
		vec3 c = p.y > 0.95 ? hex(0xfff4fa) : hex(0xff8ac0);
		vec3 z = floor(p * 8.0);
		return vec4(mix(c, bunt(hash31(z + 5.0)), smoothstep(0.22, 0.15, length(fract(p * 8.0) - 0.5)) * step(0.70, hash31(z))), 0.5);
	}
	return m == 4.0 ? vec4(hex(0xfffaf4), 0.4) : (m == 5.0 ? vec4(hex(0xe8203a), 0.95) : vec4(hex(0x4a8a2a), 0.2));
}
#endif

#if ART == 88
// Bild 0 an (lacht), Bild 1 aus (schläft fast)
vec3 map(vec3 p) {
	vec3 r = vec3(rbox(p, vec3(0.62, 0.86, 0.09), 0.08), 1.0, 0.0);
	r = uu(r, vec3(platte(abs(box2(p.xy, vec2(0.30, 0.46)) - 0.03) - 0.03, p.z - 0.08, 0.04, 0.02), 2.0, 0.0));
	vec3 q = dreh(vec3(j[0].z < 0.5 ? 0.42 : -0.42, 0.0, 0.0)) * (p - vec3(0.0, 0.0, 0.10));
	r = uu(r, vec3(rbox(q, vec3(0.26, 0.40, 0.11), 0.06), 3.0, 0.0));
	return uu(r, vec3(ell(vec3(p.x, abs(p.y) - 0.70, p.z - 0.09), vec3(0.06, 0.06, 0.03)), 4.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 3.0) {
		bool an = j[0].z < 0.5;
		vec3 c = mix(vec3(1.0), hex(0xffe27a), an ? 0.6 : 0.0);
		vec2 g = vec2(abs(p.x), p.y);
		c = mix(c, hex(0x4a3a5a), an ? fleck(g - vec2(0.10, 0.08), 0.040) : smoothstep(0.022, 0.010, abs(g.y - 0.08)) * step(abs(g.x - 0.10), 0.05));
		c = mix(c, hex(0x4a3a5a), smoothstep(0.024, 0.012, abs(length(g - vec2(0.0, an ? 0.0 : -0.20)) - 0.10)) * (an ? step(g.y, -0.03) : step(-0.15, g.y) * step(g.y, 0.0)));
		return vec4(c, 0.5);
	}
	return m == 1.0 ? vec4(hex(0xf2ead8), 0.35) : (m == 2.0 ? vec4(hex(0xb8a890), 0.4) : vec4(hex(0x9a98a8), 0.8));
}
#endif

#if ART == 89
// Bild 0 oben, Bild 1 gedrückt
vec3 map(vec3 p) {
	vec3 r = vec3(zyl(p - vec3(0.0, 0.12, 0.0), 0.86, 0.13, 0.05), 1.0, 0.0);
	r = uu(r, vec3(zyl(p - vec3(0.0, 0.27, 0.0), 0.62, 0.05, 0.03), 2.0, 0.0));
	vec3 q = p - vec3(0.0, j[0].z < 0.5 ? 0.34 : 0.16, 0.0);
	return uu(r, vec3(max(ell(q, vec3(0.55, 0.40, 0.55)), 0.26 - p.y), 3.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		return vec4(mix(hex(0xffc42e), hex(0x2a2238), step(0.5, fract(atan(p.x, p.z) / TAU * 12.0 + p.y * 1.6))), 0.4);
	}
	return m == 2.0 ? vec4(hex(0x9a98a8), 0.7) : vec4(hex(0xf0283a), 0.9);
}
#endif

#if ART == 90
vec3 map(vec3 p) {
	float d = kapsel(p, vec3(0.0, 0.10, 0.0), vec3(-0.10, 0.52, 0.0), 0.50, 0.30);
	d = smin(d, kapsel(p, vec3(-0.10, 0.52, 0.0), vec3(-0.56, 0.72, 0.05), 0.27, 0.13), 0.12);
	d = smin(d, kapsel(p, vec3(-0.56, 0.72, 0.05), vec3(-0.82, 0.40, 0.10), 0.13, 0.08), 0.08);
	vec3 r = vec3(max(d, -p.y), 1.0, 0.022);
	r = uu(r, vec3(ring(p - vec3(0.0, 0.04, 0.0), 0.50, 0.125), 2.0, 0.060));
	return uu(r, vec3(length(p - vec3(-0.86, 0.26, 0.10)) - 0.140, 2.0, 0.060));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	return m == 1.0 ? vec4(mix(hex(0xb8142a), hex(0xf0384a), smoothstep(0.0, 0.8, p.y)), 0.0) : vec4(hex(0xfcfcff), 0.0);
}
#endif

#if ART == 91
vec3 map(vec3 p) {
	vec3 r = vec3(kegel(p, 1.10, 0.46, 0.04) - 0.02, 1.0, 0.0);
	r = uu(r, vec3(length(p - vec3(0.0, 1.16, 0.0)) - 0.13, 2.0, 0.080));
	return uu(r, vec3(ring(p - vec3(0.0, 0.03, 0.0), 0.47, 0.055), 2.0, 0.050));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		return vec4(hex(0xffd23b), 0.0);
	}
	float s = fract(p.y * 2.6 + atan(p.x, p.z) / TAU);
	return vec4(s < 0.33 ? hex(0xff5a8c) : (s < 0.66 ? hex(0x4ab4ff) : hex(0xfff2b0)), 0.45);
}
#endif

#if ART == 92
vec3 feld(vec3 p) {
	// Spiegelplättchen: Reihe und Platz in der Reihe, dazu der Abstand zum Rand
	float h = asin(clamp(p.y / max(length(p), 0.001), -1.0, 1.0)) * 6.4;
	float reihe = floor(h + 0.5);
	float w = atan(p.x, p.z) * max(1.0, floor(cos(reihe / 6.4) * 6.4 + 0.5));
	vec2 f = abs(fract(vec2(w, h + 0.5)) - 0.5);
	return vec3(floor(w), reihe, max(f.x, f.y));
}

vec3 map(vec3 p) {
	vec3 r = vec3((length(p) - 0.90 + 0.030 * smoothstep(0.38, 0.48, feld(p).z)) * 0.85, 1.0, 0.0);
	r = uu(r, vec3(zyl(p - vec3(0.0, 0.94, 0.0), 0.16, 0.08, 0.03), 2.0, 0.0));
	return uu(r, vec3(ring(vec3(p.x, p.z, p.y - 1.08), 0.09, 0.025), 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		return vec4(hex(0x9a98a8), 0.8);
	}
	float t = hash31(vec3(feld(p).xy, 3.0));
	vec3 c = mix(hex(0x8a9ac8), hex(0xf4f8ff), t);
	return vec4(mix(c, bunt(t * 3.0), step(0.62, fract(t * 5.0)) * 0.75), t > 0.86 ? 1.5 : 0.92);
}
#endif

#if ART == 94
vec3 map(vec3 p) {
	vec3 r = vec3(kapsel(p, vec3(0.0, 0.0, -0.06), vec3(0.0, 0.80, -0.06), 0.085, 0.085), 1.0, 0.0);
	float b = platte(box2(p.xy - vec2(0.0, 1.12), vec2(1.02, 0.44)) - 0.06 + 0.02 * sin(p.x * 7.0), p.z, 0.07, 0.04);
	r = uu(r, vec3(b + 0.014 * smoothstep(0.03, 0.0, abs(p.y - 1.12)), 2.0, 0.0));
	return uu(r, vec3(length(vec3(abs(p.x) - 0.92, abs(p.y - 1.12) - 0.30, p.z - 0.07)) - 0.045, 3.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 3.0) {
		return vec4(hex(0x8a90a8), 0.7);
	}
	return vec4(m == 1.0 ? holz(p, hex(0xb07840), hex(0x7a4a24)) : holz(p.yxz, hex(0xf0c888), hex(0xd8a460)), 0.12);
}
#endif

#ifndef EIGEN_KAMM
vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
