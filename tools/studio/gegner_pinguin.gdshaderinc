// Echo-Pinguin: kugelrund mit weißem Bauch und flauschigen Ohrenschützern (er hört jeden Sprung!). Füße auf y = 0.
//   6/7 Füße   10: Flügel links, Flügel rechts, Schopf, -
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.158, 0.270, 0.345);
const vec3 AUGE_R = vec3(0.130, 0.155, 0.095);
const vec3 LEIB = vec3(0.465, 0.590, 0.440);
const float FELL = 0.040;
#define LID 0xe8ecfa
#define IRIS_D 0x0a3a6a
#define IRIS_H 0x4ab4f0
#define IRIS_GR 0.60
#define PUPILLE 0.36

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float leib = ell(k, LEIB);
	leib = smin(leib, ell(k - vec3(0.0, -0.22, 0.02), vec3(0.50, 0.38, 0.46)), 0.14);
	leib = smin(leib, ell(k - vec3(0.0, 0.26, 0.03), vec3(0.415, 0.355, 0.385)), 0.10);
	leib = smin(leib, kapsel(k, vec3(0.0, -0.40, -0.32), vec3(0.0, -0.42, -0.56), 0.11, 0.045), 0.10);
	vec3 r = vec3(leib, M_FELL, FELL);
	// Schopf
	float sch = kapsel(k, vec3(0.0, 0.58, 0.06), vec3(0.03 + 0.10 * j[10].z, 0.76, 0.00), 0.055, 0.022);
	sch = smin(sch, kapsel(k, vec3(0.0, 0.58, 0.02), vec3(-0.09 + 0.10 * j[10].z, 0.72, -0.05), 0.050, 0.020), 0.03);
	r = su(r, vec3(sch, M_A, 0.030), 0.04);
	// Flügelchen
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		vec3 f = vec3(k.x * seite, k.y, k.z) - vec3(0.42, 0.12, 0.0);
		f = transpose(dreh(vec3(0.0, 0.0, i == 0 ? j[10].x : j[10].y))) * f;
		float fl = ell(f - vec3(0.02, -0.21, 0.0), vec3(0.070, 0.270, 0.150));
		r = su(r, vec3(fl, M_A, 0.022), 0.05);
	}
	// Ohrenschützer mit Bügel
	float bu = length(vec2(length(k.xy - vec2(0.0, 0.25)) - 0.430, k.z + 0.01)) - 0.032;
	bu = max(bu, 0.26 - k.y);
	r = uu(r, vec3(bu, M_C, 0.0));
	r = uu(r, vec3(ell(s - vec3(0.425, 0.235, 0.0), vec3(0.075, 0.150, 0.150)), M_B, 0.060));
	// Schnabel
	float auf = j[2].y;
	vec3 b = k - vec3(0.0, 0.130, 0.390);
	float ob = kapsel(b, vec3(0.0, 0.0, 0.0), vec3(0.0, -0.035, 0.170), 0.088, 0.026);
	ob = max(ob, -(b.y + 0.030 + 0.16 * b.z));
	float un = kapsel(b, vec3(0.0, -0.040, 0.0), vec3(0.0, -0.070 - 0.075 * auf, 0.130), 0.062, 0.024);
	r.z *= smoothstep(0.0, 0.07, min(ob, un));
	r = uu(r, vec3(min(ob, un) * 0.9, M_NASE, 0.0));
	if (auf > 0.3) {
		r = uu(r, vec3(ell(b - vec3(0.0, -0.055 - 0.025 * auf, 0.060), vec3(0.042, 0.022 * auf, 0.066)), M_ZUNGE, 0.0));
	}
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.105, 0.030, j[3].x), M_BRAUE, 0.012));
	}
	for (int i = 0; i < 2; i++) {
		vec3 fuss = j[6 + i].xyz;
		vec3 fq = transpose(dreh(vec3(j[6 + i].w, i == 0 ? 0.25 : -0.25, 0.0))) * (p - fuss);
		vec3 fs = vec3(abs(fq.x), fq.yz);
		float fu = ell(fq - vec3(0.0, -0.005, 0.07), vec3(0.140, 0.062, 0.175));
		fu = smin(fu, length(fq - vec3(0.0, -0.01, 0.225)) - 0.055, 0.03);
		fu = smin(fu, length(fs - vec3(0.105, -0.01, 0.185)) - 0.052, 0.03);
		fu = smin(fu, kapsel(p, fuss, vec3(fuss.x * 0.9, j[0].y - 0.42, 0.0), 0.060, 0.070), 0.04);
		r = uu(r, vec3(fu, M_NASE, 0.0));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 5.0);
	if (m == M_NASE) {
		return vec4(mix(hex(0xf08a14), hex(0xffbe3c), smoothstep(-0.3, 0.7, n.y)), 0.38);
	}
	if (m == M_B) {
		return vec4(mix(hex(0xff5a78), hex(0xff9ab0), fleck), 0.0);
	}
	if (m == M_C) {
		return vec4(hex(0xffd84a), 0.5);
	}
	vec3 dunkel = mix(hex(0x262a4e), hex(0x4c5488), smoothstep(-0.5, 0.6, k.y));
	if (m == M_A) {
		return vec4(dunkel * (0.85 + 0.30 * fleck), 0.0);
	}
	if (m == M_BRAUE) {
		return vec4(hex(0x1a1c38), 0.0);
	}
	// Bauch und herzförmige Gesichtsmaske
	float b = smoothstep(0.36, 0.31, length((k.xy - vec2(0.0, -0.20)) * vec2(1.02, 0.86)));
	b = max(b, smoothstep(0.205, 0.165, length((vec2(abs(k.x), k.y) - vec2(0.150, 0.235)) * vec2(1.0, 0.90))));
	b *= smoothstep(-0.05, 0.08, k.z);
	vec3 c = mix(dunkel, mix(hex(0xe4e8fa), hex(0xffffff), smoothstep(-0.5, 0.1, k.y)), b);
	float ba = smoothstep(0.09, 0.03, length(vec2(abs(k.x) - 0.250, k.y - 0.090))) * step(0.0, k.z);
	c = mix(c, hex(0xff8aa0), ba * 0.75);
	return vec4(c * (0.90 + 0.20 * fleck), 0.0);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
