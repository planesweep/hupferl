// Hopsi: dicker Frosch mit Glubschaugen und Sprungbeinen. Füße auf y = 0.
//   6/7 Füße   8/9 Hände   10: Kehle, -, -, -
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.265, 0.430, 0.215);
const vec3 AUGE_R = vec3(0.172, 0.180, 0.135);
const vec3 LEIB = vec3(0.560, 0.410, 0.500);
const float FELL = 0.018;
#define LID 0x4cc882
#define IRIS_D 0x8a4a00
#define IRIS_H 0xffc83a
#define IRIS_GR 0.56
#define PUPILLE 0.32
#define FELL_WEG 0.03

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float leib = ell(k, LEIB);
	leib = smin(leib, ell(k - vec3(0.0, -0.13, -0.02), vec3(0.58, 0.30, 0.50)), 0.12);
	// Augenhügel
	leib = smin(leib, ell(s - AUGE_POS + vec3(0.0, 0.015, 0.085), vec3(0.205, 0.205, 0.180)), 0.10);
	vec3 r = vec3(leib, M_FELL, FELL);
	r = su(r, vec3(ell(k - vec3(0.0, -0.185, 0.145 + 0.03 * j[10].x), vec3(0.42, 0.23, 0.36) * (1.0 + 0.07 * j[10].x)), M_BAUCH, FELL), 0.05);
	// Warzen
	float wz = length(k - vec3(0.30, 0.22, -0.26)) - 0.072;
	wz = min(wz, length(k - vec3(-0.42, 0.18, 0.02)) - 0.062);
	wz = min(wz, length(k - vec3(-0.30, 0.27, -0.14)) - 0.050);
	wz = min(wz, length(k - vec3(-0.47, 0.03, -0.12)) - 0.048);
	r = su(r, vec3(wz, M_A, 0.010), 0.03);
	// breites Grinsemaul
	float auf = j[2].y;
	float mz = vorn(LEIB, 0.0, -0.02);
	vec3 m = k - vec3(0.0, 0.010, mz);
	m.z += 0.55 * m.x * m.x;
	float loch = maul(m, 0.345, 0.035 + 0.20 * auf, 0.085, 0.13);
	r = schneiden(r, loch);
	if (loch < 0.10) {
		r = uu(r, vec3(max(ell(m - vec3(0.03, -0.10 - 0.13 * auf, -0.08), vec3(0.17, 0.065, 0.12)), loch - 0.004), M_ZUNGE, 0.0));
		vec3 ms = vec3(abs(m.x), m.yz);
		r = uu(r, vec3(zahn(ms, vec3(0.205, 0.045, -0.045), 0.060, 0.036), M_ZAHN, 0.0));
	}
	// Nasenlöcher
	r = uu(r, vec3(ell(s - vec3(0.060, 0.135, vorn(LEIB, 0.06, 0.135)), vec3(0.018, 0.013, 0.016)), M_NASE, 0.0));
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.125, 0.036, j[3].x), M_BRAUE, 0.010));
	}
	mat3 kr = dreh(j[1].xyz);
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		vec3 fuss = j[6 + i].xyz;
		// Schenkel, Unterschenkel, Schwimmfuß
		vec3 huefte = j[0].xyz + kr * vec3(0.42 * seite, -0.10, -0.12);
		vec3 knie = mix(huefte, fuss, 0.45) + vec3(0.16 * seite, 0.10, 0.02) * clamp(1.5 - length(huefte - fuss) * 1.4, 0.15, 1.0);
		float be = smin(kapsel(p, huefte, knie, 0.185, 0.140), kapsel(p, knie, fuss + vec3(0.0, 0.05, -0.03), 0.130, 0.072), 0.05);
		vec3 fq = transpose(dreh(vec3(j[6 + i].w, 0.30 * seite, 0.0))) * (p - fuss);
		vec3 fs = vec3(abs(fq.x), fq.yz);
		float fu = ell(fq - vec3(0.0, -0.015, 0.11), vec3(0.135, 0.045, 0.185));
		fu = smin(fu, kapsel(fq, vec3(0.0), vec3(0.0, -0.02, 0.27), 0.045, 0.058), 0.03);
		fu = smin(fu, kapsel(fs, vec3(0.0), vec3(0.135, -0.02, 0.225), 0.045, 0.055), 0.03);
		r = su(r, vec3(be, M_FELL, FELL), 0.03);
		r = su(r, vec3(fu, M_FUSS, 0.010), 0.03);
		vec3 schulter = j[0].xyz + kr * vec3(0.34 * seite, -0.15, 0.26);
		float arm = kapsel(p, schulter, j[8 + i].xyz, 0.082, 0.060);
		vec3 h = p - j[8 + i].xyz;
		vec3 hs = vec3(abs(h.x), h.yz);
		arm = smin(arm, kapsel(hs, vec3(0.0), vec3(0.065, -0.02, 0.07), 0.045, 0.040), 0.02);
		arm = smin(arm, kapsel(h, vec3(0.0), vec3(0.0, -0.02, 0.10), 0.045, 0.040), 0.02);
		r = su(r, vec3(arm, M_FUSS, 0.010), 0.02);
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 5.0);
	if (m == M_BRAUE || m == M_NASE) {
		return vec4(hex(0x14583a), 0.0);
	}
	if (m == M_BAUCH) {
		return vec4(mix(hex(0xa8e8a8), hex(0xf0ffd0), smoothstep(-0.40, -0.05, k.y)) * (0.92 + 0.16 * fleck), 0.0);
	}
	if (m == M_A) {
		return vec4(hex(0xb4f06a), 0.15);
	}
	vec3 c = mix(hex(0x1f9a5c), hex(0x5ae08c), smoothstep(-0.35, 0.50, k.y));
	if (m == M_FUSS) {
		return vec4(hex(0x86d84e) * (0.88 + 0.24 * fleck), 0.10);
	}
	// dunkle Tupfen auf dem Rücken
	float tu = smoothstep(0.62, 0.70, rausch(k * 5.2 + 3.0)) * smoothstep(0.25, -0.05, k.z);
	c = mix(c, hex(0x1a7a4c), tu * 0.8);
	float ba = smoothstep(0.12, 0.03, length(vec2(abs(k.x) - 0.42, k.y - 0.02))) * step(0.0, k.z);
	c = mix(c, hex(0xff8a7a), ba * 0.55);
	return vec4(c * (0.90 + 0.20 * fleck), 0.0);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
