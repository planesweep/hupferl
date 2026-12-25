// Fluggeräte der vier Spielfiguren: ART 30 Wolke (Leo), 31 Flügelschuh (Panti), 32 Babydrache (Pandi). Wuffi nimmt die Flügel.
//   j[0].x = Flügelschlag -1..1, j[0].y = Takt cos
#include "res://tools/studio/sdf.gdshaderinc"

#if ART == 30
vec3 map(vec3 p) {
	float d = ell(p, vec3(0.62, 0.36, 0.42));
	d = smin(d, ell(p - vec3(-0.56, -0.05, 0.02), vec3(0.34, 0.27, 0.32)), 0.10);
	d = smin(d, ell(p - vec3(0.58, -0.04, 0.02), vec3(0.33, 0.26, 0.32)), 0.10);
	d = smin(d, ell(p - vec3(-0.26, 0.16, -0.10), vec3(0.34, 0.30, 0.32)), 0.10);
	d = smin(d, ell(p - vec3(0.28, 0.15, -0.08), vec3(0.36, 0.29, 0.32)), 0.10);
	vec3 r = vec3(d, 1.0, 0.075);
	vec3 s = vec3(abs(p.x), p.y, p.z);
	float au = ell(s - vec3(0.150, 0.020, 0.435), vec3(0.058, 0.085, 0.050));
	r.z *= smoothstep(0.0, 0.16, au);
	return uu(r, vec3(au, 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		float g = smoothstep(0.034, 0.022, length(vec2(abs(p.x) - 0.165, p.y - 0.052)));
		return vec4(mix(hex(0x3a3560), vec3(1.0), g), 0.6);
	}
	vec3 c = mix(hex(0xb9c4ff), hex(0xffffff), smoothstep(-0.32, 0.12, p.y));
	c = mix(c, hex(0xff9fc0), smoothstep(0.110, 0.045, length(vec2(abs(p.x) - 0.300, p.y + 0.075))) * step(0.0, p.z) * 0.8);
	float la = smoothstep(0.030, 0.014, abs(length(vec2(p.x, p.y + 0.030)) - 0.085)) * step(p.y, -0.055) * step(0.0, p.z);
	return vec4(mix(c, hex(0x3a3560), la), 0.0);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -0.3, 0.0);
}
#endif

#if ART == 31
vec3 map(vec3 p) {
	float d = ell(p - vec3(0.10, 0.14, 0.0), vec3(0.46, 0.22, 0.24));
	d = smin(d, kapsel(p, vec3(-0.16, 0.16, 0.0), vec3(-0.18, 0.44, 0.0), 0.225, 0.205), 0.10);
	vec3 r = vec3(d, 1.0, 0.0);
	r = uu(r, vec3(ring(p - vec3(-0.18, 0.50, 0.0), 0.175, 0.075), 2.0, 0.0));
	r = uu(r, vec3(rbox(p - vec3(0.06, -0.055, 0.0), vec3(0.52, 0.085, 0.265), 0.080), 2.0, 0.0));
	r = uu(r, vec3(ell(p - vec3(0.42, 0.09, 0.0), vec3(0.17, 0.155, 0.225)), 2.0, 0.0));
	// Schnürsenkel
	for (int i = 0; i < 2; i++) {
		float x = 0.06 + 0.13 * float(i);
		r = uu(r, vec3(kapsel(p, vec3(x, 0.345 - 0.045 * float(i), -0.10), vec3(x + 0.03, 0.345 - 0.045 * float(i), 0.10), 0.032, 0.032), 2.0, 0.0));
	}
	// Flügelchen an der Ferse, schlägt mit
	float hub = j[0].x * 0.45;
	for (int i = 0; i < 4; i++) {
		float t = float(i) / 3.0;
		float w = mix(1.85, 3.05, t) - hub;
		vec3 a = vec3(-0.22, 0.24, 0.245);
		vec3 b = a + vec3(cos(w), sin(w), 0.10) * mix(0.66, 0.36, t);
		vec3 q = vec3(p.xy, a.z + (p.z - a.z) * 1.6);
		r = uu(r, vec3(kapsel(q, a, b, 0.075, 0.095) * 0.62, 3.0, 0.022));
	}
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) { return vec4(hex(0xfff6ea), 0.35); }
	if (m == 3.0) { return vec4(mix(hex(0xffffff), hex(0xffd65a), smoothstep(0.55, 0.95, length(p.xy - vec2(-0.22, 0.24)))), 0.0); }
	float st = smoothstep(0.05, 0.03, abs(p.x - 0.12 + 0.5 * (p.y - 0.12))) * step(0.12, abs(p.z));
	return vec4(mix(mix(hex(0xe8243c), hex(0xff5a4a), smoothstep(0.0, 0.5, p.y)), hex(0xffd23b), st), 0.45);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(-0.5, 0.5, 0.0);
}
#endif

#if ART == 32
const vec3 AP = vec3(0.165, 0.90, 1.010);
const vec3 AR = vec3(0.125, 0.150, 0.090);

