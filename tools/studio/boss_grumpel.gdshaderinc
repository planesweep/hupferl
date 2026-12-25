// Die Grumpel-Könige. ART: 1 = König Grumpel, 2 = Frost-Grumpel, 4 = Vulkan-König
// Füße auf y = 0, Breite etwa 2, schaut nach +Z.
//   j[0] Rumpf xyz, w Streckung   j[1] Drehung   j[2]/j[3] Hand links/rechts   j[4]/j[5] Fuß links/rechts (w Kippen)
//   j[6] Mund auf, Schwindel, Zeit, Lid   j[7] Blick x, y, Umhang-Wind, Flackern
#include "res://tools/studio/sdf.gdshaderinc"

const float M_FELL = 1.0;
const float M_BAUCH = 2.0;
const float M_AUGE = 3.0;
const float M_MUND = 4.0;
const float M_ZAHN = 5.0;
const float M_KRONE = 6.0;
const float M_JUWEL = 7.0;
const float M_UMHANG = 8.0;
const float M_HORN = 9.0;
const float M_PFOTE = 10.0;
const float M_BRAUE = 11.0;
const float M_EIS = 12.0;
const float M_FLAMME = 13.0;
const float M_PELZ = 14.0;
const float M_ZUNGE = 15.0;
const vec3 AP = vec3(0.285, 0.235, 0.760);
const vec3 AR = vec3(0.225, 0.250, 0.150);

vec3 im_rumpf(vec3 p) {
	vec3 q = transpose(dreh(j[1].xyz)) * (p - j[0].xyz);
	float s = j[0].w;
	return vec3(q.x * sqrt(s), q.y / s, q.z * sqrt(s));
}

