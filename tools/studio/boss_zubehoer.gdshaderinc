// Zubehör der Spielfiguren: ART 20 Flügel (Wurzel im Ursprung, zeigt nach links oben), 21 Blasenstab, 22 Kleinkind-Stern,
// 23 Kartenknopf (hellgrau, wird im Spiel eingefärbt), 24 Rand dazu, 25 Herz, 26 Münze, 27 Pupskissen, 28 Pupsbohne.
#include "res://tools/studio/sdf.gdshaderinc"

#if ART == 20
vec3 map(vec3 p) {
	vec3 r = vec3(1e3, 1.0, 0.0);
	// lange Schwungfedern hinten, kurze Deckfedern davor
	for (int i = 0; i < 6; i++) {
		float t = float(i) / 5.0;
		float w = mix(2.05, 3.75, t);
		vec3 a = vec3(-0.10 - 0.10 * t, 0.10 - 0.16 * t, 0.0);
		vec3 b = a + vec3(cos(w), sin(w), 0.0) * mix(1.15, 0.62, t);
		vec3 q = vec3(p.xy, (p.z + 0.06 + 0.02 * float(i)) * 1.9);
		r = uu(r, vec3(kapsel(q, a, b, 0.120, 0.150) * 0.55, 1.0, 0.030));
	}
	for (int i = 0; i < 5; i++) {
		float t = float(i) / 4.0;
		float w = mix(2.15, 3.65, t);
		vec3 a = vec3(-0.08, 0.06 - 0.10 * t, 0.07);
		vec3 b = a + vec3(cos(w), sin(w), 0.0) * mix(0.66, 0.36, t);
		vec3 q = vec3(p.xy, a.z + (p.z - a.z) * 1.6);
		r = uu(r, vec3(kapsel(q, a, b, 0.110, 0.130) * 0.62, 2.0, 0.030));
	}
	r = su(r, vec3(ell(p - vec3(-0.10, 0.04, 0.10), vec3(0.20, 0.19, 0.13)), 2.0, 0.040), 0.06);
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	float l = length(p.xy);
	vec3 c = m < 1.5 ? mix(hex(0xffffff), hex(0x8fc4ff), smoothstep(0.55, 1.30, l)) : mix(hex(0xfff6e6), hex(0xffffff), smoothstep(0.1, 0.6, l));
	return vec4(c * (0.92 + 0.12 * fbm(p * 7.0)), 0.0);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(normalize(p.xy + vec2(0.0, 0.001)), 0.0);
}
#endif

#if ART == 21
vec3 map(vec3 p) {
	vec3 o = vec3(0.0, 1.10, 0.0);
	vec3 r = vec3(kapsel(p, vec3(0.0, -0.10, 0.0), vec3(0.0, 0.78, 0.0), 0.062, 0.050), 1.0, 0.0);
	r = uu(r, vec3(length(p - vec3(0.0, -0.14, 0.0)) - 0.095, 2.0, 0.0));
	r = uu(r, vec3(ring(vec3(p.x - o.x, p.z - o.z, p.y - o.y), 0.300, 0.062), 2.0, 0.0));
	// kleine Schleife am Hals
	vec3 s = vec3(abs(p.x), p.y - 0.74, p.z - 0.05);
	r = uu(r, vec3(ell(transpose(dreh(vec3(0.0, 0.0, 0.35))) * (s - vec3(0.135, 0.01, 0.0)), vec3(0.120, 0.075, 0.055)), 3.0, 0.0));
	r = uu(r, vec3(length(s) - 0.060, 3.0, 0.0));
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 1.0) {
		// Zuckerstange
		float st = step(0.5, fract(p.y * 3.4 + atan(p.z, p.x) / TAU));
		return vec4(mix(hex(0xffffff), hex(0x4ab4ff), st), 0.55);
	}
	return vec4(m == 2.0 ? hex(0xffc42e) : hex(0xff5a8c), m == 2.0 ? 0.75 : 0.3);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

