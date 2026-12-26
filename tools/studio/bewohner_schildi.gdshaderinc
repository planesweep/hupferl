// Schildi, das Schildkröten-Taxi: gelber Panzer mit Taxi-Karo am Rand, oben flach zum Draufstehen, Chauffeursmütze.
// Schaut nach +Z, Ursprung in der Mitte des Panzers.
//   4/5 Kopf   6: Vorderflosse links, rechts, Hinterflossen links, rechts (Schlagwinkel)
#define KOPF
#define FELL_WEG 0.02
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.185, 0.075, 0.325);
const vec3 AUGE_R = vec3(0.142, 0.182, 0.100);
#define LID 0x6cc24a
#define IRIS_D 0x5a2408
#define IRIS_H 0xf0902c
#define IRIS_GR 0.60
#define PUPILLE 0.36

const vec3 PANZER = vec3(0.0, 0.02, -0.34);

// Sechseck-Platten von oben: Abstand zur Fuge
float platten(vec2 p) {
	p *= 2.15;
	const vec2 r = vec2(1.0, 1.7320508);
	vec2 a = mod(p, r) - r * 0.5;
	vec2 b = mod(p - r * 0.5, r) - r * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	g = abs(g);
	return (0.5 - max(dot(g, normalize(r)), g.x)) / 2.15;
}

