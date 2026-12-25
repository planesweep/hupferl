// Sturmvogel: dicker Gewittervogel. Füße auf y = 0, schaut nach +Z.
//   j[0] Rumpf xyz, w Streckung   j[1] Drehung   j[2] Flügel hoch (-1..1), Schwindel, Zeit, Lid
//   j[3] Blick x, y, Schnabel auf, Beine angezogen
#include "res://tools/studio/sdf.gdshaderinc"

const float M_FEDER = 1.0;
const float M_BAUCH = 2.0;
const float M_AUGE = 3.0;
const float M_SCHNABEL = 4.0;
const float M_FLUEGEL = 5.0;
const float M_SCHOPF = 6.0;
const float M_KRALLE = 7.0;
const float M_BRAUE = 8.0;
const float M_MUND = 9.0;
const float M_LEDER = 10.0;
const float M_MESSING = 11.0;
const vec3 AP = vec3(0.235, 0.430, 0.520);
const vec3 AR = vec3(0.205, 0.220, 0.130);

vec3 im_rumpf(vec3 p) {
	vec3 q = transpose(dreh(j[1].xyz)) * (p - j[0].xyz);
	float s = j[0].w;
	return vec3(q.x * sqrt(s), q.y / s, q.z * sqrt(s));
}

vec3 map(vec3 p) {
	vec3 q = im_rumpf(p);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	// hoher, eiförmiger Körper mit eigenem Kopf
	float d = ell(q - vec3(0.0, 0.34, 0.02), vec3(0.62, 0.56, 0.58));
	d = smin(d, ell(q - vec3(0.0, -0.26, 0.0), vec3(0.74, 0.62, 0.70)), 0.22);
	vec3 r = vec3(d, M_FEDER, 0.090);
	r = su(r, vec3(ell(q - vec3(0.0, -0.26, 0.26), vec3(0.56, 0.52, 0.52)), M_BAUCH, 0.070), 0.08);
	// Augen
	float auge = ell(s - AP, AR);
	r.z *= smoothstep(-0.02, 0.15, auge);
	r = uu(r, vec3(auge, M_AUGE, 0.0));
	float schw = j[2].y;
	float bi = mix(0.17, 0.34, schw);
	float bo = mix(0.37, 0.26, schw);
	float br = kapsel(s, AP + vec3(-0.17, bi, 0.10), AP + vec3(0.24, bo, -0.08), 0.080, 0.050);
	r = uu(r, vec3(br, M_BRAUE, 0.055));
	// Hakenschnabel
	float auf = j[3].z;
	vec3 sq = q - vec3(0.0, 0.20, 0.55);
	float ob = smin(ell(sq - vec3(0.0, 0.03, 0.12), vec3(0.165, 0.115, 0.34)), kapsel(sq, vec3(0.0, 0.03, 0.36), vec3(0.0, -0.17, 0.60), 0.095, 0.020), 0.10);
	float un = ell(sq - vec3(0.0, -0.10 - 0.14 * auf, 0.08), vec3(0.150, 0.070, 0.215));
	r.z *= smoothstep(-0.02, 0.10, min(ob, un));
	r = uu(r, vec3(un, M_SCHNABEL, 0.0));
	r = uu(r, vec3(ob, M_SCHNABEL, 0.0));
	if (auf > 0.05) {
		r = uu(r, vec3(ell(sq - vec3(0.0, -0.045 - 0.05 * auf, 0.05), vec3(0.125, 0.05 + 0.06 * auf, 0.17)), M_MUND, 0.0));
	}
	// Fliegerkappe mit Brille auf der Stirn
	vec3 kp = q - vec3(0.0, 0.40, -0.02);
	float kap = max(ell(kp, vec3(0.665, 0.590, 0.625)), -(q.y - 0.60 + 0.55 * q.z));
	kap = min(kap, ell(s - vec3(0.60, 0.34, 0.02), vec3(0.090, 0.200, 0.170)));
	r = uu(r, vec3(kap, M_LEDER, 0.012));
	vec3 bq = transpose(dreh(vec3(-0.62, 0.0, 0.0))) * (s - vec3(0.200, 0.835, 0.400));
	float rand = length(vec2(length(bq.xy) - 0.165, bq.z)) - 0.042;
	r = uu(r, vec3(rand, M_MESSING, 0.0));
	r = uu(r, vec3(ell(bq, vec3(0.160, 0.160, 0.055)), M_MUND + 0.5, 0.0));
	// Federschopf wie Blitze nach hinten
	float sch = 1e3;
	for (int i = 0; i < 5; i++) {
		float w = (float(i) - 2.0) * 0.36;
		vec3 fu = vec3(sin(w) * 0.20, 0.86, -0.26);
		vec3 sp = fu + vec3(sin(w) * 0.42, 0.34 - 0.10 * abs(w), -0.34);
		sch = smin(sch, kapsel(q, fu, sp, 0.110, 0.018), 0.05);
	}
	r = uu(r, vec3(sch, M_SCHOPF, 0.050));
	// Flügel: Armknochen und fünf große Schwungfedern
	float hub = j[2].x;
	vec3 sl = vec3(0.62, 0.12, -0.08);
	vec3 el = sl + vec3(0.62 * cos(hub * 0.9), 0.62 * sin(hub * 0.9) + 0.06, -0.08);
	vec3 ha = el + vec3(0.62 * cos(hub * 1.25 + 0.10), 0.62 * sin(hub * 1.25 + 0.10), -0.06);
	vec3 fs = vec3(s.xy, (s.z + 0.10) * 1.6 - 0.10);
	float fl = smin(kapsel(fs, sl, el, 0.235, 0.195), kapsel(fs, el, ha, 0.195, 0.120), 0.10);
	r = su(r, vec3(fl * 0.72, M_FLUEGEL, 0.055), 0.08);
	float fed = 1e3;
	for (int i = 0; i < 6; i++) {
		float t = float(i) / 5.0;
		vec3 fu = t < 0.5 ? mix(sl, el, 0.35 + t * 1.3) : mix(el, ha, (t - 0.5) * 2.0);
		float w = mix(-1.45, 0.15, t) + hub * (0.55 + 0.75 * t);
		vec3 sp = fu + vec3(cos(w), sin(w), -0.05) * mix(0.50, 0.66, t);
		vec3 zq = vec3(s.xy, (s.z + 0.14 + 0.02 * float(i)) * 2.6 - 0.14);
		fed = min(fed, kapsel(zq, fu, sp, 0.135, 0.050));
	}
	r = uu(r, vec3(fed * 0.45, M_FLUEGEL, 0.022));
	// Schwanzfedern
	float sw = 1e3;
	for (int i = 0; i < 3; i++) {
		float w = (float(i) - 1.0) * 0.45;
		sw = min(sw, kapsel(q, vec3(0.0, -0.30, -0.62), vec3(sin(w) * 0.55, -0.12, -1.18), 0.150, 0.070));
	}
	r = uu(r, vec3(sw, M_FLUEGEL, 0.040));
	// Beine mit Krallen
	float zu = j[3].w;
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		vec3 h = vec3(0.27 * seite, -0.70, 0.06);
		vec3 f = h + mix(vec3(0.02 * seite, -0.30, 0.06), vec3(0.0, -0.16, -0.14), zu);
		float b = kapsel(q, h, f, 0.070, 0.060);
		for (int k = 0; k < 3; k++) {
			float w = (float(k) - 1.0) * 0.55;
			b = smin(b, kapsel(q, f, f + vec3(sin(w) * 0.20, -0.02 - 0.08 * zu, cos(w) * 0.23), 0.058, 0.036), 0.03);
		}
		b = smin(b, kapsel(q, f, f + vec3(0.0, -0.02, -0.15), 0.055, 0.032), 0.03);
		r = uu(r, vec3(b, M_KRALLE, 0.0));
	}
	return r;
}