#if ART == 22
float stern(vec2 p, float r, float rf) {
	vec2 k1 = vec2(0.809016994375, -0.587785252292);
	vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

vec3 map(vec3 p) {
	float d2 = stern(p.xy, 0.70, 0.52);
	// Kissen: in der Mitte dick, zu den Zacken dünn
	float dick = 0.10 + 0.24 * smoothstep(0.80, 0.0, length(p.xy));
	float d = length(vec2(max(d2 + 0.06, 0.0), p.z * 0.17 / dick)) - 0.17;
	vec3 r = vec3(d * 0.62, 1.0, 0.0);
	vec3 s = vec3(abs(p.x), p.y, p.z);
	r = uu(r, vec3(ell(s - vec3(0.150, 0.050, 0.335), vec3(0.060, 0.090, 0.050)), 2.0, 0.0));
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		float g = smoothstep(0.034, 0.024, length(vec2(abs(p.x) - 0.165, p.y - 0.082)));
		return vec4(mix(hex(0x3a2010), vec3(1.0), g), 0.6);
	}
	vec3 c = mix(hex(0xffa81a), hex(0xffe45a), smoothstep(-0.6, 0.6, p.y));
	float ba = smoothstep(0.110, 0.050, length(vec2(abs(p.x) - 0.290, p.y + 0.070)));
	c = mix(c, hex(0xff7a5a), ba * 0.75);
	float la = smoothstep(0.024, 0.012, abs(length(vec2(p.x, p.y + 0.020)) - 0.105)) * step(p.y, -0.055);
	c = mix(c, hex(0x5a2a10), la * step(0.0, p.z));
	return vec4(c, 0.55);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

#if ART == 23
vec3 map(vec3 p) {
	return vec3(ell(p, vec3(0.80, 0.80, 0.36)), 1.0, 0.030);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	return vec4(hex(0xf2f2f2) * (0.90 + 0.16 * fbm(p * 8.0)), 0.0);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

#if ART == 24
vec3 map(vec3 p) {
	return vec3(ring(vec3(p.x, p.z, p.y), 0.800, 0.105), 1.0, 0.0);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	// Naht: kleine Stiche rundherum
	float w = fract(atan(p.y, p.x) / TAU * 28.0);
	return vec4(mix(hex(0xffffff), hex(0xd8d2ee), smoothstep(0.38, 0.46, abs(w - 0.5))), 0.5);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

#if ART == 25
float herz(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return length(p - vec2(0.25, 0.75)) - 0.353553;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

vec3 map(vec3 p) {
	float d2 = herz((p.xy + vec2(0.0, 0.70)) / 1.22) * 1.22;
	// Kissen: in der Mitte dick, zum Rand dünn
	float dick = 0.12 + 0.26 * smoothstep(0.75, 0.0, length(p.xy - vec2(0.0, 0.08)));
	float d = length(vec2(max(d2 + 0.13, 0.0), p.z * 0.20 / dick)) - 0.20;
	vec3 r = vec3(d * 0.60, 1.0, 0.0);
	vec3 s = vec3(abs(p.x), p.y, p.z);
	return uu(r, vec3(ell(s - vec3(0.170, 0.120, 0.360), vec3(0.055, 0.082, 0.050)), 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		float g = smoothstep(0.030, 0.020, length(vec2(abs(p.x) - 0.184, p.y - 0.148)));
		return vec4(mix(hex(0x4a0a20), vec3(1.0), g), 0.6);
	}
	vec3 c = mix(hex(0xe01c48), hex(0xff6a86), smoothstep(-0.6, 0.6, p.y));
	c = mix(c, hex(0xffb0b8), smoothstep(0.100, 0.045, length(vec2(abs(p.x) - 0.320, p.y - 0.010))) * 0.7);
	float la = smoothstep(0.024, 0.012, abs(length(vec2(p.x, p.y - 0.050)) - 0.105)) * step(p.y, 0.010);
	return vec4(mix(c, hex(0x5a0a20), la * step(0.0, p.z)), 0.65);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

#if ART == 26
float zacke(vec2 p) {
	float w = mod(atan(p.x, p.y) + TAU / 10.0, TAU / 5.0) - TAU / 10.0;
	vec2 q = length(p) * vec2(abs(sin(w)), cos(w));
	vec2 a = vec2(0.0, 0.430);
	vec2 b = 0.200 * vec2(sin(TAU / 10.0), cos(TAU / 10.0));
	vec2 e = b - a;
	vec2 n = normalize(vec2(-e.y, e.x));
	return dot(q - a, n) * sign(dot(vec2(1.0), n));
}

vec3 map(vec3 p) {
	float r2 = length(p.xy);
	float d = length(max(vec2(r2 - 0.70, abs(p.z) - 0.05), vec2(0.0))) - 0.08;
	d = min(d, ring(vec3(p.x, p.z - 0.10, p.y), 0.690, 0.085));
	float s = max(zacke(p.xy), abs(p.z) - 0.150) - 0.030;
	d = smin(d, s * 0.8, 0.03);
	return vec3(d, s * 0.8 < d + 0.012 ? 2.0 : 1.0, 0.0);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	return vec4(m == 2.0 ? hex(0xfff0a0) : mix(hex(0xf0980c), hex(0xffd23a), smoothstep(-0.7, 0.7, p.y)), 0.85);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

#if ART == 27
vec3 map(vec3 p) {
	// dickes Gummikissen mit Naht und Tülle, dazu ein verschmitztes Gesicht
	vec3 k = p - vec3(-0.08, 0.36, 0.0);
	float d = ell(k, vec3(0.86, 0.36, 0.62));
	d = smin(d, ell(k - vec3(0.0, -0.08, 0.0), vec3(0.80, 0.28, 0.58)), 0.10);
	vec3 r = vec3(d, 1.0, 0.0);
	r = uu(r, vec3(ring(vec3(k.x, k.y + 0.02, k.z * 1.38), 0.850, 0.052) * 0.70, 2.0, 0.0));
	float t = kapsel(p, vec3(0.70, 0.38, 0.0), vec3(1.00, 0.52, 0.0), 0.120, 0.095);
	t = smin(t, ell(dreh(vec3(0.0, 0.0, -0.44)) * (p - vec3(1.06, 0.55, 0.0)), vec3(0.075, 0.185, 0.185)), 0.05);
	r = uu(r, vec3(t, 2.0, 0.0));
	vec3 s = vec3(abs(k.x), k.y, k.z);
	r = uu(r, vec3(ell(s - vec3(0.180, 0.075, 0.590), vec3(0.070, 0.098, 0.050)), 3.0, 0.0));
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 k = p - vec3(-0.08, 0.36, 0.0);
	if (m == 3.0) {
		float g = smoothstep(0.036, 0.024, length(vec2(abs(k.x) - 0.198, k.y - 0.112)));
		return vec4(mix(hex(0x3a0a28), vec3(1.0), g), 0.6);
	}
	if (m == 2.0) {
		return vec4(hex(0xd83a78), 0.55);
	}
	vec3 c = mix(hex(0xf0508e), hex(0xff9ac0), smoothstep(-0.25, 0.35, k.y));
	c = mix(c, hex(0xffd0dc), smoothstep(0.120, 0.050, length(vec2(abs(k.x) - 0.360, k.y + 0.020))) * 0.7);
	float la = smoothstep(0.024, 0.012, abs(length(vec2(k.x, k.y - 0.030)) - 0.105)) * step(k.y, 0.000);
	return vec4(mix(c, hex(0x5a0a30), la * step(0.0, k.z)), 0.60);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

#if ART == 28
vec3 map(vec3 p) {
	// Bohne mit dicken Backen: zwei Bäuche und eine Kuhle an der Seite
	vec3 q = transpose(dreh(vec3(0.0, 0.0, -0.30))) * p;
	float d = smin(ell(q - vec3(0.06, 0.30, 0.0), vec3(0.46, 0.44, 0.40)), ell(q - vec3(0.06, -0.30, 0.0), vec3(0.50, 0.46, 0.42)), 0.30);
	d = smax(d, -(length((q - vec3(-0.62, 0.02, 0.0)) * vec3(1.0, 1.0, 0.7)) - 0.32), 0.18);
	vec3 r = vec3(d * 0.85, 1.0, 0.0);
	vec3 s = vec3(abs(q.x - 0.10), q.y, q.z);
	r = uu(r, vec3(ell(s - vec3(0.155, 0.22, 0.385), vec3(0.062, 0.092, 0.050)), 2.0, 0.0));
	// Stängel mit Blatt
	r = uu(r, vec3(kapsel(q, vec3(0.06, 0.70, 0.0), vec3(0.16, 0.86, 0.0), 0.045, 0.030), 3.0, 0.0));
	r = uu(r, vec3(ell(transpose(dreh(vec3(0.0, 0.3, 0.6))) * (q - vec3(0.34, 0.86, 0.02)), vec3(0.20, 0.090, 0.045)), 3.0, 0.0));
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = transpose(dreh(vec3(0.0, 0.0, -0.30))) * p;
	if (m == 2.0) {
		float g = smoothstep(0.032, 0.022, length(vec2(abs(q.x - 0.10) - 0.170, q.y - 0.252)));
		return vec4(mix(hex(0x2a100a), vec3(1.0), g), 0.6);
	}
	if (m == 3.0) {
		return vec4(mix(hex(0x3f9a3a), hex(0x8ed85a), smoothstep(0.75, 0.95, q.y)), 0.35);
	}
	vec3 c = mix(hex(0x4f8a24), hex(0xb4e04a), smoothstep(-0.7, 0.7, q.y));
	c *= 0.92 + 0.14 * fbm(p * 5.0);
	c = mix(c, hex(0xffa080), smoothstep(0.120, 0.050, length(vec2(abs(q.x - 0.10) - 0.300, q.y - 0.090))) * 0.7);
	float la = smoothstep(0.024, 0.012, abs(length(vec2(q.x - 0.10, q.y - 0.150)) - 0.100)) * step(q.y, 0.115);
	return vec4(mix(c, hex(0x24400a), la * step(0.0, q.z)), 0.62);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}
#endif

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
