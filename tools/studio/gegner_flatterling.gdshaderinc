// Flatterling: dicker oranger Vogel mit kurzen Flügeln, Schopf und strengem Blick. Ursprung in der Körpermitte.
//   10: Flügelschlag, Flügel vor/zurück, Schwanz, -
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.180, 0.110, 0.385);
const vec3 AUGE_R = vec3(0.160, 0.180, 0.115);
const vec3 LEIB = vec3(0.500, 0.470, 0.470);
const float FELL = 0.055;
#define LID 0xffa84a
#define IRIS_D 0x0a4a5a
#define IRIS_H 0x4ae0d0
#define IRIS_GR 0.56
#define PUPILLE 0.32

vec3 fluegelraum(vec3 s) {
	vec3 w = transpose(dreh(vec3(0.0, j[10].y, j[10].x))) * (s - vec3(0.40, 0.06, -0.06));
	return w;
}

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float leib = ell(k, LEIB);
	leib = smin(leib, ell(s - vec3(0.25, -0.10, 0.22), vec3(0.20, 0.17, 0.19)), 0.15);
	vec3 r = vec3(leib, M_FELL, FELL);
	// Schwanzfedern
	vec3 t = transpose(dreh(vec3(-0.55 + j[10].z, 0.0, 0.0))) * (k - vec3(0.0, -0.08, -0.40));
	float sw = ell(t - vec3(0.0, 0.0, -0.20), vec3(0.085, 0.045, 0.26));
	sw = smin(sw, ell(dreh(vec3(0.0, 0.42, 0.0)) * vec3(abs(t.x), t.yz) - vec3(0.0, 0.0, -0.18), vec3(0.075, 0.045, 0.23)), 0.03);
	r = su(r, vec3(sw, M_FLUEGEL, 0.030), 0.04);
	// Schopf: drei Federn nach hinten geschwungen
	float schopf = kapsel(k, vec3(0.0, 0.42, 0.08), vec3(0.0, 0.70, -0.06), 0.070, 0.045);
	schopf = smin(schopf, kapsel(s, vec3(0.04, 0.42, 0.08), vec3(0.13, 0.62, -0.02), 0.060, 0.036), 0.03);
	r = su(r, vec3(schopf, M_A, 0.040), 0.05);
	// Flügel: Arm und vier Federn, zum Rand hin gefächert
	vec3 w = fluegelraum(s);
	float fl = ell(w - vec3(0.13, 0.02, 0.0), vec3(0.21, 0.135, 0.070));
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		float wi = 0.26 - f * 0.34;
		vec2 ri = vec2(cos(wi), sin(wi));
		vec3 fq = w - vec3(0.12 + 0.02 * f, 0.0, -0.012 * f);
		vec3 fl_q = vec3(dot(fq.xy, ri), dot(fq.xy, vec2(-ri.y, ri.x)), fq.z);
		fl = smin(fl, ell(fl_q - vec3(0.23 - 0.025 * f, 0.0, 0.0), vec3(0.250 - 0.02 * f, 0.112, 0.048)), 0.022);
	}
	r = su(r, vec3(fl, M_FLUEGEL, 0.026), 0.03);
	// Schnabel
	float auf = j[2].y;
	vec3 b = k - vec3(0.0, -0.045, 0.43);
	float ob = kapsel(b, vec3(0.0, 0.010, 0.0), vec3(0.0, -0.055, 0.225), 0.105, 0.026);
	ob = max(ob, -(b.y + 0.030 + 0.32 * b.z));
	float un = kapsel(b, vec3(0.0, -0.045 - 0.03 * auf, 0.0), vec3(0.0, -0.090 - 0.12 * auf, 0.145), 0.075, 0.028);
	r.z *= smoothstep(0.0, 0.07, min(ob, un));
	r = uu(r, vec3(min(ob, un) * 0.9, M_NASE, 0.0));
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.135, 0.040, j[3].x), M_BRAUE, 0.018));
	}
	// Füßchen baumeln
	for (int i = 0; i < 2; i++) {
		vec3 f = p - j[6 + i].xyz;
		float fu = kapsel(p, j[6 + i].xyz, j[0].xyz + vec3(j[6 + i].x, -0.36, 0.0), 0.030, 0.035);
		vec3 fs = vec3(abs(f.x), f.yz);
		fu = smin(fu, kapsel(fs, vec3(0.0, 0.0, 0.0), vec3(0.075, -0.03, 0.115), 0.036, 0.030), 0.02);
		fu = smin(fu, kapsel(f, vec3(0.0), vec3(0.0, -0.03, 0.145), 0.036, 0.030), 0.02);
		r = uu(r, vec3(fu, M_NASE, 0.0));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 5.0);
	if (m == M_NASE) {
		return vec4(mix(hex(0xf08a10), hex(0xffd23b), smoothstep(-0.10, 0.02, k.y)), 0.45);
	}
	if (m == M_BRAUE) {
		return vec4(hex(0x9a3c10), 0.0);
	}
	if (m == M_A) {
		return vec4(mix(hex(0xf07a28), hex(0xff4a38), smoothstep(0.45, 0.65, k.y)), 0.0);
	}
	if (m == M_FLUEGEL) {
		vec3 w = fluegelraum(vec3(abs(k.x), k.yz));
		float weit = k.z < -0.45 ? -k.z - 0.35 : w.x;
		vec3 c = mix(hex(0xf58a30), hex(0xffc858), smoothstep(0.08, 0.26, weit));
		c = mix(c, hex(0xfff0b8), smoothstep(0.34, 0.46, weit));
		return vec4(c * (0.88 + 0.24 * fleck), 0.0);
	}
	vec3 fell = mix(hex(0xe86a1c), hex(0xffa648), smoothstep(-0.42, 0.40, k.y));
	float b = smoothstep(0.38, 0.27, length((k - vec3(0.0, -0.24, 0.34)) * vec3(0.95, 1.0, 0.8)));
	// helle Maske ums Gesicht
	b = max(b, smoothstep(0.24, 0.18, length(vec2(abs(k.x) - 0.17, k.y - 0.09))) * step(0.0, k.z) * 0.75);
	vec3 c = mix(fell, hex(0xffe6bc), b);
	float ba = smoothstep(0.11, 0.03, length(vec2(abs(k.x) - 0.345, k.y + 0.085))) * step(0.0, k.z);
	c = mix(c, hex(0xff6a5a), ba * 0.55);
	return vec4(c * (0.88 + 0.24 * fleck), 0.0);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
