// Krake Krakus mit Piratenhut. Fangarme stehen auf y = 0, schaut nach +Z.
//   j[0] Kopf xyz, w Streckung   j[1] Drehung   j[2] Mund auf, Schwindel, Zeit, Lid   j[3] Blick x, y, Phase, Ausschlag
#include "res://tools/studio/sdf.gdshaderinc"

const float M_HAUT = 1.0;
const float M_UNTEN = 2.0;
const float M_AUGE = 3.0;
const float M_MUND = 4.0;
const float M_ZAHN = 5.0;
const float M_HUT = 6.0;
const float M_GOLD = 7.0;
const float M_KNOCHEN = 8.0;
const float M_NAPF = 9.0;
const float M_BRAUE = 10.0;
const vec3 AP = vec3(0.290, -0.020, 0.660);
const vec3 AR = vec3(0.225, 0.245, 0.160);

vec3 im_kopf(vec3 p) {
	vec3 q = transpose(dreh(j[1].xyz)) * (p - j[0].xyz);
	float s = j[0].w;
	return vec3(q.x * sqrt(s), q.y / s, q.z * sqrt(s));
}

vec3 im_hut(vec3 q) {
	return transpose(dreh(vec3(-0.16, 0.0, 0.10))) * (q - vec3(0.0, 0.66, 0.0));
}

vec3 map(vec3 p) {
	vec3 q = im_kopf(p);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	mat3 kr = dreh(j[1].xyz);
	// Kopf wie ein großer Beutel
	float d = ell(q - vec3(0.0, 0.22, -0.06), vec3(0.86, 0.82, 0.80));
	d = smin(d, ell(q - vec3(0.0, -0.32, 0.06), vec3(0.66, 0.44, 0.62)), 0.25);
	d = smin(d, ell(s - vec3(0.40, -0.26, 0.42), vec3(0.24, 0.20, 0.20)), 0.12);
	vec3 r = vec3(d, M_HAUT, 0.0);
	// acht Fangarme als Ketten mit eingerollten Spitzen
	for (int i = 0; i < 8; i++) {
		float w = TAU * (float(i) + 0.5) / 8.0;
		vec3 ri = vec3(sin(w), 0.0, cos(w));
		vec3 quer = vec3(cos(w), 0.0, -sin(w));
		vec3 a = j[0].xyz + kr * (ri * 0.34 + vec3(0.0, -0.52, 0.0));
		float ph = j[3].z + float(i) * 0.9;
		float aus = j[3].w;
		vec3 b = vec3(j[0].x, 0.0, j[0].z) + ri * 0.80 + vec3(0.0, j[0].y - 1.02, 0.0) + quer * 0.10 * aus * sin(ph) + vec3(0.0, 0.10 + 0.06 * sin(ph), 0.0);
		vec3 c = b + ri * 0.36 + quer * 0.20 * aus * sin(ph - 0.9) + vec3(0.0, 0.04 + 0.10 * aus * cos(ph - 0.6), 0.0);
		vec3 e = c + ri * 0.13 + quer * 0.16 * aus * sin(ph - 1.6) + vec3(0.0, 0.24 + 0.06 * sin(ph), 0.0);
		float arm = smin(kapsel(p, a, b, 0.205, 0.165), kapsel(p, b, c, 0.165, 0.110), 0.06);
		arm = smin(arm, kapsel(p, c, e, 0.110, 0.055), 0.05);
		float m = r.x;
		r = su(r, vec3(arm, M_HAUT, 0.0), 0.10);
		// Saugnäpfe an der Unterseite
		for (int k = 0; k < 3; k++) {
			float t = 0.30 + 0.30 * float(k);
			vec3 np = mix(b, c, t) + vec3(0.0, -0.02, 0.0) + ri * 0.02 + quer * 0.10 * (mod(float(k + i), 2.0) * 2.0 - 1.0) + vec3(0.0, 0.055, 0.0);
			r = uu(r, vec3(length(p - np) - 0.048, M_NAPF, 0.0));
		}
	}
	// Mund
	float auf = j[2].x;
	vec3 mp = q - vec3(0.0, -0.44, 0.62);
	float mund = ell(mp - vec3(0.0, -0.05 * auf + 0.25 * mp.x * mp.x, 0.0), vec3(0.26, 0.030 + 0.13 * auf, 0.25));
	if (-mund > r.x - 0.005) {
		r = vec3(max(r.x, -mund), M_MUND, 0.0);
	}
	vec3 zq = vec3(abs(mp.x) - 0.115, mp.y - 0.012, mp.z);
	r = uu(r, vec3(rbox(zq, vec3(0.052, 0.062, 0.030), 0.018) + step(0.16, -mp.z) , M_ZAHN, 0.0));
	// Augen und Brauen
	float auge = ell(s - AP, AR);
	r = uu(r, vec3(auge, M_AUGE, 0.0));
	float schw = j[2].y;
	float bi = mix(0.20, 0.36, schw);
	float bo = mix(0.38, 0.28, schw);
	float br = kapsel(s, AP + vec3(-0.19, bi, 0.13), AP + vec3(0.19, bo, -0.03), 0.070, 0.050);
	r = uu(r, vec3(br, M_BRAUE, 0.0));
	// Piratenhut
	vec3 h = im_hut(q);
	float krempe = h.y - 0.02 - 0.36 * pow(abs(h.z) / 0.75, 2.0) * step(0.0, 1.0) - 0.05 * cos(h.x * 3.0);
	float hut = max(abs(krempe) - 0.030, length(h.xz * vec2(0.80, 1.05)) - 0.80);
	float kuppe = max(ell(h - vec3(0.0, 0.06, 0.0), vec3(0.66, 0.50, 0.56)), -h.y - 0.05);
	hut = smin(hut * 0.72, kuppe, 0.07);
	r = uu(r, vec3(hut - 0.012, M_HUT, 0.0));
	float bord = max(abs(krempe) - 0.045, abs(length(h.xz * vec2(0.80, 1.05)) - 0.80) - 0.028);
	r = uu(r, vec3(bord * 0.70, M_GOLD, 0.0));
	// lustiger Totenkopf vorn
	vec3 t = transpose(dreh(vec3(-0.75, 0.0, 0.0))) * (h - vec3(0.0, 0.215, 0.705));
	float kn = ell(t, vec3(0.145, 0.125, 0.070));
	kn = smin(kn, ell(t - vec3(0.0, -0.11, 0.015), vec3(0.085, 0.055, 0.055)), 0.03);
	vec3 ta = vec3(abs(t.x), t.y, t.z);
	kn = max(kn, -(length(ta - vec3(0.058, 0.005, 0.065)) - 0.042));
	kn = min(kn, kapsel(ta, vec3(0.10, -0.12, -0.01), vec3(0.25, 0.13, -0.05), 0.026, 0.026));
	kn = min(kn, length(ta - vec3(0.265, 0.14, -0.055)) - 0.042);
	r = uu(r, vec3(kn, M_KNOCHEN, 0.0));
	return r;
}