vec3 map(vec3 p) {
	vec3 q = im_rumpf(p);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	mat3 kr = dreh(j[1].xyz);
	float auf = j[6].x;
	float fl = ART == 4 ? 0.060 : 0.085;
	// Körper: dicker Pelzball, unten breiter
	float d = ell(q, vec3(0.93, 0.86, 0.84));
	d = smin(d, ell(q - vec3(0.0, -0.30, 0.02), vec3(0.98, 0.58, 0.88)), 0.25);
	vec3 r = vec3(d, M_FELL, fl);
	// Bauch und Schnauze
	float schn = ell(q - vec3(0.0, -0.18 - 0.06 * auf, 0.62), vec3(0.50, 0.31 + 0.05 * auf, 0.33));
	r = su(r, vec3(schn, M_BAUCH, 0.030), 0.10);
	// Mund mit Unterbiss
	vec3 mp = q - vec3(0.0, -0.14, 0.84);
	float mund = ell(mp - vec3(0.0, -0.10 * auf - 0.10 * mp.x * mp.x, 0.0), vec3(0.35, 0.035 + 0.165 * auf, 0.27));
	r.z *= smoothstep(0.0, 0.10, mund);
	if (-mund > r.x - 0.006) {
		r = vec3(max(r.x, -mund), M_MUND, 0.0);
	}
	if (mund < 0.02) {
		r = uu(r, vec3(ell(mp - vec3(0.0, -0.20 * auf - 0.02, -0.12), vec3(0.22, 0.07 * auf + 0.003, 0.17)), M_ZUNGE, 0.0));
	}
	// Zähne: zwei große Hauer von unten
	vec3 zq = vec3(abs(mp.x), mp.y, mp.z);
	float zahn = kapsel(zq, vec3(0.185, -0.045 - 0.21 * auf, 0.030), vec3(0.200, 0.125 - 0.15 * auf, 0.085), 0.062, 0.018);
#if ART == 4
	zahn = min(zahn, kapsel(zq, vec3(0.075, 0.03, 0.055), vec3(0.075, -0.065, 0.085), 0.040, 0.012));
	zahn = min(zahn, kapsel(zq, vec3(0.255, 0.02, -0.010), vec3(0.260, -0.075, 0.030), 0.038, 0.012));
#elif ART == 2
	zahn = min(zahn, kapsel(zq, vec3(0.070, 0.03, 0.055), vec3(0.070, -0.095, 0.085), 0.036, 0.008));
#endif
	r = uu(r, vec3(zahn, M_ZAHN, 0.0));
	// Augen
	float auge = ell(s - AP, AR);
	r.z = r.y == M_FELL ? r.z * smoothstep(-0.02, 0.16, auge) : r.z;
	r = uu(r, vec3(auge, M_AUGE, 0.0));
	// böse Brauen, bei Schwindel hochgezogen
	float schw = j[6].y;
	float bi = mix(-0.045, 0.16, schw);
	float bo = mix(0.17, 0.06, schw);
	float bm = 0.235 + AR.y + mix(bi, bo, 0.62);
	float br = kapsel(s, vec3(0.075, 0.205 + AR.y + bi, 0.930), vec3(0.30, bm, 0.895), 0.070, 0.082);
	br = smin(br, kapsel(s, vec3(0.30, bm, 0.895), vec3(0.530, 0.265 + AR.y + bo, 0.735), 0.082, 0.040), 0.05);
	r = uu(r, vec3(br, M_BRAUE, 0.050));
	// Ohrpinsel
#if ART != 4
	float ohr = kapsel(s, vec3(0.62, 0.50, 0.0), vec3(0.86, 0.80, -0.06), 0.170, 0.050);
	r = su(r, vec3(ohr, M_FELL, fl), 0.12);
#endif
	// Hände und Füße
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		vec3 sch = j[0].xyz + kr * vec3(0.80 * seite, 0.02, 0.12);
		vec3 hand = j[2 + i].xyz;
		float arm = kapsel(p, sch, hand, 0.200, 0.185);
		arm = smin(arm, length(p - hand) - 0.235, 0.08);
		r = su(r, vec3(arm, M_FELL, fl * 0.8), 0.07);
		vec3 kl = p - hand;
		float kral = 1e3;
		for (int k = 0; k < 3; k++) {
			vec3 ri = normalize(vec3((float(k) - 1.0) * 0.55, -0.35, 0.85));
			kral = min(kral, kapsel(kl, ri * 0.21, ri * 0.33, 0.050, 0.012));
		}
		r = uu(r, vec3(kral, M_HORN, 0.0));
		vec3 fu = j[4 + i].xyz;
		vec3 fq = transpose(dreh(vec3(j[4 + i].w, 0.0, 0.0))) * (p - fu);
		float pf = ell(fq - vec3(0.0, 0.02, 0.10), vec3(0.285, 0.185, 0.365));
		pf = max(pf, -(fq.y + 0.14));
		vec3 zp = vec3(abs(fq.x), fq.y, fq.z);
		pf = smin(pf, length(zp - vec3(0.0, -0.01, 0.40)) - 0.105, 0.05);
		pf = smin(pf, length(zp - vec3(0.165, -0.02, 0.35)) - 0.095, 0.05);
		r = su(r, vec3(pf, M_PFOTE, 0.030), 0.06);
	}
#if ART != 2
	// Umhang
	float wind = j[7].z;
	vec3 um = p - j[0].xyz;
	float hoch = clamp((0.45 - um.y) / 1.40, 0.0, 1.0);
	float breite = mix(0.62, 1.22, hoch);
	float tz = -0.72 - 0.42 * hoch - wind * hoch * hoch * 0.5 + 0.28 * pow(abs(um.x) / breite, 2.0)
			+ 0.055 * hoch * sin(um.x * 9.0 + j[7].w);
	float tuch = max(abs(um.z - tz) - 0.030, max(abs(um.x) - breite, max(um.y - 0.46, -um.y - 0.95 + 0.06 * sin(um.x * 9.0))));
	r = uu(r, vec3(tuch * 0.60, M_UMHANG, 0.0));
	// Pelzkragen
	vec3 kg = q - vec3(0.0, 0.40, -0.12);
	kg.y += 0.35 * kg.z;
	float kragen = length(vec2(length(kg.xz * vec2(1.0, 1.10)) - 0.86, kg.y)) - 0.125;
	kragen = smax(kragen, kg.z - 0.36, 0.16);
	r = uu(r, vec3(kragen, M_PELZ, 0.070));
