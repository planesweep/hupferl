// Seeigel: Kugel voller Stacheln mit glühenden Spitzen und mürrischem Gesicht. Ursprung in der Mitte.
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.150, 0.045, 0.350);
const vec3 AUGE_R = vec3(0.130, 0.150, 0.100);
const float FELL = 0.030;
#define LID 0x7a44b8
#define IRIS_D 0x7a4a00
#define IRIS_H 0xffe04a
#define IRIS_GR 0.62
#define PUPILLE 0.32
#define EIGENE_MASKE

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	vec3 r = vec3(ell(k, vec3(0.430, 0.410, 0.420)), M_FELL, FELL);
	float st = 1e3;
	for (int i = 0; i < 40; i++) {
		float f = float(i) + 0.5;
		float y = 1.0 - 2.0 * f / 40.0;
		float w = f * 2.39996;
		float q = sqrt(1.0 - y * y);
		vec3 ri = vec3(q * sin(w), y, q * cos(w));
		// vorne Platz fürs Gesicht: Stacheln dort zur Seite legen
		float vorne = smoothstep(0.62, 0.95, dot(ri, normalize(vec3(0.0, -0.05, 1.0))));
		if (vorne > 0.3) {
			continue;
		}
		ri = normalize(ri + vec3(0.05 * sin(j[3].w + f), 0.05 * cos(j[3].w + f * 1.7), 0.0));
		float lang = 0.80 + 0.055 * sin(f * 3.1) + 0.030 * sin(j[3].w + f * 1.3);
		st = min(st, kapsel(k, ri * 0.34, ri * lang, 0.066, 0.009));
	}
	r = uu(r, vec3(st, M_HORN, 0.0));
	float auf = j[2].y;
	vec3 m = k - vec3(0.0, -0.165, 0.375);
	float loch = maul(m, 0.120, 0.040 + 0.08 * auf, -0.035, 0.12);
	r = schneiden(r, loch);
	if (loch < 0.08) {
		vec3 ms = vec3(abs(m.x), m.yz);
		r = uu(r, vec3(kapsel(ms, vec3(0.060, -0.075, -0.015), vec3(0.060, 0.000, -0.005), 0.026, 0.010), M_ZAHN, 0.0));
	}
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.110, 0.036, j[3].x), M_BRAUE, 0.012));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 5.0);
	if (m == M_BRAUE) {
		return vec4(hex(0x2a1048), 0.0);
	}
	if (m == M_HORN) {
		float weit = length(k);
		vec3 c = mix(hex(0x3a1a78), hex(0x8a3ad0), smoothstep(0.42, 0.62, weit));
		c = mix(c, hex(0xff4ac0), smoothstep(0.60, 0.72, weit));
		c = mix(c, hex(0xffc8f0), smoothstep(0.72, 0.80, weit));
		return vec4(c, 0.50);
	}
	vec3 c = mix(hex(0x4a2090), hex(0x8a50d8), smoothstep(-0.35, 0.35, k.y));
	float ba = smoothstep(0.09, 0.03, length(vec2(abs(k.x) - 0.275, k.y + 0.105))) * step(0.0, k.z);
	c = mix(c, hex(0xff5ab0), ba * 0.55);
	return vec4(c * (0.88 + 0.24 * fleck), 0.0);
}

float maske(float m) {
	return m == M_HORN ? 1.0 : 0.0;
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
