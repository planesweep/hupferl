// Wolle, das Wolkenschaf: ein Bausch aus Locken mit dunklem Gesicht, Glöckchen und vier baumelnden Beinchen.
// Schaut nach +Z, Ursprung in der Mitte des Bauschs.
//   4/5 Kopf   6: Beine (Schwung vorne links, vorne rechts, hinten links, hinten rechts)   7.x Ohren
#define KOPF
#define FELL_WEG 0.05
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.165, 0.045, 0.265);
const vec3 AUGE_R = vec3(0.138, 0.178, 0.105);
#define LID 0x6a6494
#define IRIS_D 0x7a3c0c
#define IRIS_H 0xffb03a
#define IRIS_GR 0.62
#define PUPILLE 0.38

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float w = 0.016 * sin(j[3].w);
	// Bausch aus dicken Locken
	float d = ell(k, vec3(0.60, 0.42, 0.64));
	d = smin(d, length(s - vec3(0.27, 0.27 + w, 0.26)) - 0.285, 0.05);
	d = smin(d, length(s - vec3(0.30, 0.25 - w, -0.24)) - 0.300, 0.05);
	d = smin(d, length(s - vec3(0.55, 0.02 + w, 0.03)) - 0.285, 0.05);
	d = smin(d, length(s - vec3(0.45, -0.10 - w, 0.40)) - 0.255, 0.05);
	d = smin(d, length(s - vec3(0.44, -0.12 + w, -0.42)) - 0.265, 0.05);
	d = smin(d, length(s - vec3(0.20, -0.22, 0.10)) - 0.290, 0.05);
	d = smin(d, length(k - vec3(0.0, 0.36 - w, 0.02)) - 0.270, 0.05);
	d = smin(d, length(k - vec3(0.0, 0.05 + w, -0.68)) - 0.240, 0.05);
	vec3 r = vec3(d, M_FELL, 0.072);
	// Stummelschwanz
	r = su(r, vec3(length(k - vec3(0.0, 0.16, -0.92)) - 0.130, M_FELL, 0.060), 0.03);
	// Beinchen mit Hufen
	for (int i = 0; i < 4; i++) {
		float sx = i % 2 == 0 ? 1.0 : -1.0;
		float sz = i < 2 ? 1.0 : -1.0;
		vec3 a = vec3(0.270 * sx, -0.360, 0.290 * sz);
		vec3 f = a + vec3(0.02 * sx, -0.300 * cos(j[6][i]), 0.300 * sin(j[6][i]));
		r = uu(r, vec3(kapsel(k, a, f, 0.092, 0.078), M_BAUCH, 0.012));
		r = uu(r, vec3(smax(kapsel(k, f, f + (f - a) * 0.22, 0.092, 0.100), dot(k - f, normalize(f - a)) - 0.115, 0.03), M_HORN, 0.0));
	}
	// Kopf: samtig dunkel, helle Schnauze
	vec3 q = im_kopf(p);
	vec3 h = vec3(abs(q.x), q.y, q.z);
	float ko = ell(q, vec3(0.335, 0.345, 0.310));
	ko = smin(ko, ell(q - vec3(0.0, -0.175, 0.160), vec3(0.215, 0.165, 0.200)), 0.10);
	r = uu(r, vec3(ko, M_BAUCH, 0.014));
	// Ohren hängen zur Seite
	vec3 o = transpose(dreh(vec3(0.0, 0.25, -0.42 + 0.35 * j[7].x))) * (h - vec3(0.285, 0.110, -0.030));
	r = su(r, vec3(ell(o - vec3(0.170, 0.0, 0.0), vec3(0.215, 0.105, 0.062)), M_BAUCH, 0.014), 0.04);
	r = uu(r, vec3(ell(o - vec3(0.180, 0.0, 0.045), vec3(0.150, 0.062, 0.030)), M_A, 0.0));
	// Wollpony
	float po = length(q - vec3(0.0, 0.345, 0.060)) - 0.180;
	po = smin(po, length(h - vec3(0.160, 0.290, 0.030)) - 0.150, 0.04);
	po = smin(po, length(q - vec3(0.03, 0.270, 0.200)) - 0.115, 0.04);
	r = uu(r, vec3(po, M_FELL, 0.055));
	// Mund und Nase
	float auf = j[2].y;
	r = schneiden(r, maul(q - vec3(0.0, -0.205, 0.345), 0.115, 0.010 + 0.120 * auf, 0.045, 0.10));
	r = uu(r, vec3(ell(q - vec3(0.0, -0.105, 0.350), vec3(0.062, 0.040, 0.038)), M_NASE, 0.0));
	r = uu(r, vec3(braue(h, AUGE_POS, AUGE_R, 0.085, 0.020, j[3].x), M_BRAUE, 0.0));
	// Halsband (färbt das Spiel) mit goldenem Glöckchen
	vec3 b = p - (j[4].xyz + dreh(j[1].xyz) * vec3(0.0, -0.250, -0.060));
	b = transpose(dreh(vec3(0.55, 0.0, 0.0) + j[1].xyz)) * b;
	r = uu(r, vec3(length(vec2(length(b.xz) - 0.262, b.y * 0.8)) - 0.046, M_FLAMME, 0.0));
	vec3 g = b - vec3(0.02 * sin(j[3].w * 2.0), -0.105, 0.315);
	r = uu(r, vec3(smax(length(g) - 0.105, -abs(g.y + 0.030) + 0.010, 0.01), M_B, 0.0));
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 5.0);
	if (m == M_FLAMME) {
		return vec4(vec3(0.95), 0.10);
	}
	if (m == M_A) {
		return vec4(hex(0xffa0b8), 0.0);
	}
	if (m == M_B) {
		return vec4(hex(0xffc832), 0.78);
	}
	if (m == M_HORN) {
		return vec4(hex(0x2e2a48), 0.35);
	}
	if (m == M_NASE) {
		return vec4(hex(0xff8aa4), 0.55);
	}
	if (m == M_BRAUE) {
		return vec4(hex(0xe4e0ff), 0.0);
	}
	if (m == M_BAUCH) {
		vec3 q = im_kopf(p);
		vec3 c = mix(hex(0x464070), hex(0x7a74aa), smoothstep(-0.5, 0.8, n.y));
		float kopf = step(length(q), 0.62);
		c = mix(c, hex(0xa8a2d4), kopf * smoothstep(0.24, 0.16, length((q - vec3(0.0, -0.190, 0.200)) * vec3(1.0, 1.15, 0.6))));
		float ba = smoothstep(0.105, 0.020, length(vec2(abs(q.x) - 0.250, q.y + 0.085))) * step(0.0, q.z);
		c = mix(c, hex(0xff7fae), kopf * ba * 0.55);
		return vec4(c * (0.92 + 0.16 * fleck), 0.0);
	}
	// Watte: oben warmweiß, unten zartes Himmelblau und Rosa
	vec3 c = mix(hex(0xb4c4f4), hex(0xffffff), smoothstep(-0.50, 0.25, k.y));
	c = mix(c, hex(0xffd8ea), 0.45 * smoothstep(0.45, 0.70, fbm(p * 1.8 + 2.0)) * smoothstep(0.3, -0.3, k.y));
	return vec4(c * (0.94 + 0.10 * fleck), 0.0);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
