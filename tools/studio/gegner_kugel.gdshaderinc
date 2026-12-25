// Kanonenkugel mit frechem Gesicht und brennender Lunte. Ursprung in der Mitte.
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.150, 0.075, 0.345);
const vec3 AUGE_R = vec3(0.130, 0.150, 0.090);
#define LID 0x343a68
#define IRIS_D 0x7a1a00
#define IRIS_H 0xff8a2a
#define IRIS_GR 0.58
#define PUPILLE 0.32

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.yz);
	float d = length(k) - 0.415;
	vec3 r = vec3(d, M_FELL, 0.0);
	vec3 m = k - vec3(0.0, -0.125, 0.385);
	float loch = maul(m, 0.190, 0.065 + 0.10 * j[2].y, 0.050, 0.10);
	r = schneiden(r, loch);
	// zusammengebissene Zähne
	float za = max(loch - 0.002, abs(m.z + 0.055) - 0.020);
	// Zahnlücken und Bisslinie
	float ritz = min(abs(mod(m.x + 0.034, 0.068) - 0.034), abs(m.y - 0.050 * m.x * m.x / 0.036 + 0.045));
	za = max(za, min(0.007 - ritz, 0.02));
	r = uu(r, vec3(za, M_ZAHN, 0.0));
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.115, 0.036, j[3].x), M_BRAUE, 0.0));
	}
	vec3 o = normalize(vec3(0.0, 0.62, -0.78));
	float st = kapsel(k, o * 0.38, o * 0.47, 0.105, 0.095);
	r = uu(r, vec3(st, M_A, 0.0));
	vec3 l1 = o * 0.56 + vec3(0.0, 0.03, -0.02);
	r = uu(r, vec3(kapsel(k, o * 0.44, l1, 0.032, 0.026), M_C, 0.0));
	r = uu(r, vec3(flamme(k, l1 - o * 0.02, normalize(vec3(0.0, 0.42, -1.0)), 0.30 + 0.04 * sin(j[3].w * 2.0), 0.085, j[3].w), M_FLAMME, 0.0));
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 6.0);
	if (m == M_FLAMME) {
		return flammenfarbe(p, n, 0.0);
	}
	if (m == M_A) {
		return vec4(mix(hex(0xc88a20), hex(0xffd860), fleck), 0.65);
	}
	if (m == M_BRAUE) {
		return vec4(hex(0x181a2c), 0.3);
	}
	if (m == M_C) {
		return vec4(hex(0xe8c890), 0.0);
	}
	vec3 c = mix(hex(0x16183a), hex(0x3e4478), smoothstep(-0.35, 0.40, k.y));
	c *= 0.90 + 0.20 * rausch(p * 18.0);
	float ba = smoothstep(0.09, 0.03, length(vec2(abs(k.x) - 0.265, k.y + 0.065))) * step(0.0, k.z);
	c = mix(c, hex(0xff6a6a), ba * 0.60);
	return vec4(c, 0.62);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