vec3 map(vec3 p) {
	vec3 s = vec3(abs(p.x), p.y, p.z);
	float d = ell(p - vec3(0.0, 0.44, 0.0), vec3(0.42, 0.40, 0.60));
	vec3 r = vec3(d, 1.0, 0.030);
	// Kopf mit dicker Schnauze
	float k = ell(p - vec3(0.0, 0.82, 0.72), vec3(0.38, 0.35, 0.36));
	k = smin(k, ell(p - vec3(0.0, 0.70, 1.00), vec3(0.27, 0.185, 0.24)), 0.12);
	r = su(r, vec3(smin(k, kapsel(p, vec3(0.0, 0.52, 0.36), vec3(0.0, 0.74, 0.62), 0.27, 0.24), 0.12), 1.0, 0.026), 0.12);
	r = su(r, vec3(ell(p - vec3(0.0, 0.32, 0.10), vec3(0.33, 0.33, 0.52)), 2.0, 0.026), 0.04);
	// Beinchen
	for (int i = 0; i < 2; i++) {
		float z = i == 0 ? 0.34 : -0.34;
		float sw = 0.07 * j[0].y * (i == 0 ? 1.0 : -1.0);
		r = su(r, vec3(kapsel(s, vec3(0.24, 0.24, z), vec3(0.29, -0.03, z + 0.06 + sw), 0.150, 0.130), 1.0, 0.024), 0.05);
	}
	// Schwanz mit Blattspitze
	float sch = kapsel(p, vec3(0.0, 0.44, -0.46), vec3(0.05 * j[0].x, 0.50, -0.86), 0.210, 0.130);
	sch = smin(sch, kapsel(p, vec3(0.05 * j[0].x, 0.50, -0.86), vec3(0.12 * j[0].x, 0.78, -1.08), 0.130, 0.075), 0.06);
	r = su(r, vec3(sch, 1.0, 0.026), 0.10);
	vec3 h = p - vec3(0.12 * j[0].x, 0.90, -1.12);
	r = uu(r, vec3(smin(ell(h, vec3(0.055, 0.115, 0.135)), kapsel(h, vec3(0.0, 0.03, -0.02), vec3(0.0, 0.21, -0.07), 0.070, 0.018), 0.06), 3.0, 0.0));
	// Rückenzacken nur hinten, vorn sitzt jemand
	float za = kapsel(p, vec3(0.0, 0.78, -0.42), vec3(0.0, 0.93, -0.50), 0.085, 0.030);
	za = min(za, kapsel(p, vec3(0.0, 0.58, -0.74), vec3(0.0, 0.73, -0.82), 0.070, 0.025));
	za = min(za, kapsel(p, vec3(0.0, 1.13, 0.66), vec3(0.0, 1.30, 0.58), 0.085, 0.030));
	r = uu(r, vec3(za, 3.0, 0.0));
	// Hörnchen und Augen
	r = uu(r, vec3(kapsel(s, vec3(0.20, 1.10, 0.66), vec3(0.27, 1.29, 0.60), 0.065, 0.030), 5.0, 0.0));
	r.z *= smoothstep(0.0, 0.10, ell(s - AP, AR));
	r = uu(r, vec3(ell(s - AP, AR), 4.0, 0.0));
	// Flügel mit runden Lappen
	float hub = 0.35 + 0.85 * j[0].x;
	vec3 q = transpose(dreh(vec3(0.0, 0.0, hub))) * (s - vec3(0.32, 0.72, -0.12));
	float fl = 1e3;
	for (int i = 0; i < 3; i++) {
		float t = float(i);
		fl = smin(fl, ell(q - vec3(0.42 - 0.03 * t, 0.0, 0.10 - 0.20 * t), vec3(0.44 - 0.06 * t, 0.050, 0.155)), 0.05);
	}
	r = uu(r, vec3(fl * 0.8, 3.0, 0.014));
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 5.0) { return vec4(hex(0xfff2cc), 0.4); }
	if (m == 3.0) { return vec4(mix(hex(0xff6a3c), hex(0xffb347), fbm(p * 4.0)), 0.25); }
	if (m == 2.0) { return vec4(mix(hex(0xffe08a), hex(0xfff4c4), step(0.5, fract(p.z * 5.0))), 0.05); }
	if (m == 4.0) {
		vec2 u = (vec2(abs(p.x), p.y) - AP.xy) / AR.xy;
		vec3 c = mix(vec3(1.0), hex(0x2a1840), smoothstep(0.70, 0.62, length(u - vec2(-0.05, -0.05))));
		c = mix(c, vec3(1.0), smoothstep(0.30, 0.22, length(u - vec2(0.12, 0.28))));
		return vec4(c, 0.6);
	}
	vec3 c = mix(hex(0x2fae8e), hex(0x7be0a8), smoothstep(0.0, 1.1, p.y));
	c = mix(c, hex(0xffa0a8), smoothstep(0.110, 0.045, length(vec2(abs(p.x) - 0.290, p.y - 0.730))) * step(0.7, p.z) * 0.8);
	c = mix(c, hex(0x14604e), smoothstep(0.036, 0.022, length(vec2(abs(p.x) - 0.085, p.y - 0.775))) * step(1.08, p.z));
	float la = smoothstep(0.022, 0.010, abs(p.y - 0.640 - 0.9 * p.x * p.x)) * step(abs(p.x), 0.170) * step(1.0, p.z);
	return vec4(mix(c, hex(0x14604e), la), 0.0);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -0.6, -1.0);
}
#endif

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
