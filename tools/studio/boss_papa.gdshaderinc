// Papa-Kopf als Knet- und Filzfigur. Kinn auf y = 0, Haarspitze etwa y = 2.3, schaut nach +Z.
//   j[0] Mund auf, Augen zu, Glühen, Wut    j[1] Kopfdrehung    j[2] Blick x, y, Schwindel, Zeit
//   j[3] Haarwippen, Grinsen, Backen, -
#include "res://tools/studio/sdf.gdshaderinc"

const float M_HAUT = 1.0;
const float M_HAAR = 2.0;
const float M_SEITE = 3.0;
const float M_AUGE = 4.0;
const float M_BRAUE = 5.0;
const float M_MUND = 6.0;
const float M_ZAHN = 7.0;
const float M_ZUNGE = 8.0;
const float M_KRONE = 9.0;
const float M_JUWEL = 10.0;
const vec3 AP = vec3(0.275, 1.245, 0.575);
const vec3 AR = vec3(0.180, 0.185, 0.130);

vec3 im_kopf(vec3 p) {
	vec3 m = vec3(0.0, 0.9, 0.0);
	return transpose(dreh(j[1].xyz)) * (p - m) + m;
}

vec3 kronen_raum(vec3 q) {
	return transpose(dreh(vec3(-0.10, 0.0, -0.30))) * (q - vec3(0.27, 2.10, 0.02));
}

