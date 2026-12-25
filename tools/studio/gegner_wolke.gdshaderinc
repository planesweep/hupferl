// Grummelwolke: Watte mit dicken Backen. Beim Aufladen wird sie dunkel und ein Blitz schaut unten heraus.
//   3.z = Ladung   10: Backen, Blitzlänge, -, -
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.205, 0.040, 0.475);
const vec3 AUGE_R = vec3(0.145, 0.170, 0.110);
const float FELL = 0.085;
#define LID 0xb8c0dc
#define IRIS_D 0x14306a
#define IRIS_H 0x5aa8f0
#define IRIS_GR 0.58
#define PUPILLE 0.34

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float w = 0.018 * sin(j[3].w);
	float d = ell(k - vec3(0.0, 0.02, 0.0), vec3(0.62, 0.38, 0.44));
	d = smin(d, length(k - vec3(-0.06, 0.24 + w, -0.02)) - 0.375, 0.07);
	d = smin(d, length(k - vec3(0.36, 0.13 - w, -0.03)) - 0.270, 0.06);
	d = smin(d, length(k - vec3(-0.43, 0.08 - w, -0.03)) - 0.280, 0.06);
	d = smin(d, length(s - vec3(0.66, -0.10 + w, 0.0)) - 0.215, 0.06);
	d = smin(d, length(s - vec3(0.22, -0.24 - w, 0.06)) - 0.250, 0.07);
	d = smin(d, length(s - vec3(0.49, -0.20, 0.08)) - 0.200, 0.06);
	// Backen
	d = smin(d, length(s - vec3(0.325, -0.125, 0.33)) - 0.145 - 0.065 * j[10].x, 0.09);
	vec3 r = vec3(d, M_FELL, FELL);
	// Fell im Gesicht kürzer
	r.z *= mix(0.30, 1.0, smoothstep(0.20, 0.50, length(vec2(k.x * 0.8, k.y + 0.02)) + 2.0 * step(k.z, 0.0)));
	// Schmollmund
	float auf = j[2].y;
	vec3 m = k - vec3(0.0, -0.175, 0.47);
	float loch = maul(m, 0.115, 0.045 + 0.10 * auf, -0.045, 0.16);
	r = schneiden(r, loch);
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.135, 0.044, j[3].x), M_BRAUE, 0.022));
	}
	// Blitz: Zickzack aus drei Balken
	float l = j[10].y;
	if (l > 0.02) {
		vec3 b = k - vec3(0.02, -0.38, 0.06);
		b.y /= l;
		float bl = 1e3;
		vec2 a0 = vec2(0.06, 0.10);
		vec2 a1 = vec2(-0.09, -0.26);
		vec2 a2 = vec2(0.09, -0.30);
		vec2 a3 = vec2(-0.05, -0.66);
		bl = min(bl, kapsel(b, vec3(a0, 0.0), vec3(a1, 0.0), 0.085, 0.060));
		bl = min(bl, kapsel(b, vec3(a1, 0.0), vec3(a2, 0.0), 0.052, 0.058));
		bl = min(bl, kapsel(b, vec3(a2, 0.0), vec3(a3, 0.0), 0.062, 0.010));
		r = uu(r, vec3(bl * min(l, 1.0) * 0.9, M_FLAMME, 0.0));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float lad = j[3].z;
	if (m == M_FLAMME) {
		float t = 1.0 - clamp(dot(n, zum_betrachter()), 0.0, 1.0);
		return vec4(mix(hex(0xfffbd0), hex(0xffc21c), smoothstep(0.10, 0.75, t)), 2.0);
	}
	if (m == M_BRAUE) {
		return vec4(mix(hex(0x3c4470), hex(0x22243e), lad), 0.0);
	}
	float fleck = fbm(p * 4.0);
	vec3 hell = mix(hex(0x6f7cb0), hex(0xcdd6f2), smoothstep(-0.45, 0.40, k.y));
	vec3 dunkel = mix(hex(0x3a3e66), hex(0x7a80a8), smoothstep(-0.40, 0.45, k.y));
	vec3 c = mix(hell, dunkel, lad);
	float ba = smoothstep(0.13, 0.03, length(vec2(abs(k.x) - 0.375, k.y + 0.115))) * step(0.0, k.z);
	c = mix(c, hex(0xff8aa8), ba * (0.55 + 0.25 * j[10].x));
	return vec4(c * (0.90 + 0.20 * fleck), 0.0);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
