// Kanone (ART 0) und Feuerspeier aus Stein (ART 1). Boden bei y = 0, das Rohr zeigt nach vorne (+z).
//   3.z = Glut   10: Rückstoß, Aufblähen, Lunte (0..1), Mündungsfeuer
#if ART == 1
#define GLUTAUGE
#endif
#include "res://tools/studio/gegner_basis.gdshaderinc"

#if ART == 0
const vec3 AUGE_POS = vec3(0.165, 0.300, 0.150);
const vec3 AUGE_R = vec3(0.158, 0.185, 0.120);
#define LID 0x3c4270
#define IRIS_D 0x7a2a00
#define IRIS_H 0xffa02a
#else
const vec3 AUGE_POS = vec3(0.225, 0.155, 0.225);
const vec3 AUGE_R = vec3(0.130, 0.140, 0.110);
#define LID 0x8a8aa0
#define IRIS_D 0x7a2a00
#define IRIS_H 0xffa02a
#endif
#define IRIS_GR 0.58
#define PUPILLE 0.34

#if ART == 0
vec3 koerper(vec3 p) {
	// Rohr: eigener Raum, etwas nach oben gerichtet
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.yz);
	float beule = (k.z + 0.20 - 0.75 * j[10].z) * 2.6;
	float dick = 1.0 + 0.16 * j[10].y * exp(-beule * beule);
	float ra = length(k.xy) / dick;
	float rohr = max(ra - mix(0.360, 0.255, smoothstep(-0.35, 0.70, k.z)), abs(k.z - 0.16) - 0.56);
	rohr = smin(rohr, ell(k - vec3(0.0, 0.0, -0.36), vec3(0.350, 0.350, 0.250)), 0.06);
	rohr = smin(rohr, length(k - vec3(0.0, 0.0, -0.66)) - 0.085, 0.05);
	// Mündung: dicker Ring wie Lippen, dahinter das dunkle Rohr
	float mu = length(vec2(ra - 0.262, (k.z - 0.72) * 0.75)) - 0.082;
	float loch = max(ra - 0.200, 0.42 - k.z);
	rohr = smax(rohr, -loch, 0.02);
	vec3 r = vec3(rohr * 0.9, M_FELL, 0.0);
	if (loch < 0.03) {
		r.y = M_MUND;
	}
	r = uu(r, vec3(mu * 0.9, M_A, 0.0));
	// Messingbänder
	float band = length(vec2(max(abs(ra - 0.335) - 0.022, 0.0), max(abs(k.z + 0.04) - 0.045, 0.0))) - 0.014;
	band = min(band, length(vec2(max(abs(ra - 0.280) - 0.020, 0.0), max(abs(k.z - 0.50) - 0.030, 0.0))) - 0.012);
	r = uu(r, vec3(band * 0.9, M_A, 0.0));
	// Zähnchen am unteren Rand der Mündung
	r = uu(r, vec3(kapsel(s, vec3(0.085, -0.185, 0.690), vec3(0.080, -0.095, 0.695), 0.036, 0.014), M_ZAHN, 0.0));
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.125, 0.042, j[3].x), M_B, 0.0));
	}
	// Lunte
	vec3 l0 = vec3(0.0, 0.30, -0.44);
	vec3 l1 = vec3(0.03, 0.46, -0.52);
	vec3 l2 = vec3(0.0, 0.56, -0.64);
	float lu = min(kapsel(k, l0, l1, 0.030, 0.026), kapsel(k, l1, l2, 0.026, 0.022)) + 0.006 * sin(k.y * 90.0);
	r = uu(r, vec3(lu * 0.8, M_C, 0.0));
	if (j[10].z > 0.02) {
		// Funkenstern
		vec3 q = k - l2;
		float fu = length(q) - 0.050 - 0.025 * j[10].z;
		for (int i = 0; i < 7; i++) {
			float w = float(i) / 7.0 * TAU + j[3].w;
			vec3 ri = normalize(vec3(0.6 * sin(w * 2.0), sin(w), cos(w)));
			fu = min(fu, kapsel(q, vec3(0.0), ri * (0.12 + 0.05 * sin(w * 3.0 + j[3].w)) * (0.7 + 0.5 * j[10].z), 0.034, 0.006));
		}
		r = uu(r, vec3(fu, M_FLAMME, 0.0));
	}
	if (j[10].w > 0.02) {
		float w = j[10].w;
		vec3 q = k - vec3(0.0, 0.0, 0.80);
		float ms = flamme(k, vec3(0.0, 0.0, 0.66), vec3(0.0, 0.0, 1.0), 0.62 * w, 0.15 * w, j[3].w);
		for (int i = 0; i < 5; i++) {
			float a = float(i) / 5.0 * TAU + 0.3;
			ms = min(ms, kapsel(q, vec3(0.0), vec3(sin(a) * 0.30, cos(a) * 0.30, 0.13) * w, 0.07 * w, 0.012));
		}
		r = uu(r, vec3(ms, M_FLAMME, 0.0));
	}
	// Lafette: zwei Holzwangen und Achse
	vec3 sp = vec3(abs(p.x), p.yz);
	vec3 wq = sp - vec3(0.350, 0.400, -0.06);
	float wa = rbox(wq, vec3(0.055, 0.215 - 0.16 * smoothstep(-0.10, -0.50, wq.z), 0.44), 0.05);
	wa -= 0.006 * sin(p.y * 40.0 + 3.0 * rausch(p * vec3(3.0, 3.0, 5.0)));
	r = uu(r, vec3(wa * 0.8, M_D, 0.0));
	// Räder mit Speichen und Eisenreif
	for (int i = 0; i < 2; i++) {
		float z0 = i == 0 ? 0.185 : -0.340;
		float gr = i == 0 ? 0.255 : 0.200;
		vec3 q = sp - vec3(0.470, gr, z0);
		float rr = length(q.yz);
		float reif = length(vec2(max(abs(q.x) - 0.035, 0.0), max(abs(rr - gr + 0.045) - 0.022, 0.0))) - 0.022;
		r = uu(r, vec3(reif, M_E, 0.0));
		float seg = TAU / 6.0;
		float ws = abs(mod(atan(q.y, q.z) + seg * 0.5, seg) - seg * 0.5);
		vec2 sq = rr * vec2(cos(ws), sin(ws));
		float spk = max(length(vec2(q.x, sq.y)) - 0.030, sq.x - gr + 0.05);
		spk = min(spk, ell(q, vec3(0.075, 0.080, 0.080)));
		r = uu(r, vec3(spk, M_D, 0.0));
		r = uu(r, vec3(length(q - vec3(0.060, 0.0, 0.0)) - 0.045, M_A, 0.0));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 6.0);
	if (m == M_FLAMME) {
		return flammenfarbe(p, n, 0.0);
	}
	if (m == M_A) {
		return vec4(mix(hex(0xc88a20), hex(0xffd860), fleck), 0.70);
	}
	if (m == M_B) {
		return vec4(hex(0x24263e), 0.35);
	}
	if (m == M_C) {
		return vec4(mix(hex(0xb8905a), hex(0xf0d8a0), step(0.0, sin(k.y * 90.0 + k.x * 60.0))), 0.0);
	}
	if (m == M_D) {
		float mas = rausch(p * vec3(4.0, 26.0, 4.0));
		return vec4(mix(hex(0x8a4a20), hex(0xcf8a48), mas * 0.7 + fleck * 0.3), 0.22);
	}
	if (m == M_E) {
		return vec4(mix(hex(0x34365a), hex(0x5a5e88), fleck), 0.55);
	}
	vec3 c = mix(hex(0x1c2044), hex(0x424a86), smoothstep(-0.30, 0.35, k.y) * 0.8 + fleck * 0.25);
	// feine Hammerschlag-Struktur
	c *= 0.92 + 0.16 * rausch(p * 22.0);
	float ba = smoothstep(0.10, 0.03, length(vec2(k.y - 0.095, k.z - 0.235)));
	c = mix(c, hex(0xff7a7a), ba * 0.55);
	return vec4(c, 0.58);
}
#else
float risse(vec3 p) {
	return 0.020 * (fbm(p * 5.0) - 0.5) + 0.010 * (rausch(p * 24.0) - 0.5);
}

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.yz);
	// Sockel aus zwei Steinplatten
	float so = rbox(p - vec3(0.0, 0.115, -0.02), vec3(0.56, 0.115, 0.52), 0.05);
	so = min(so, rbox(p - vec3(0.0, 0.300, -0.02), vec3(0.45, 0.085, 0.42), 0.04));
	vec3 r = vec3(so + risse(p), M_A, 0.0);
	// Drachenkopf mit langer Schnauze
	float kopf = ell(k, vec3(0.420, 0.390, 0.430));
	kopf = smin(kopf, rbox(k - vec3(0.0, -0.045, 0.420), vec3(0.265, 0.160, 0.320), 0.13), 0.10);
	kopf = smin(kopf, ell(k - vec3(0.0, -0.28, 0.02), vec3(0.36, 0.22, 0.36)), 0.10);
	kopf = smin(kopf, length(s - vec3(0.125, 0.115, 0.645)) - 0.085, 0.05);
	kopf = smax(kopf, -(length(s - vec3(0.135, 0.125, 0.725)) - 0.036), 0.02);
	// Unterkiefer
	float auf = j[2].y;
	float kiefer = rbox(k - vec3(0.0, -0.235 - 0.10 * auf, 0.330), vec3(0.225, 0.075, 0.300), 0.07);
	kopf = smin(kopf, kiefer, 0.04);
	kopf += risse(p);
	r = uu(r, vec3(kopf, M_FELL, 0.0));
	vec3 m = k - vec3(0.0, -0.165 - 0.04 * auf, 0.56);
	float loch = rbox(m, vec3(0.200, 0.035 + 0.065 * auf, 0.30), 0.035);
	r = schneiden(r, loch);
	if (loch < 0.15) {
		// Glut im Rachen
		r = uu(r, vec3(rbox(m - vec3(0.0, 0.0, -0.13), vec3(0.185, 0.020 + 0.060 * auf, 0.14), 0.02), M_FLAMME, 0.0));
		float z = kapsel(s, vec3(0.170, -0.120, 0.700), vec3(0.170, -0.215, 0.710), 0.045, 0.014);
		z = min(z, kapsel(s, vec3(0.065, -0.125, 0.725), vec3(0.065, -0.190, 0.730), 0.036, 0.014));
		r = uu(r, vec3(z, M_ZAHN, 0.0));
	}
	if (j[10].w > 0.02) {
		r = uu(r, vec3(flamme(k, vec3(0.0, -0.17, 0.66), vec3(0.0, 0.0, 1.0), 0.80 * j[10].w, 0.15 * j[10].w, j[3].w), M_FLAMME, 0.0));
	}
	// Hörner, Zacken, schwere Brauen
	float ho = kapsel(s, vec3(0.255, 0.245, -0.08), vec3(0.385, 0.470, -0.200), 0.110, 0.070);
	ho = smin(ho, kapsel(s, vec3(0.385, 0.470, -0.200), vec3(0.380, 0.640, -0.160), 0.070, 0.028), 0.05);
	r = uu(r, vec3(ho + 0.4 * risse(p) + 0.008 * sin(k.y * 44.0), M_HORN, 0.0));
	float za = kapsel(k, vec3(0.0, 0.34, 0.10), vec3(0.0, 0.50, 0.02), 0.085, 0.035);
	za = min(za, kapsel(k, vec3(0.0, 0.32, -0.16), vec3(0.0, 0.46, -0.28), 0.085, 0.035));
	za = min(za, kapsel(s, vec3(0.37, -0.06, -0.04), vec3(0.54, 0.01, -0.16), 0.090, 0.035));
	r = uu(r, vec3(za + risse(p), M_B, 0.0));
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.145, 0.062, j[3].x) + 0.5 * risse(p), M_B, 0.0));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 5.0);
	if (m == M_FLAMME) {
		return flammenfarbe(p, n, 0.35 - 0.35 * j[3].z);
	}
	if (m == M_HORN) {
		return vec4(mix(hex(0xc8b490), hex(0xf4e6c8), fleck), 0.22);
	}
	vec3 c = mix(hex(0x6a688a), hex(0xa6a4c0), smoothstep(0.25, 0.75, fleck));
	if (m == M_A) {
		c = mix(hex(0x555272), hex(0x8c88aa), smoothstep(0.25, 0.75, fleck));
	}
	if (m == M_B) {
		c = mix(hex(0x4c4868), hex(0x7a7698), fleck);
	}
	// dunkle Risse und Moos auf den Oberseiten
	float ri = smoothstep(0.035, 0.0, abs(rausch(p * 4.3 + 9.0) - 0.5)) * smoothstep(0.45, 0.6, rausch(p * 1.7));
	c *= 1.0 - 0.55 * ri;
	float mo = smoothstep(0.35, 0.75, n.y + 0.9 * (fleck - 0.5)) * smoothstep(0.42, 0.56, rausch(p * 3.1 + 5.0));
	c = mix(c, hex(0x6aa85a), mo * 0.45);
	// warmer Schein ums Maul
	float sch = smoothstep(0.42, 0.05, length(k - vec3(0.0, -0.17, 0.72)));
	c = mix(c, hex(0xff8a3a), sch * (0.25 + 0.55 * j[3].z));
	return vec4(c, 0.06);
}
#endif

#include "res://tools/studio/gegner_ende.gdshaderinc"