#else
	// Frost: dicker Schal
	vec3 kg = q - vec3(0.0, -0.44, 0.02);
	float schal = length(vec2(length(kg.xz * vec2(1.0, 1.08)) - 0.93, kg.y * 0.85)) - 0.135 - 0.012 * sin(atan(kg.x, kg.z) * 26.0);
	schal = smin(schal, rbox(q - vec3(-0.48, -0.66, 0.92), vec3(0.135, 0.27, 0.060), 0.05), 0.04);
	r = uu(r, vec3(schal, M_UMHANG, 0.018));
#endif
	// Krone, Eiszacken oder Hörner mit Flammen
	vec3 kq = transpose(dreh(vec3(-0.12, 0.0, 0.10))) * (q - vec3(0.0, 0.80, 0.02));
	float rad = length(kq.xz);
	float win = atan(kq.x, kq.z);
#if ART == 2
	float eis = 1e3;
	for (int i = 0; i < 7; i++) {
		float w = TAU * float(i) / 7.0;
		vec3 ri = normalize(vec3(sin(w) * 0.42, 1.0, cos(w) * 0.42));
		vec3 fu = vec3(sin(w) * 0.36, -0.08, cos(w) * 0.36);
		float len = 0.46 + 0.16 * sin(float(i) * 2.4 + 1.0);
		vec3 lp = kq - fu;
		float l = dot(lp, ri);
		vec3 qu = lp - ri * l;
		float ec = max(abs(qu.x) * 0.866 + abs(qu.z) * 0.5, abs(qu.z));
		eis = min(eis, max((ec - 0.115 * clamp(1.25 - l / len, 0.0, 1.0)) * 0.80, max(-l, l - len)));
	}
	r = uu(r, vec3(eis * 0.9 - 0.012, M_EIS, 0.0));
#else
	float gr = ART == 4 ? 0.33 : 0.42;
	float zack = 0.25 + 0.17 * pow(abs(cos(win * 2.5)), 1.5);
	float kr2 = max(abs(rad - gr - 0.16 * kq.y) - 0.032, max(-kq.y - 0.06, kq.y - zack)) - 0.018;
	kr2 = min(kr2, ring(kq - vec3(0.0, -0.03, 0.0), gr + 0.01, 0.060));
	r = uu(r, vec3(kr2 * 0.75, M_KRONE, 0.0));
	float wk = floor(win / (TAU / 5.0) + 0.5) * TAU / 5.0;
	r = uu(r, vec3(length(kq - vec3(sin(wk) * (gr + 0.055), 0.115, cos(wk) * (gr + 0.055))) - 0.062, M_JUWEL, 0.0));
	r = uu(r, vec3(length(kq - vec3(sin(wk) * (gr + 0.070), 0.455, cos(wk) * (gr + 0.070))) - 0.056, M_KRONE, 0.0));
#endif
#if ART == 4
	float horn = kapsel(s, vec3(0.55, 0.56, 0.05), vec3(0.88, 0.72, 0.05), 0.185, 0.150);
	horn = smin(horn, kapsel(s, vec3(0.88, 0.72, 0.05), vec3(1.10, 1.02, 0.06), 0.150, 0.100), 0.06);
	horn = smin(horn, kapsel(s, vec3(1.10, 1.02, 0.06), vec3(1.08, 1.42, 0.08), 0.100, 0.018), 0.06);
	horn -= 0.010 * sin((s.x + s.y) * 34.0);
	r = uu(r, vec3(horn * 0.9, M_HORN, 0.0));
	float fla = 1e3;
	for (int i = 0; i < 6; i++) {
		float w = TAU * float(i) / 6.0 + 0.3;
		float h = 0.62 + 0.16 * sin(j[7].w + float(i) * 2.1);
		vec3 fu = vec3(sin(w) * 0.17, 0.02, cos(w) * 0.17);
		fla = smin(fla, kapsel(kq, fu, fu + vec3(0.05 * sin(j[7].w + float(i)), h, 0.0), 0.165, 0.014), 0.07);
	}
	r = uu(r, vec3(fla * 0.9, M_FLAMME, 0.0));