vec4 auge(vec3 p) {
	vec3 q = im_kopf(p);
	float seite = sign(q.x);
	vec2 u = (vec2(abs(q.x), q.y) - AP.xy) / AR.xy;
	u.x *= seite;
	vec2 iu = u - j[3].xy;
	float ri = length(iu);
	vec3 weiss = hex(0xfff0a0);
	if (j[2].y > 0.5) {
		float w = atan(iu.y, iu.x);
		float sp = abs(fract(ri * 2.4 - w / TAU * seite + j[2].z) - 0.5);
		return vec4(mix(hex(0x3a1030), weiss, clamp(smoothstep(0.13, 0.24, sp) + step(0.90, ri), 0.0, 1.0)), 0.4);
	}
	float oben = 0.62 + 0.40 * u.x * seite - 1.4 * j[2].w;
	if (u.y > oben) {
		return vec4(hex(0x8a2a78), 0.45);
	}
	vec3 c = mix(hex(0xffc62e), hex(0xfff3a0), smoothstep(0.7, -0.7, u.y));
	// liegende Krakenpupille
	float pu = pow(pow(abs(iu.x) * 0.85, 3.0) + pow(abs(iu.y) * 1.45, 3.0), 1.0 / 3.0);
	c = mix(c, hex(0x2a0820), smoothstep(0.40, 0.34, pu));
	c = mix(c, vec3(1.0), smoothstep(0.17, 0.12, length(iu - vec2(-0.20, 0.20))));
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.42, oben - u.y));
	return vec4(c, 0.62);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = im_kopf(p);
	float f = fbm(q * 3.5);
	if (m == M_AUGE) { return auge(p); }
	if (m == M_MUND) { return vec4(hex(0x4a0c2a), 0.2); }
	if (m == M_ZAHN) { return vec4(hex(0xfff6e0), 0.5); }
	if (m == M_GOLD) { return vec4(hex(0xffc22e), 0.70); }
	if (m == M_KNOCHEN) { return vec4(hex(0xfff8ea), 0.25); }
	if (m == M_NAPF) { return vec4(hex(0xffc0dc), 0.45); }
	if (m == M_BRAUE) { return vec4(hex(0x5a1450), 0.35); }
	if (m == M_HUT) {
		return vec4(mix(hex(0x1c1a30), hex(0x35305a), f), 0.12);
	}
	// glänzende Krakenhaut mit Punkten
	vec3 c = mix(hex(0x9a2486), hex(0xf060a8), smoothstep(-0.9, 0.9, q.y + 0.3 * (f - 0.5)));
	vec3 z = floor(q * 3.2);
	vec3 zp = (fract(q * 3.2) - 0.5) - 0.25 * (vec3(hash31(z), hash31(z + 7.0), hash31(z + 13.0)) - 0.5);
	float pk = smoothstep(0.30, 0.22, length(zp)) * step(0.45, hash31(z + 3.0)) * smoothstep(0.0, 0.35, q.y + 0.1);
	c = mix(c, hex(0xffa6d2), pk * 0.75);
	float ba = smoothstep(0.17, 0.04, length(vec2(abs(q.x) - 0.52, q.y + 0.27))) * step(0.0, q.z);
	c = mix(c, hex(0xff7a8a), ba * 0.6);
	return vec4(c, 0.42);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