vec3 map(vec3 p) {
	vec3 q = im_kopf(p);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	float auf = j[0].x;
	float zu = j[0].y;
	float wut = j[0].w;
	float grins = j[3].y;
	float back = j[3].z;
	// Schädel, Stirn, Kiefer
	float d = ell(q - vec3(0.0, 1.24, 0.0), vec3(0.70, 0.80, 0.70));
	float kie = ell(q - vec3(0.0, 0.60 - 0.20 * auf, 0.09), vec3(0.53, 0.50, 0.55));
	d = smin(d, kie, 0.30);
	d = smin(d, ell(q - vec3(0.0, 0.22 - 0.27 * auf, 0.44), vec3(0.25, 0.18, 0.18)), 0.20);
	// Backen und Augenbrauenwulst
	d = smin(d, ell(s - vec3(0.37, 0.86 + 0.05 * grins, 0.40), vec3(0.24, 0.21 + 0.05 * back, 0.22 + 0.06 * back)), 0.16);
	d = smin(d, kapsel(s, vec3(0.10, 1.50, 0.60), vec3(0.42, 1.48, 0.47), 0.095, 0.080), 0.12);
	// Stirnfalten
	float bogen = 0.05 * cos(q.x * 4.0);
	float falten = 0.0;
	for (int i = 0; i < 3; i++) {
		float y = 1.70 + 0.090 * float(i) - bogen;
		falten += exp(-pow((q.y - y) / 0.016, 2.0));
	}
	d += 0.013 * falten * smoothstep(0.42, 0.20, abs(q.x)) * step(0.2, q.z);
	// Augenhöhlen
	d = smax(d, -ell(s - AP - vec3(0.0, 0.0, 0.10), AR * vec3(1.12, 1.05, 0.80)), 0.05);
	// Nase
	float n = kapsel(q, vec3(0.0, 1.36, 0.64), vec3(0.0, 0.99, 0.86), 0.070, 0.128);
	n = smin(n, length(s - vec3(0.105, 0.965, 0.755)) - 0.088, 0.06);
	d = smin(d, n, 0.075);
	d = smax(d, -ell(s - vec3(0.060, 0.895, 0.835), vec3(0.036, 0.030, 0.045)), 0.02);
	// Ohren
	vec3 oq = s - vec3(0.735, 1.13, -0.04);
	float ohr = ell(dreh(vec3(0.0, -0.35, -0.10)) * oq, vec3(0.085, 0.215, 0.140));
	ohr = smax(ohr, -ell(oq - vec3(0.045, 0.02, 0.055), vec3(0.055, 0.135, 0.075)), 0.03);
	d = smin(d, ohr, 0.05);
	vec3 r = vec3(d, M_HAUT, 0.0);
	// Mund: Grinsen, geht nach unten auf
	vec3 mp = q - vec3(0.0, 0.660, 0.64);
	float krumm = (0.40 * grins + 0.05) * mp.x * mp.x * 2.2;
	float hoehe = 0.045 + 0.28 * auf;
	vec3 mm = mp - vec3(0.0, krumm - hoehe + 0.045, 0.0);
	float mund = ell(mm, vec3(0.300 - 0.03 * auf, hoehe, 0.34));
	if (-mund > r.x - 0.006) {
		r = vec3(smax(r.x, -mund, 0.012), M_MUND, 0.0);
	}
	// Lippenwulst
	if (r.y == M_HAUT) {
		r.x -= 0.022 * exp(-pow(mund / 0.045, 2.0)) * step(0.1, q.z);
	}
	if (mund < 0.03) {
		// Zähne oben und unten, Zunge
		float zx = mp.x;
		float zelle = 0.082;
		float zc = clamp(floor(zx / zelle + 0.5), -3.0, 3.0);
		vec3 zp = vec3(zx - zc * zelle, mp.y - krumm + 0.012, mp.z + 0.105 + 1.1 * zx * zx);
		float zahn = rbox(zp, vec3(0.038, 0.058, 0.030), 0.018);
		float zc2 = clamp(floor(zx / 0.070 + 0.5), -2.0, 2.0);
		vec3 zu2 = vec3(zx - zc2 * 0.070, mp.y - krumm + 2.0 * hoehe - 0.075, mp.z + 0.115 + 1.1 * zx * zx);
		zahn = min(zahn, rbox(zu2, vec3(0.032, 0.040 * smoothstep(0.1, 0.4, auf) + 0.002, 0.026), 0.015));
		r = uu(r, vec3(max(zahn, mund - 0.02), M_ZAHN, 0.0));
		float zg = ell(mp - vec3(0.0, krumm - 1.72 * hoehe + 0.02, -0.12), vec3(0.17, 0.10 * auf + 0.004, 0.21));
		r = uu(r, vec3(max(zg, mund - 0.02), M_ZUNGE, 0.0));
	}
	// Augen
	float a = ell(s - AP, AR);
	r = uu(r, vec3(a, M_AUGE, 0.0));
	// Augenbrauen
	float bi = -0.135 * wut + 0.05 * (1.0 - wut) - 0.10 * zu;
	float br = kapsel(s, vec3(0.115, 1.500 + bi, 0.735), vec3(0.285, 1.560 + 0.03 * wut, 0.690), 0.045, 0.050);
	br = smin(br, kapsel(s, vec3(0.285, 1.560 + 0.03 * wut, 0.690), vec3(0.470, 1.495 + 0.05 * wut, 0.540), 0.050, 0.026), 0.04);
	r = uu(r, vec3(br, M_BRAUE, 0.040));
	// Haare: Seiten kurz und angegraut, oben eine Tolle nach oben und hinten
	float seite = ell(q - vec3(0.0, 1.42, -0.10), vec3(0.715, 0.70, 0.68));
	float schnitt = q.z - 0.20 + 0.50 * (1.52 - q.y) * step(q.y, 1.52) - 0.12 * smoothstep(1.6, 1.9, q.y);
	seite = max(seite, max(schnitt, 0.98 - q.y - 0.4 * max(0.0, -q.z)));
	r = uu(r, vec3(seite, M_SEITE, 0.028));
	float wip = j[3].x;
	float haar = ell(q - vec3(0.0, 1.93, -0.10), vec3(0.560, 0.200, 0.560));
	for (int i = 0; i < 5; i++) {
		float x = -0.40 + 0.20 * float(i);
		float h = 0.205 + 0.055 * sin(float(i) * 2.1 + 0.6);
		vec3 fu = vec3(x, 1.935 - 0.30 * x * x, 0.385 - 0.55 * x * x);
		vec3 sp = fu + vec3(0.10 + 0.05 * wip, h, 0.02 - 0.06 * wip);
		haar = smin(haar, kapsel(q, fu, sp, 0.125, 0.050), 0.075);
	}
	r = uu(r, vec3(haar * 0.9, M_HAAR, 0.075));
	// kleine schiefe Krone
	vec3 kq = kronen_raum(q);
	float rad = length(kq.xz);
	float win = atan(kq.x, kq.z);
	float zack = 0.150 + 0.085 * pow(abs(cos(win * 2.5)), 1.6);
	float kr = max(abs(rad - 0.235 - 0.10 * kq.y) - 0.022, max(-kq.y, kq.y - zack)) - 0.014;
	kr = min(kr, ring(kq - vec3(0.0, 0.015, 0.0), 0.245, 0.034));
	r = uu(r, vec3(kr * 0.75, M_KRONE, 0.0));
	float wk = floor(win / (TAU / 5.0) + 0.5) * TAU / 5.0;
	vec3 jp = kq - vec3(sin(wk) * 0.268, 0.090, cos(wk) * 0.268);
	r = uu(r, vec3(length(jp) - 0.036, M_JUWEL, 0.0));
	vec3 kp = kq - vec3(sin(wk) * 0.262, 0.262, cos(wk) * 0.262);
	r = uu(r, vec3(length(kp) - 0.036, M_KRONE, 0.0));
	return r;
}

