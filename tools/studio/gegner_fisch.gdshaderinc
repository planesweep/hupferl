// Blubbi: runder Fisch mit Schmolllippen. Ursprung in der Körpermitte.
//   10: Schwanzschlag, Biegung, Brustflossen, -
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.225, 0.120, 0.345);
const vec3 AUGE_R = vec3(0.150, 0.175, 0.130);
const vec3 LEIB = vec3(0.370, 0.415, 0.540);
const float FELL = 0.020;
#define LID 0xff9450
#define IRIS_D 0x0a3a7a
#define IRIS_H 0x4ac0ff
#define IRIS_GR 0.58
#define PUPILLE 0.34

vec3 gebogen(vec3 k) {
	float h = max(0.0, -k.z);
	k.x -= j[10].y * h * h;
	return k;
}

vec3 schwanzraum(vec3 k) {
	return transpose(dreh(vec3(0.0, j[10].x, 0.0))) * (k - vec3(0.0, 0.0, -0.52));
}

vec3 koerper(vec3 p) {
	vec3 k = gebogen(im_koerper(p));
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float leib = ell(k, LEIB);
	leib = smin(leib, kapsel(k, vec3(0.0, 0.0, -0.20), vec3(0.0, 0.0, -0.58), 0.24, 0.085), 0.12);
	vec3 r = vec3(leib, M_FELL, FELL);
	// Schwanzflosse: zwei runde Lappen mit Rillen
	vec3 t = schwanzraum(k);
	float rille = 0.010 * sin(atan(t.y, -t.z) * 26.0) * smoothstep(0.05, 0.25, -t.z);
	vec3 ts = vec3(t.x, abs(t.y), t.z);
	vec2 d = vec2(0.80, 0.60);
	vec3 tq = vec3(ts.x, dot(ts.yz, vec2(d.x, d.y)), dot(ts.yz, vec2(d.y, -d.x)));
	float sw = ell(tq - vec3(0.0, -0.02, 0.23), vec3(0.050, 0.130, 0.235)) - rille;
	r = su(r, vec3(sw * 0.85, M_FLUEGEL, 0.0), 0.04);
	// Rückenflosse
	vec3 rf = k - vec3(0.0, 0.37, -0.06);
	float ri2 = 0.010 * sin(rf.z * 52.0 + rf.y * 14.0) * smoothstep(0.0, 0.12, rf.y);
	float fl = ell(vec3(rf.x, rf.y - 0.03, rf.z + 0.45 * rf.y), vec3(0.046, 0.215, 0.215)) - ri2;
	r = su(r, vec3(fl * 0.8, M_FLUEGEL, 0.0), 0.04);
	float bf = ell(vec3(k.x, k.y + 0.42, k.z + 0.12 - 0.5 * (k.y + 0.42)), vec3(0.040, 0.115, 0.110));
	r = su(r, vec3(bf * 0.8, M_FLUEGEL, 0.0), 0.03);
	// Brustflossen paddeln
	vec3 b = transpose(dreh(vec3(0.35, -0.55 - j[10].z, -0.35))) * (s - vec3(0.32, -0.12, 0.06));
	float pr = 0.008 * sin(b.y * 60.0) * smoothstep(-0.05, -0.2, b.z);
	r = su(r, vec3((ell(b - vec3(0.0, 0.0, -0.14), vec3(0.035, 0.105, 0.185)) - pr) * 0.85, M_FLUEGEL, 0.0), 0.02);
	// Maul mit dicken Lippen
	float auf = j[2].y;
	vec3 m = k - vec3(0.0, -0.115, 0.505);
	float hm = 0.030 + 0.085 * auf;
	float lo = ell(m - vec3(0.0, 0.0, 0.04), vec3(0.105, hm, 0.16));
	r = schneiden(r, lo);
	vec3 lq = vec3(m.x, (m.y + 0.35 * m.x * m.x) * 0.115 / (hm + 0.022), m.z);
	float li = length(vec2(length(lq.xy) - 0.115, lq.z * 0.9)) - 0.048;
	r = uu(r, vec3(li * 0.62, M_A, 0.0));
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.115, 0.036, j[3].x), M_BRAUE, 0.014));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = gebogen(im_koerper(p));
	float fleck = fbm(p * 5.0);
	if (m == M_BRAUE) {
		return vec4(hex(0x8a2e10), 0.0);
	}
	if (m == M_A) {
		return vec4(hex(0xff6a7a), 0.55);
	}
	if (m == M_FLUEGEL) {
		vec3 t = schwanzraum(k);
		float weit = max(smoothstep(0.10, 0.42, -t.z) * step(t.z, 0.0), max(smoothstep(0.42, 0.62, k.y), smoothstep(0.32, 0.48, abs(k.x))));
		return vec4(mix(hex(0xff9a24), hex(0xffe070), weit) * (0.88 + 0.24 * fleck), 0.34);
	}
	vec3 c = mix(hex(0xe8501c), hex(0xff8a3c), smoothstep(-0.35, 0.35, k.y));
	// gestickte Schuppen
	vec2 u = vec2(k.z * 9.0, atan(k.y, abs(k.x)) * 4.2);
	u.y += 0.5 * mod(floor(u.x), 2.0);
	vec2 f = fract(u) - vec2(0.05, 0.5);
	float bogen = smoothstep(0.09, 0.03, abs(length(f) - 0.62)) * smoothstep(0.20, 0.02, k.z);
	c = mix(c, hex(0xffc070), bogen * 0.60);
	// weiße Binde hinter dem Kopf
	float bi = smoothstep(0.075, 0.045, abs(k.z - 0.085 + 0.20 * k.y * k.y));
	c = mix(c, hex(0xfff4e0), bi * 0.95);
	float b = smoothstep(-0.18, -0.30, k.y + 0.10 * fleck);
	c = mix(c, hex(0xffe0a8), b * 0.9);
	float ba = smoothstep(0.10, 0.03, length(vec2(k.z - 0.30, k.y + 0.075)));
	c = mix(c, hex(0xff5a6a), ba * 0.55);
	return vec4(c * (0.90 + 0.20 * fleck), 0.0);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