#endif
	return r;
}

vec4 auge(vec3 p) {
	vec3 q = im_rumpf(p);
	float seite = sign(q.x);
	vec2 u = (vec2(abs(q.x), q.y) - AP.xy) / AR.xy;
	u.x *= seite;
	vec2 iu = u - j[7].xy;
	iu.x *= AR.x / AR.y;
	float ri = length(iu);
	vec3 weiss = ART == 4 ? hex(0xffd84a) : (ART == 2 ? hex(0xe6fbff) : hex(0xffffff));
	if (j[6].y > 0.5) {
		float w = atan(iu.y, iu.x);
		float sp = abs(fract(ri * 2.4 - w / TAU * seite + j[6].z) - 0.5);
		return vec4(mix(hex(0x2a1c3c), weiss, clamp(smoothstep(0.13, 0.24, sp) + step(0.90, ri), 0.0, 1.0)), 0.35);
	}
	// schräges Oberlid = grimmig
	float oben = 0.66 + 0.42 * u.x * seite - 1.4 * j[6].w;
	if (u.y > oben) {
		vec3 lid = ART == 4 ? hex(0x6a140c) : (ART == 2 ? hex(0x7fb4e0) : hex(0x5f38a4));
		return vec4(lid * (0.8 + 0.3 * fbm(p * 16.0)), 0.0);
	}
	vec3 c = weiss * mix(0.80, 1.0, smoothstep(0.8, 0.0, u.y));
#if ART == 4
	float pr = length(iu * vec2(2.7, 1.0));
	c = mix(c, hex(0xff7a1a), smoothstep(0.62, 0.30, ri));
	c = mix(c, hex(0x3a0404), smoothstep(0.62, 0.54, pr));
#elif ART == 2
	c = mix(c, hex(0x0c3f74), smoothstep(0.50, 0.45, ri));
	c = mix(c, hex(0x38b4f0), smoothstep(0.42, 0.34, ri) * smoothstep(0.35, -0.4, iu.y));
	c = mix(c, hex(0x061426), smoothstep(0.24, 0.19, ri));
#else
	c = mix(c, hex(0x4a1c08), smoothstep(0.50, 0.45, ri));
	c = mix(c, hex(0xe08a20), smoothstep(0.42, 0.34, ri) * smoothstep(0.35, -0.4, iu.y));
	c = mix(c, hex(0x140810), smoothstep(0.25, 0.20, ri));
#endif
	c = mix(c, vec3(1.0), smoothstep(0.17, 0.12, length(iu - vec2(-0.17, 0.20))));
	c = mix(c, vec3(1.0), smoothstep(0.08, 0.05, length(iu - vec2(0.17, -0.18))) * 0.7);
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.42, oben - u.y));
	return vec4(c, 0.55);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = im_rumpf(p);
	float f = fbm(q * 4.0);
	if (m == M_AUGE) { return auge(p); }
	if (m == M_MUND) { return vec4(hex(0x4a0c1c), 0.15); }
	if (m == M_ZUNGE) { return vec4(ART == 2 ? hex(0x7a9af0) : hex(0xf0708c), 0.4); }
	if (m == M_ZAHN) { return vec4(hex(0xfff6e0), 0.5); }
	if (m == M_KRONE) { return vec4(hex(0xffc22e), 0.72); }
	if (m == M_JUWEL) { return vec4(sin(atan(q.x, q.z) * 2.5) > 0.0 ? hex(0xe8304a) : hex(0x2f8ce8), 0.88); }
	if (m == M_HORN) {
		vec3 c = mix(hex(0xf6e6c6), hex(0x8a6a50), smoothstep(0.75, 1.35, q.y));
		return vec4(c * (0.88 + 0.2 * f), 0.35);
	}
	if (m == M_FLAMME) {
		float h = clamp((q.y - 0.95) / 0.55, 0.0, 1.0);
		return vec4(mix(vec3(1.0, 0.70, 0.12), vec3(1.0, 0.13, 0.01), h), 2.0);
	}
	if (m == M_EIS) {
		float h = clamp((q.y - 0.7) / 0.7, 0.0, 1.0);
		float rn = pow(1.0 - abs(n.z), 2.0);
		return vec4(mix(hex(0x5cb4f0), hex(0xe8fbff), clamp(h * 0.7 + rn * 0.5, 0.0, 1.0)), 0.90);
	}
	if (m == M_PELZ) {
		vec2 g = vec2(atan(q.x, q.z) * 5.0, q.y * 6.0);
		float pu = smoothstep(0.20, 0.10, length(fract(g) - 0.5));
		return vec4(mix(hex(0xfff8ee), hex(0x2a2030), pu), 0.0);
	}
	if (m == M_UMHANG) {
#if ART == 2
		float str = step(0.5, fract(atan(q.x, q.z) * 2.4 + (q.y < -0.60 ? q.y * 7.0 : 0.0)));
		return vec4(mix(hex(0x2058c8), hex(0xf4f8ff), str), 0.0);
#else
		vec3 aus = ART == 4 ? hex(0x5a1a78) : hex(0xc8242e);
		vec3 inn = ART == 4 ? hex(0x2a0a40) : hex(0x7a1020);
		return vec4(mix(inn, aus, step(n.z, 0.0) * 0.5 + 0.5) * (0.88 + 0.2 * f), 0.12);
#endif
	}
