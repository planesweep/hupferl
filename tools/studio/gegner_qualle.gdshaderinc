// Qualle: leuchtender Glasschirm mit Rüschen und wehenden Tentakeln. Nicht anfassen, sie glüht! Ursprung in der Mitte.
//   3.w = Phase   10: Schirm auf/zu, -, -, -
#define AUGE_SCHUB (1.0 + 0.10 * j[10].x)
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.185, 0.115, 0.455);
const vec3 AUGE_R = vec3(0.130, 0.155, 0.095);
#define LID 0xff6ab8
#define IRIS_D 0x5a0a6a
#define IRIS_H 0xd84aff
#define IRIS_GR 0.60
#define PUPILLE 0.36
#define EIGENE_MASKE

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	float z = j[10].x;
	float br = 1.0 + 0.10 * z;
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float win = atan(k.x, k.z);
	// Schirm: oben Kuppel, unten hohl
	vec3 kq = vec3(k.x / br, k.y, k.z / br);
	float kup = ell(kq - vec3(0.0, 0.02, 0.0), vec3(0.560, 0.540, 0.560));
	kup = smax(kup, -(k.y + 0.10), 0.10);
	kup = smax(kup, -ell(kq - vec3(0.0, -0.16, 0.0), vec3(0.46, 0.26, 0.46)), 0.05);
	vec3 r = vec3(kup, M_FELL, 0.0);
	// Rüschenrand
	float well = 0.030 * sin(win * 9.0);
	float ru = length(vec2(length(kq.xz) - 0.545 - 0.35 * well, k.y + 0.105 + well)) - 0.068;
	r = su(r, vec3(ru * 0.8, M_A, 0.0), 0.05);
	// Tentakel: außen sechs dünne, innen zwei gekräuselte
	float te = 1e3;
	for (int i = 0; i < 6; i++) {
		float w = (float(i) + 0.5) / 6.0 * TAU;
		vec2 fuss = vec2(sin(w), cos(w)) * 0.37 * br;
		float t = clamp((-k.y - 0.08) / 0.92, 0.0, 1.0);
		vec2 schwung = vec2(sin(j[3].w - t * 4.5 + float(i) * 1.1), cos(j[3].w - t * 4.0 + float(i) * 1.7)) * 0.13 * t;
		vec2 m = fuss * (1.0 - 0.30 * t) + schwung;
		float laenge = 0.80 + 0.12 * sin(float(i) * 2.3);
		float d = length(vec3(k.xz - m, max(0.0, -k.y - 0.08 - laenge) + max(0.0, k.y + 0.08))) - mix(0.060, 0.026, t) - 0.010 * sin(k.y * 34.0);
		te = min(te, d);
	}
	r = uu(r, vec3(te * 0.68, M_B, 0.0));
	float in1 = 1e3;
	for (int i = 0; i < 2; i++) {
		float se = i == 0 ? 1.0 : -1.0;
		float t = clamp((-k.y) / 0.62, 0.0, 1.0);
		vec2 m = vec2(se * 0.12 + 0.09 * sin(j[3].w - t * 5.0 + se) * t, 0.05 * se);
		vec2 q = k.xz - m;
		float kraus = 0.035 * sin(k.y * 30.0 + atan(q.x, q.y) * 3.0);
		in1 = min(in1, length(vec3(q, max(0.0, -k.y - 0.62) + max(0.0, k.y))) - mix(0.105, 0.045, t) - kraus * 0.6);
	}
	r = uu(r, vec3(in1 * 0.60, M_C, 0.0));
	// Mund
	vec3 m = k - vec3(0.0, -0.030, 0.535 * br);
	float loch = ell(m, vec3(0.070 + 0.02 * j[2].y, 0.026 + 0.05 * j[2].y, 0.10));
	r = schneiden(r, loch);
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.115, 0.034, j[3].x), M_BRAUE, 0.0));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	if (m == M_BRAUE) {
		return vec4(hex(0x8a1470), 0.2);
	}
	float ndv = clamp(dot(n, zum_betrachter()), 0.0, 1.0);
	float rand = pow(1.0 - ndv, 2.6);
	vec3 licht = normalize(vec3(-0.75, 0.75, 0.25));
	float glanz = pow(clamp(dot(n, normalize(licht + zum_betrachter())), 0.0, 1.0), 60.0);
	if (m == M_A) {
		vec3 c = mix(hex(0xff4aa8), hex(0xffd0f0), 0.35 + 0.35 * n.y + rand * 0.5);
		return vec4(c + glanz, 2.0);
	}
	if (m == M_B || m == M_C) {
		float t = clamp(-k.y / 0.9, 0.0, 1.0);
		vec3 c = mix(m == M_B ? hex(0xff3a9c) : hex(0xff8a5a), hex(0xa03aff), t);
		c = mix(c, hex(0xffd0f8), rand * 0.6 + 0.25 * smoothstep(0.5, 1.0, sin(k.y * 34.0)));
		return vec4(c, 2.0);
	}
	// Kuppel: innen dunkler, Rand hell, Punkte, inneres Leuchten von unten
	vec3 c = mix(hex(0xff2a8c), hex(0xf650c0), smoothstep(-0.1, 0.5, k.y));
	c = mix(c, hex(0xffb060), 0.80 * smoothstep(0.50, 0.0, length(k.xy - vec2(0.0, -0.10))));
	float fl = length(vec2(fract(atan(k.x, k.z) * 1.9 + 0.5) - 0.5, (k.y - 0.36) * 3.2));
	c = mix(c, hex(0xffd8f4), smoothstep(0.24, 0.16, fl) * 0.75);
	c = mix(c, hex(0xffd8fa), rand * 0.85);
	c *= 0.86 + 0.22 * n.y;
	c = mix(c, vec3(1.0), glanz);
	float ba = smoothstep(0.10, 0.03, length(vec2(abs(k.x) - 0.33, k.y - 0.01))) * step(0.0, k.z);
	c = mix(c, hex(0xff2a6a), ba * 0.5);
	return vec4(c, 2.0);
}

// durchscheinende Teile
float maske(float m) {
	return (m == M_FELL || m == M_B || m == M_C) ? 1.0 : (m == M_A ? 0.45 : 0.0);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