float flosse(vec3 p, vec3 schulter, float seite, float schlag, float lang, float breit) {
	vec3 q = p - schulter;
	q.x *= seite;
	q = transpose(dreh(vec3(0.0, 0.55, -0.45 + schlag))) * q;
	// zur Spitze hin nach hinten gebogen, wie ein Paddel
	q.z += 0.38 * q.x * q.x;
	float d = ell(q - vec3(lang * 0.52, 0.0, 0.0), vec3(lang * 0.62, 0.075, breit));
	return smin(d, length(q) - 0.115, 0.10) * 0.85;
}

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = k - PANZER;
	// Kuppel, oben abgeflacht
	float kup = ell(s, vec3(0.80, 0.56, 1.02));
	kup = smax(kup, s.y - 0.400, 0.16);
	kup = smax(kup, -0.06 - s.y, 0.05);
	float fuge = platten(s.xz + vec2(0.0, 0.02));
	kup += 0.020 * smoothstep(0.045, 0.0, fuge) * smoothstep(0.02, 0.14, s.y);
	vec3 r = vec3(kup * 0.92, M_HORN, 0.0);
	// Rand mit Taxi-Karo
	float ra = length(vec2((length(s.xz / vec2(0.80, 1.02)) - 1.0) * 0.86, (s.y + 0.045) * 0.80)) - 0.092;
	r = uu(r, vec3(ra * 0.9, M_A, 0.0));
	// Bauch
	r = su(r, vec3(ell(s - vec3(0.0, -0.10, 0.0), vec3(0.72, 0.24, 0.94)), M_BAUCH, 0.0), 0.04);
	// Flossen und Schwänzchen
	float fl = flosse(k, vec3(0.56, -0.12, 0.24), 1.0, j[6].x, 0.86, 0.225);
	fl = min(fl, flosse(k, vec3(-0.56, -0.12, 0.24), -1.0, j[6].y, 0.86, 0.225));
	fl = min(fl, flosse(k, vec3(0.44, -0.14, -0.98), 1.0, j[6].z - 0.15, 0.50, 0.165));
	fl = min(fl, flosse(k, vec3(-0.44, -0.14, -0.98), -1.0, j[6].w - 0.15, 0.50, 0.165));
	fl = min(fl, kapsel(k, vec3(0.0, -0.10, -1.24), vec3(0.03 * sin(j[3].w), -0.06, -1.56), 0.085, 0.020));
	r = uu(r, vec3(fl, M_FUSS, 0.0));
	// Hals und Kopf
	vec3 q = im_kopf(p);
	vec3 a = vec3(abs(q.x), q.y, q.z);
	float hals = kapsel(p, j[0].xyz + dreh(j[1].xyz) * vec3(0.0, -0.02, 0.52), j[4].xyz + vec3(0.0, -0.20, -0.08), 0.215, 0.190);
	float ko = ell(q, vec3(0.415, 0.395, 0.400));
	ko = smin(ko, ell(a - vec3(0.165, -0.130, 0.170), vec3(0.215, 0.180, 0.220)), 0.12);
	ko = smin(ko, hals, 0.10);
	r = uu(r, vec3(ko, M_FELL, 0.0));
	// Lächeln, geht beim Freuen auf
	float auf = j[2].y;
	float loch = maul(q - vec3(0.0, -0.135, 0.395), 0.175, 0.012 + 0.175 * auf, 0.055, 0.13);
	r = schneiden(r, loch);
	if (loch < 0.01 && auf > 0.2) {
		r = uu(r, vec3(ell(q - vec3(0.0, -0.215 - 0.05 * auf, 0.330), vec3(0.105, 0.055, 0.080)), M_ZUNGE, 0.0));
	}
	// Chauffeursmütze: Teller, Band und Schirm
	vec3 h = dreh(vec3(-0.20, 0.0, -0.10)) * (q - vec3(0.0, 0.400, -0.045));
	float teller = ell(h - vec3(0.0, 0.130, -0.015), vec3(0.455, 0.120, 0.455));
	float band = smax(length(h.xz) - 0.345, abs(h.y - 0.020) - 0.065, 0.02);
	r = uu(r, vec3(smin(teller, band, 0.03), M_B, 0.0));
	vec3 v = h - vec3(0.0, -0.020 - 0.30 * max(h.z - 0.25, 0.0), 0.225);
	r = uu(r, vec3(smax(ell(v, vec3(0.330, 0.036, 0.330)), 0.02 - v.z, 0.02) * 0.85, M_C, 0.0));
	r = uu(r, vec3(ell(h - vec3(0.0, 0.075, 0.365), vec3(0.070, 0.070, 0.035)), M_D, 0.0));
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	vec3 s = k - PANZER;
	float fleck = fbm(p * 5.0);
	if (m == M_HORN) {
		float f = platten(s.xz + vec2(0.0, 0.02));
		vec3 c = mix(hex(0xffb81c), hex(0xffe25a), smoothstep(0.02, 0.20, f));
		c = mix(hex(0xb8640c), c, smoothstep(0.0, 0.030, f));
		return vec4(c * (0.94 + 0.12 * fleck), 0.45);
	}
	if (m == M_A) {
		// Karo in zwei Reihen, schwarz und weiß
		float w = atan(s.x / 0.80, s.z / 1.02) / TAU * 30.0;
		float ka = mod(floor(w) + step(0.0, s.y + 0.045), 2.0);
		return vec4(mix(hex(0xfffaf0), hex(0x24222e), ka), 0.50);
	}
	if (m == M_BAUCH) {
		return vec4(hex(0xffeeb8) * (0.92 + 0.14 * fleck), 0.15);
	}
	if (m == M_B) {
		vec3 h = im_kopf(p);
		return vec4(mix(hex(0x2a3f96), hex(0x4a6ad8), smoothstep(-0.2, 0.9, n.y)) * (0.95 + 0.05 * sin(h.x * 130.0) * sin(h.z * 130.0)), 0.10);
	}
	if (m == M_C) {
		return vec4(hex(0x1c2038), 0.75);
	}
	if (m == M_D) {
		return vec4(hex(0xffcc3a), 0.75);
	}
	// Haut: grün mit helleren Tupfen, Gesicht mit Bäckchen
	vec3 c = mix(hex(0x4aa83c), hex(0x9ae05a), smoothstep(-0.6, 0.8, n.y));
	float tu = smoothstep(0.56, 0.68, rausch(p * 8.0 + 5.0));
	if (m == M_FELL) {
		vec3 q = im_kopf(p);
		float ba = smoothstep(0.110, 0.020, length(vec2(abs(q.x) - 0.290, q.y + 0.095))) * step(0.0, q.z);
		c = mix(c, hex(0xff8a7a), ba * 0.60);
		float nl = smoothstep(0.022, 0.012, length(vec2(abs(q.x) - 0.045, q.y + 0.035))) * step(0.2, q.z);
		c = mix(c, hex(0x2c6a28), nl);
		tu *= smoothstep(0.15, -0.10, q.z);
	}
	c = mix(c, hex(0xc4f07c), tu * 0.55);
	return vec4(c * (0.94 + 0.12 * fleck), 0.30);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