vec4 auge(vec3 p) {
	vec3 q = im_rumpf(p);
	float seite = sign(q.x);
	vec2 u = (vec2(abs(q.x), q.y) - AP.xy) / AR.xy;
	u.x *= seite;
	vec2 iu = u - j[3].xy;
	float ri = length(iu);
	if (j[2].y > 0.5) {
		float w = atan(iu.y, iu.x);
		float sp = abs(fract(ri * 2.4 - w / TAU * seite + j[2].z) - 0.5);
		return vec4(mix(hex(0x241a40), hex(0xffffff), clamp(smoothstep(0.13, 0.24, sp) + step(0.90, ri), 0.0, 1.0)), 0.4);
	}
	float oben = 0.55 + 0.42 * u.x * seite - 1.4 * j[2].w;
	if (u.y > oben) {
		return vec4(hex(0x372c60), 0.0);
	}
	vec3 c = mix(hex(0xe8ecff), hex(0xffffff), smoothstep(0.8, 0.0, u.y));
	c = mix(c, hex(0x5a0a14), smoothstep(0.52, 0.47, ri));
	c = mix(c, mix(hex(0xff3a2a), hex(0xffb03a), smoothstep(0.3, -0.4, iu.y)), smoothstep(0.44, 0.36, ri));
	c = mix(c, hex(0x14060e), smoothstep(0.24, 0.19, ri));
	c = mix(c, vec3(1.0), smoothstep(0.16, 0.11, length(iu - vec2(-0.17, 0.19))));
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.42, oben - u.y));
	return vec4(c, 0.6);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = im_rumpf(p);
	float f = fbm(q * 4.5);
	if (m == M_AUGE) { return auge(p); }
	if (m == M_SCHNABEL) { return vec4(mix(hex(0xf08a18), hex(0xffd04a), smoothstep(-0.10, 0.25, q.y)), 0.55); }
	if (m == M_LEDER) { return vec4(mix(hex(0x6a3a1e), hex(0xa8683a), f), 0.22); }
	if (m == M_MESSING) { return vec4(hex(0xf0b030), 0.7); }
	if (m == M_MUND + 0.5) { return vec4(mix(hex(0x2a6a9a), hex(0x9ae0ff), smoothstep(0.75, 0.98, q.y)), 0.95); }
	if (m == M_MUND) { return vec4(hex(0x8a1c34), 0.3); }
	if (m == M_KRALLE) { return vec4(mix(hex(0xe88a1c), hex(0xffc04a), f), 0.35); }
	if (m == M_SCHOPF) {
		return vec4(mix(hex(0xffb81e), hex(0xfff08a), smoothstep(0.70, 1.15, q.y)), 0.0);
	}
	if (m == M_BRAUE) { return vec4(hex(0x1e1638), 0.0); }
	if (m == M_BAUCH) {
		return vec4(mix(hex(0xb8bcec), hex(0xe8ecff), smoothstep(-0.8, 0.1, q.y)) * (0.9 + 0.18 * f), 0.0);
	}
	vec3 dunkel = hex(0x2c2458);
	vec3 hell = hex(0x5f5aa8);
	if (m == M_FLUEGEL) {
		vec3 c = mix(hex(0x4a4796), hex(0x231c48), smoothstep(0.65, 1.75, length(q.xy)));
		// gelbe Blitzbinde
		float zz = abs(fract(abs(q.x) * 3.2) - 0.5) * 0.24;
		float bl = smoothstep(0.050, 0.030, abs(length(q.xy - vec2(0.0, 0.10)) - 1.18 - zz));
		c = mix(c, hex(0xffd23a), bl);
		return vec4(c * (0.88 + 0.24 * f), 0.0);
	}
	vec3 c = mix(dunkel, hell, smoothstep(-0.6, 0.8, q.y + 0.4 * (f - 0.5)));
	float ba = smoothstep(0.16, 0.04, length(vec2(abs(q.x) - 0.43, q.y - 0.17))) * step(0.0, q.z);
	return vec4(mix(c, hex(0xe0608c), ba * 0.55), 0.0);
}

vec3 kaemmen(vec3 p, float m) {
	if (m == M_SCHOPF) {
		return vec3(0.0, 1.0, -0.5);
	}
	if (m == M_FLUEGEL) {
		return vec3(sign(p.x) * 1.0, -0.4, 0.0);
	}
	return vec3(0.0, -1.0, -0.1);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
