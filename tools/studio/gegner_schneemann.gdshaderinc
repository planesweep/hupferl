// Schneemann Flocki: zwei Schneekugeln, Strickmütze, Schal, Fäustlinge und Karottennase. Boden bei y = 0.
//   8/9 Hände   10: Schneeball in der Hand (w = Größe)   11: Schalende
#define KOPF
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.140, 0.020, 0.310);
const vec3 AUGE_R = vec3(0.112, 0.135, 0.085);
const vec3 SCHAEDEL = vec3(0.400, 0.360, 0.380);
#define LID 0xe4eefc
#define IRIS_D 0x14142a
#define IRIS_H 0x3a4a7a
#define IRIS_GR 0.70
#define PUPILLE 0.46

float schneehaut(vec3 p) {
	return 0.022 * (fbm(p * 6.0) - 0.5) + 0.007 * (rausch(p * 34.0) - 0.5);
}

vec3 muetzenraum(vec3 q) {
	return transpose(dreh(vec3(-0.16, 0.0, 0.10))) * (q - vec3(0.0, 0.10, -0.02));
}

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	float leib = ell(k, vec3(0.555, 0.475, 0.535));
	leib = smin(leib, ell(k - vec3(0.0, -0.27, 0.0), vec3(0.60, 0.19, 0.57)), 0.12);
	vec3 q = im_kopf(p);
	vec3 s = vec3(abs(q.x), q.yz);
	float kopf = ell(q, SCHAEDEL);
	kopf = smin(kopf, ell(s - vec3(0.17, -0.11, 0.17), vec3(0.17, 0.14, 0.16)), 0.10);
	vec3 r = vec3(min(leib, kopf) + schneehaut(p), M_FELL, 0.0);
	// Kohleknöpfe
	for (int i = 0; i < 2; i++) {
		float y = 0.13 - 0.23 * float(i);
		float kn = ell(k - vec3(0.0, y, vorn(vec3(0.555, 0.475, 0.535), 0.0, y)), vec3(0.066, 0.066, 0.045)) + 0.02 * (rausch(k * 22.0) - 0.5);
		r = uu(r, vec3(kn, M_NASE, 0.0));
	}
	// Schal: gewickelter Ring mit Strickrippen und wehendem Ende
	vec3 hals = mix(j[0].xyz + vec3(0.0, 0.44 * j[0].w, 0.0), j[4].xyz - vec3(0.0, 0.38, 0.0), 0.5);
	vec3 h = transpose(dreh(j[5].xyz * 0.5)) * (p - hals);
	h.y += 0.09 * h.z;
	float rip = 0.010 * sin(atan(h.x, h.z) * 34.0);
	float sch = length(vec2(length(h.xz) - 0.335, h.y * 0.95)) - 0.092 - rip;
	vec3 a = hals + vec3(-0.17, -0.02, 0.33);
	vec3 e = j[11].xyz;
	vec3 ri = normalize(e - a);
	vec3 lp = p - a;
	float l = dot(lp, ri);
	float len = length(e - a);
	vec3 qu = normalize(cross(ri, vec3(0.0, 0.0, 1.0)));
	vec3 lo = vec3(dot(lp, qu), dot(lp, cross(ri, qu)) + 0.03 * sin(l * 11.0 - j[3].w), l - len * 0.5);
	float en = rbox(lo, vec3(0.105, 0.036, len * 0.5), 0.034) - 0.006 * sin(l * 46.0);
	sch = smin(sch, en * 0.85, 0.04);
	r = uu(r, vec3(sch * 0.85, M_A, 0.014));
	// Mütze: gerippte Kappe, Umschlag, Bommel
	vec3 mq = muetzenraum(q);
	float wi = atan(mq.x, mq.z);
	float kap = ell(mq, vec3(0.415, 0.385, 0.400)) - 0.010 * abs(sin(wi * 11.0));
	kap = max(kap, -(mq.y - 0.09));
	r = uu(r, vec3(kap * 0.85, M_B, 0.012));
	float um = length(vec2(length(mq.xz) - 0.385, (mq.y - 0.115) * 0.72)) - 0.062 - 0.010 * abs(sin(wi * 17.0));
	r = uu(r, vec3(um * 0.85, M_C, 0.012));
	r = uu(r, vec3(length(mq - vec3(0.0, 0.455, 0.0)) - 0.105, M_BAUCH, 0.060));
	// Karotte
	vec3 cq = q - vec3(0.0, -0.075, 0.345);
	float ka = kapsel(cq, vec3(0.0), vec3(0.0, -0.020, 0.300), 0.075, 0.018) + 0.006 * sin(cq.z * 60.0 + 2.0 * sin(atan(cq.x, cq.y)));
	r = uu(r, vec3(ka * 0.9, M_HORN, 0.0));
	// Kohle-Lächeln, beim Werfen offener Mund
	float auf = j[2].y;
	if (auf < 0.30) {
		for (int i = 0; i < 5; i++) {
			float x = (float(i) - 2.0) * 0.075;
			float y = -0.225 + 1.6 * x * x;
			r = uu(r, vec3(length(q - vec3(x, y, vorn(SCHAEDEL * 1.03, x, y) - 0.012)) - 0.027, M_NASE, 0.0));
		}
	} else {
		vec3 m = q - vec3(0.0, -0.185, 0.325);
		float loch = maul(m, 0.150, 0.05 + 0.12 * auf, 0.050, 0.13);
		r = schneiden(r, loch);
		r = uu(r, vec3(max(ell(m - vec3(0.0, -0.05 - 0.09 * auf, -0.06), vec3(0.09, 0.04, 0.09)), loch - 0.004), M_ZUNGE, 0.0));
	}
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.105, 0.030, j[3].x), M_NASE, 0.0));
	}
	// Stockarme mit Fäustlingen
	mat3 kr = dreh(j[1].xyz);
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		vec3 sch0 = j[0].xyz + kr * vec3(0.43 * seite, 0.20, 0.05);
		vec3 hand = j[8 + i].xyz;
		vec3 ell_b = mix(sch0, hand, 0.55) + vec3(0.03 * seite, -0.05, 0.0);
		float arm = min(kapsel(p, sch0, ell_b, 0.042, 0.036), kapsel(p, ell_b, hand, 0.036, 0.032)) + 0.008 * (rausch(p * 26.0) - 0.5);
		r = uu(r, vec3(arm, M_D, 0.0));
		vec3 aus = normalize(hand - ell_b);
		float fa = kapsel(p, hand + aus * 0.02, hand + aus * 0.12, 0.095, 0.100);
		fa = smin(fa, kapsel(p, hand + aus * 0.03, hand + aus * 0.09 + vec3(0.0, 0.10, 0.03), 0.050, 0.044), 0.03);
		r = uu(r, vec3(fa, M_A, 0.020));
		r = uu(r, vec3(length(p - hand - aus * clamp(dot(p - hand, aus), -0.05, 0.0)) - 0.082, M_BAUCH, 0.030));
	}
	if (j[10].w > 0.02) {
		r = uu(r, vec3(length(p - j[10].xyz) - j[10].w + schneehaut(p * 1.3), M_FELL, 0.0));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 q = im_kopf(p);
	float fleck = fbm(p * 5.0);
	if (m == M_NASE) {
		return vec4(hex(0x2c2a3c), 0.55);
	}
	if (m == M_HORN) {
		return vec4(mix(hex(0xff7a14), hex(0xffa63c), fleck), 0.25);
	}
	if (m == M_D) {
		return vec4(mix(hex(0x5a3218), hex(0x9a6234), rausch(p * vec3(30.0, 9.0, 30.0))), 0.0);
	}
	if (m == M_BAUCH) {
		return vec4(hex(0xffffff), 0.0);
	}
	if (m == M_A) {
		vec3 c = mix(hex(0xc41c38), hex(0xf4465a), fleck);
		float st = smoothstep(0.25, 0.10, abs(fract(length(p - j[11].xyz) * 5.0) - 0.5)) * step(length(p - j[11].xyz), 0.24);
		return vec4(mix(c, hex(0xfff0e8), st), 0.0);
	}
	if (m == M_B) {
		vec3 mq = muetzenraum(q);
		float zack = abs(fract(atan(mq.x, mq.z) * 2.5) - 0.5) * 0.12;
		float st = smoothstep(0.030, 0.018, abs(mq.y - 0.245 - zack));
		return vec4(mix(mix(hex(0x2458b8), hex(0x4a90ec), fleck), hex(0xf4f8ff), st), 0.0);
	}
	if (m == M_C) {
		return vec4(mix(hex(0x6ab0ff), hex(0xa8d6ff), fleck), 0.0);
	}
	// Schnee: bläuliche Mulden, Glitzerpunkte
	vec3 c = mix(hex(0xc8dcf6), hex(0xffffff), smoothstep(0.30, 0.62, fleck) * 0.6 + 0.4 * smoothstep(-0.6, 0.4, n.y));
	float gl = step(0.93, hash31(floor(p * 38.0)));
	c += vec3(0.35) * gl;
	float ba = smoothstep(0.10, 0.03, length(vec2(abs(q.x) - 0.265, q.y + 0.110))) * step(0.0, q.z);
	c = mix(c, hex(0xff9ab0), ba * 0.60);
	return vec4(c, 0.10);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