vec4 auge(vec3 p) {
	vec3 q = im_kopf(p);
	float seite = sign(q.x);
	vec2 u = (vec2(abs(q.x), q.y) - AP.xy) / AR.xy;
	u.x *= seite;
	float zu = j[0].y;
	float gl = j[0].z;
	float wut = j[0].w;
	vec3 lid = hex(0xe3a07f);
	if (zu > 0.5) {
		// zugekniffen: > <
		float x = u.x * seite;
		float l = abs(abs(u.y) - 0.50 * (x + 0.62));
		float st = smoothstep(0.17, 0.09, l) * step(-0.72, x) * step(x, 0.70);
		return vec4(mix(lid, hex(0x3a1c18), st), 0.0);
	}
	float oben = 0.80 - 0.55 * wut * (0.75 - u.x * seite * 0.85) - 0.12 * u.x * u.x;
	float unten = -0.86 + 0.10 * wut;
	if (u.y > oben || u.y < unten) {
		float ra = smoothstep(0.14, 0.02, u.y - oben) * step(oben, u.y);
		return vec4(mix(lid * 0.92, hex(0x6a3428), ra * 0.8), 0.0);
	}
	vec3 c = mix(hex(0xe8e2ee), hex(0xffffff), smoothstep(0.9, 0.1, u.y));
	vec2 iu = u - j[2].xy;
	iu.y *= AR.y / AR.x;
	float ri = length(iu);
	if (j[2].z > 0.5) {
		// schwindelig: Spirale
		float w = atan(iu.y, iu.x);
		float sp = abs(fract(ri * 2.6 - w / TAU * seite + j[2].w) - 0.5);
		return vec4(mix(hex(0x33405c), c, clamp(smoothstep(0.13, 0.24, sp) + step(0.88, ri), 0.0, 1.0)), 0.35);
	}
	vec3 iris = mix(hex(0x3d5b74), hex(0x9cc4dc), smoothstep(0.30, -0.45, iu.y));
	iris *= 0.85 + 0.25 * rausch(vec3(atan(iu.y, iu.x) * 7.0, ri * 3.0, 1.0));
	c = mix(c, hex(0x22384c), smoothstep(0.56, 0.51, ri));
	c = mix(c, iris, smoothstep(0.49, 0.43, ri));
	c = mix(c, hex(0x0a0a12), smoothstep(0.27, 0.22, ri));
	c = mix(c, vec3(1.0), smoothstep(0.155, 0.11, length((iu - vec2(-0.17, 0.20)) * vec2(1.0, 0.85))));
	c = mix(c, vec3(1.0), smoothstep(0.08, 0.05, length(iu - vec2(0.18, -0.18))) * 0.7);
	c *= mix(0.60, 1.0, smoothstep(0.0, 0.40, oben - u.y));
	if (gl > 0.0) {
		vec3 g = mix(vec3(1.0, 0.12, 0.02), vec3(1.0, 0.92, 0.45), smoothstep(0.75, 0.10, ri));
		return vec4(mix(c, g, gl), gl > 0.5 ? 2.0 : 0.4);
	}
	return vec4(c, 0.55);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = im_kopf(p);
	if (m == M_AUGE) {
		return auge(p);
	}
	if (m == M_MUND) {
		return vec4(hex(0x5a101c) * mix(0.35, 1.0, smoothstep(0.30, 0.60, q.z)), 0.15);
	}
	if (m == M_ZAHN) {
		return vec4(hex(0xfffaf0), 0.5);
	}
	if (m == M_ZUNGE) {
		return vec4(hex(0xf0788c), 0.4);
	}
	if (m == M_KRONE) {
		return vec4(hex(0xffc93a), 0.72);
	}
	if (m == M_JUWEL) {
		return vec4(hex(0xe8324a), 0.85);
	}
	float f = fbm(q * 7.0);
	if (m == M_HAAR) {
		return vec4(mix(hex(0x3b2417), hex(0x7a5034), f), 0.0);
	}
	if (m == M_SEITE) {
		float grau = smoothstep(1.75, 1.15, q.y) * 0.75;
		return vec4(mix(mix(hex(0x4a3022), hex(0x6d4a34), f), hex(0xa39a94), grau), 0.0);
	}
	if (m == M_BRAUE) {
		return vec4(mix(hex(0x5a3a24), hex(0x8a6040), f), 0.0);
	}
	// Haut: Filz mit Wangenrot, Lippen und leichtem Bartschatten
	vec3 c = mix(hex(0xf0b592), hex(0xffd0b0), smoothstep(0.3, 1.7, q.y));
	float rot = smoothstep(0.27, 0.05, length(vec2(abs(q.x) - 0.42, q.y - 0.90))) * step(0.1, q.z);
	rot = max(rot, 0.75 * smoothstep(0.20, 0.06, length(q - vec3(0.0, 0.98, 0.90))));
	rot = max(rot, 0.65 * smoothstep(0.66, 0.78, abs(q.x)) * smoothstep(0.30, 0.10, abs(q.y - 1.13)));
	c = mix(c, hex(0xf27d6a), rot * 0.55);
	float bart = smoothstep(0.80, 0.50, q.y + 0.35 * abs(q.x) - 0.1) * step(0.0, q.z);
	c = mix(c, hex(0xb99584), bart * 0.28);
	vec3 mp = q - vec3(0.0, 0.660, 0.64);
	float krumm = (0.40 * j[3].y + 0.05) * mp.x * mp.x * 2.2;
	float hoehe = 0.045 + 0.28 * j[0].x;
	float mund = ell(mp - vec3(0.0, krumm - hoehe + 0.045, 0.0), vec3(0.300 - 0.03 * j[0].x, hoehe, 0.34));
	c = mix(c, hex(0xd9705f), smoothstep(0.060, 0.030, mund) * step(0.2, q.z) * 0.75);
	c *= 0.93 + 0.14 * rausch(q * 60.0);
	return vec4(c, 0.10);
}

vec3 kaemmen(vec3 p, float m) {
	if (m == M_HAAR) {
		return vec3(0.35, 0.9, -0.5);
	}
	if (m == M_BRAUE) {
		return vec3(sign(p.x), 0.25, 0.0);
	}
	return vec3(0.0, -0.6, -0.8);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
