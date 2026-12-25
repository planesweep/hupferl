// Feuermolch: kurzbeiniger Salamander mit Flammenkamm und Ringelschwanz. Füße auf y = 0.
//   6-9 Füße (links vorn, rechts vorn, links hinten, rechts hinten)   10-14 Schwanz   15: Backen, -, -, -
#define KOPF
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.200, 0.165, 0.130);
const vec3 AUGE_R = vec3(0.150, 0.170, 0.135);
const vec3 SCHAEDEL = vec3(0.360, 0.270, 0.370);
const float FELL = 0.016;
#define LID 0xff8440
#define IRIS_D 0x5a0a0a
#define IRIS_H 0xff5a2a
#define IRIS_GR 0.58
#define PUPILLE 0.34
#define FELL_WEG 0.03

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	float leib = ell(k, vec3(0.290, 0.260, 0.560));
	leib = smin(leib, ell(k - vec3(0.0, -0.03, -0.12), vec3(0.31, 0.26, 0.38)), 0.10);
	vec3 r = vec3(leib, M_FELL, FELL);
	r = su(r, vec3(ell(k - vec3(0.0, -0.09, 0.05), vec3(0.235, 0.205, 0.52)), M_BAUCH, 0.010), 0.03);
	float sw = 1e3;
	for (int i = 10; i < 14; i++) {
		float t = float(i - 10) / 4.0;
		sw = smin(sw, kapsel(p, j[i].xyz, j[i + 1].xyz, mix(0.190, 0.060, t), mix(0.190, 0.060, t + 0.25)), 0.05);
	}
	r = su(r, vec3(sw, M_FELL, FELL), 0.09);
	// Hals und Kopf
	mat3 kr = dreh(j[1].xyz);
	r = su(r, vec3(kapsel(p, j[0].xyz + kr * vec3(0.0, 0.02, 0.34), j[4].xyz - vec3(0.0, 0.05, 0.05), 0.22, 0.20), M_FELL, FELL), 0.08);
	vec3 q = im_kopf(p);
	vec3 s = vec3(abs(q.x), q.yz);
	float kopf = ell(q, SCHAEDEL);
	kopf = smin(kopf, ell(q - vec3(0.0, -0.045, 0.21), vec3(0.310, 0.185, 0.250)), 0.10);
	kopf = smin(kopf, ell(s - vec3(0.24, -0.06, 0.16), vec3(0.14, 0.13, 0.15) * (1.0 + 0.45 * j[15].x)), 0.07);
	kopf = smin(kopf, ell(s - AUGE_POS + vec3(0.02, 0.02, 0.05), vec3(0.175, 0.185, 0.165)), 0.07);
	r = su(r, vec3(kopf, M_FELL, FELL), 0.05);
	r = uu(r, vec3(ell(s - vec3(0.080, 0.040, 0.445), vec3(0.020, 0.015, 0.018)), M_NASE, 0.0));
	// breites Maul
	float auf = j[2].y;
	vec3 m = q - vec3(0.0, -0.065, 0.455);
	m.z += 0.9 * m.x * m.x;
	float loch = maul(m, 0.240, 0.026 + 0.17 * auf, 0.075 * (1.0 - 0.5 * auf), 0.17);
	r = schneiden(r, loch);
	if (loch < 0.10) {
		if (j[3].z > 0.05) {
			r = uu(r, vec3(flamme(m, vec3(0.0, -0.075, -0.10), normalize(vec3(0.0, 0.12, 1.0)), 0.16 + 0.28 * j[3].z, 0.070 * j[3].z + 0.012, j[3].w), M_FLAMME, 0.0));
		} else {
			r = uu(r, vec3(max(ell(m - vec3(0.0, -0.06 - 0.10 * auf, -0.08), vec3(0.12, 0.04, 0.10)), loch - 0.004), M_ZUNGE, 0.0));
		}
		vec3 ms = vec3(abs(m.x), m.yz);
		r = uu(r, vec3(zahn(ms, vec3(0.140, 0.030, -0.035), 0.050, 0.028), M_ZAHN, 0.0));
	}
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.110, 0.034, j[3].x), M_BRAUE, 0.0));
	}
	// Flammenkamm: vom Kopf bis zum Schwanzansatz
	float fl = 1e3;
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		vec3 a = vec3(0.0, 0.215 - 0.030 * abs(f - 1.0), 0.20 - 0.21 * f);
		fl = min(fl, flamme(k, a, normalize(vec3(0.0, 1.0, -0.42)), 0.36 - 0.045 * abs(f - 1.0) + 0.05 * sin(j[3].w + f * 1.9), 0.088, j[3].w + f * 1.7));
	}
	fl = min(fl, flamme(q, vec3(0.0, 0.235, -0.06), normalize(vec3(0.0, 1.0, -0.40)), 0.27 + 0.04 * sin(j[3].w + 2.0), 0.075, j[3].w + 0.6));
	vec3 en = normalize(j[14].xyz - j[13].xyz);
	fl = min(fl, flamme(p, j[14].xyz, normalize(en + vec3(0.0, 0.8, 0.0)), 0.27 + 0.03 * sin(j[3].w), 0.080, j[3].w + 4.0));
	r = uu(r, vec3(fl, M_FLAMME, 0.0));
	// Beinchen
	for (int i = 0; i < 4; i++) {
		float seite = (i == 0 || i == 2) ? 1.0 : -1.0;
		vec3 huefte = j[0].xyz + kr * vec3(0.20 * seite, -0.08, i < 2 ? 0.27 : -0.30);
		vec3 fuss = j[6 + i].xyz;
		vec3 knie = mix(huefte, fuss, 0.5) + vec3(0.09 * seite, 0.05, 0.0);
		float be = smin(kapsel(p, huefte, knie, 0.115, 0.090), kapsel(p, knie, fuss, 0.090, 0.070), 0.04);
		vec3 fq = p - fuss;
		vec3 fs = vec3(abs(fq.x), fq.yz);
		float fu = smin(kapsel(fq, vec3(0.0), vec3(0.0, -0.02, 0.13), 0.055, 0.050), kapsel(fs, vec3(0.0), vec3(0.085, -0.02, 0.095), 0.050, 0.046), 0.02);
		r = su(r, vec3(smin(be, fu, 0.03), M_FUSS, 0.012), 0.03);
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	vec3 q = im_kopf(p);
	float fleck = fbm(p * 5.0);
	if (m == M_FLAMME) {
		return flammenfarbe(p, n, 0.0);
	}
	if (m == M_BRAUE || m == M_NASE) {
		return vec4(hex(0x7a1c0c), 0.0);
	}
	if (m == M_BAUCH) {
		return vec4(mix(hex(0xf0a060), hex(0xffe0ac), smoothstep(0.2, 0.7, abs(sin(k.z * 17.0)))), 0.0);
	}
	vec3 c = mix(hex(0xd83c14), hex(0xff8236), smoothstep(0.15, 0.80, p.y + 0.15 * n.y));
	if (m == M_FUSS) {
		return vec4(mix(c, hex(0xb82c10), 0.55) * (0.90 + 0.20 * fleck), 0.0);
	}
	// gelbe Tupfen
	float am_kopf = step(length(q / SCHAEDEL), 1.7);
	float tu = 1e3;
	vec3 s = vec3(abs(k.x), k.yz);
	tu = min(tu, length(s - vec3(0.24, 0.13, 0.12)) - 0.075);
	tu = min(tu, length(s - vec3(0.27, 0.06, -0.12)) - 0.095);
	tu = min(tu, length(s - vec3(0.20, 0.15, -0.34)) - 0.070);
	tu = min(tu, length(p - j[11].xyz - vec3(-0.08, 0.10, 0.0)) - 0.085);
	tu = min(tu, length(p - j[12].xyz - vec3(-0.06, 0.08, 0.0)) - 0.060);
	c = mix(c, hex(0xffd23b), smoothstep(0.012, -0.012, tu) * (1.0 - am_kopf * step(0.2, k.z)));
	if (am_kopf > 0.5) {
		c = mix(c, hex(0xffcf90), smoothstep(-0.07, -0.13, q.y) * smoothstep(0.05, 0.25, q.z) * 0.9);
		float ba = smoothstep(0.10, 0.03, length(vec2(abs(q.x) - 0.31, q.y + 0.035))) * step(0.0, q.z);
		c = mix(c, hex(0xffb03a), ba * (0.45 + 0.5 * j[15].x));
	}
	return vec4(c * (0.90 + 0.20 * fleck), 0.08);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