#if ART == 1
	vec3 dunkel = hex(0x5a2ea6);
	vec3 hell = hex(0x9a62ea);
	vec3 bauch = hex(0xd8b8ff);
	vec3 pfote = hex(0x4a2488);
#elif ART == 2
	vec3 dunkel = hex(0x6fa8e0);
	vec3 hell = hex(0xd8efff);
	vec3 bauch = hex(0xffffff);
	vec3 pfote = hex(0x4f86c8);
#else
	vec3 dunkel = hex(0x5a0e0a);
	vec3 hell = hex(0xb8301c);
	vec3 bauch = hex(0xf09050);
	vec3 pfote = hex(0x3a0a0a);
#endif
	if (m == M_BAUCH) { return vec4(bauch * (0.90 + 0.16 * f), 0.0); }
	if (m == M_PFOTE) { return vec4(pfote * (0.85 + 0.3 * f), 0.0); }
	if (m == M_BRAUE) { return vec4(ART == 2 ? hex(0x2a5a9a) : (ART == 4 ? hex(0x1c0606) : hex(0x35185e)), 0.0); }
	vec3 c = mix(dunkel, hell, smoothstep(-0.8, 0.8, q.y + 0.4 * (f - 0.5)));
#if ART == 4
	// glühende Risse
	float ri = abs(fbm(q * 3.1 + 4.0) - 0.5);
	float gl = smoothstep(0.028, 0.004, ri) * smoothstep(0.35, -0.2, q.y);
	if (gl > 0.35) {
		return vec4(mix(vec3(1.0, 0.22, 0.02), vec3(1.0, 0.80, 0.25), gl), 2.0);
	}
#endif
	return vec4(c, 0.0);
}

vec3 kaemmen(vec3 p, float m) {
	if (m == M_BRAUE) {
		return vec3(sign(p.x), 0.3, 0.0);
	}
	return vec3(0.0, -1.0, 0.0);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
