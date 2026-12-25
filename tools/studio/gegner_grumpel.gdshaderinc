// Grumpel (ART 0) und Stachel-Grumpel (ART 1): runder Zottel mit dicken Füßen, frechem Grinsen und kurzen Armen
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.172, 0.135, 0.445);
const vec3 AUGE_R = vec3(0.168, 0.190, 0.125);
const vec3 LEIB = vec3(0.575, 0.480, 0.520);
#if ART == 0
#define LID 0x8a5cd6
#define IRIS_D 0x7a3a00
#define IRIS_H 0xffc02a
const float FELL = 0.062;
#else
#define LID 0xe8683a
#define IRIS_D 0x7a1408
#define IRIS_H 0xffb52a
const float FELL = 0.030;
#endif
#define IRIS_GR 0.56
#define PUPILLE 0.30

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float leib = ell(k, LEIB);
	// unten breiter, Pausbacken
	leib = smin(leib, ell(k - vec3(0.0, -0.16, 0.0), vec3(0.60, 0.33, 0.53)), 0.16);
	leib = smin(leib, ell(s - vec3(0.32, -0.10, 0.26), vec3(0.21, 0.17, 0.19)), 0.14);
	vec3 r = vec3(leib, M_FELL, FELL);

#if ART == 0
	// Haarschopf und zwei weiche Hörnchen
	float schopf = kapsel(k, vec3(0.0, 0.44, 0.10), vec3(0.03, 0.70, 0.02), 0.105, 0.030);
	schopf = smin(schopf, kapsel(k, vec3(-0.08, 0.43, 0.10), vec3(-0.17, 0.63, 0.05), 0.090, 0.028), 0.05);
	schopf = smin(schopf, kapsel(k, vec3(0.09, 0.43, 0.10), vec3(0.20, 0.61, 0.08), 0.085, 0.028), 0.05);
	r = su(r, vec3(schopf, M_A, 0.055), 0.05);
	vec3 hq = s - vec3(0.36, 0.34, -0.02);
	float horn = kapsel(hq, vec3(0.0, -0.03, 0.0), vec3(0.075, 0.13, 0.0), 0.115, 0.078);
	r = uu(r, vec3(horn, M_HORN, 0.0));
#else
	// Stachelkleid: große Stacheln ringsum, vorne frei fürs Gesicht
	float st = 1e3;
	for (int i = 0; i < 21; i++) {
		float reihe = i < 7 ? 0.0 : (i < 14 ? 1.0 : 2.0);
		float nr = float(i) - reihe * 7.0;
		float w = (nr - 3.0) / 3.0;                          // -1..1 von rechts nach links
		float hoehe = 1.0 - 0.93 * abs(w);
		vec3 ri = vec3(w * 1.05, 0.10 + hoehe, 0.16 - 0.52 * reihe + 0.10 * abs(w));
		if (reihe == 1.0) {
			ri.x = (nr - 3.0 + 0.5 * sign(3.5 - nr)) / 3.0;
		}
		ri = normalize(ri);
		vec3 a = ri * LEIB * 0.86;
		float lang = 0.33 + 0.05 * sin(float(i) * 2.4);
		st = min(st, kapsel(k, a, a + ri * (lang + 0.07), 0.112, 0.010));
	}
	r = uu(r, vec3(st, M_HORN, 0.0));
#endif

	// Augenhöhlen: weiche Wülste
	r = su(r, vec3(ell(s - AUGE_POS - vec3(0.015, 0.02, -0.075), vec3(0.200, 0.215, 0.12)), M_FELL, FELL * 0.5), 0.06);

	// Maul mit Zähnen
	float auf = j[2].y;
	float my = -0.175;
	vec3 m = k - vec3(0.0, my, vorn(vec3(0.60, 0.40, 0.555), 0.0, my + 0.05));
	float w = 0.265;
	float loch = maul(m, w, 0.085 + 0.17 * auf, 0.075, 0.16);
	r = schneiden(r, loch);
	if (loch < 0.12) {
		vec3 ms = vec3(abs(m.x), m.y, m.z);
		float zu = ell(m - vec3(0.02, -0.10 - 0.13 * auf, -0.10), vec3(0.15, 0.05 + 0.03 * auf, 0.10));
		r = uu(r, vec3(max(zu, loch - 0.005), M_ZUNGE, 0.0));
		// zwei Eckzähne von oben, zwei stumpfe Zähnchen von unten
		float z = zahn(ms, vec3(0.140, 0.028, -0.055), 0.095, 0.046);
		z = min(z, rbox(ms - vec3(0.040, 0.004, -0.060), vec3(0.034, 0.036, 0.022), 0.018));
		r = uu(r, vec3(z, M_ZAHN, 0.0));
	}
	// Brauen
	float br = braue(s, AUGE_POS, AUGE_R, 0.145, 0.047, j[3].x);
	if (!ist_platt()) {
		r = uu(r, vec3(br, M_BRAUE, 0.020));
	}

	mat3 kr = dreh(j[1].xyz);
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		// Fuß mit drei Zehen
		vec3 fuss = j[6 + i].xyz;
		vec3 fq = transpose(dreh(vec3(j[6 + i].w, 0.12 * seite, 0.0))) * (p - fuss);
		float pf = ell(fq - vec3(0.0, 0.0, 0.05), vec3(0.185, 0.120, 0.215));
		pf = max(pf, -(fq.y + 0.085));
		vec3 zq = vec3(abs(fq.x), fq.y, fq.z);
		pf = smin(pf, length(zq - vec3(0.0, -0.005, 0.225)) - 0.078, 0.03);
		pf = smin(pf, length(zq - vec3(0.112, -0.010, 0.190)) - 0.070, 0.03);
		r = uu(r, vec3(pf, M_FUSS, 0.016));
		// Ärmchen
		vec3 schulter = j[0].xyz + kr * vec3(0.50 * seite, -0.06, 0.06);
		vec3 hand = j[8 + i].xyz;
		float arm = kapsel(p, schulter, hand, 0.085, 0.080);
		r = su(r, vec3(arm, M_FELL, FELL * 0.7), 0.05);
		float tatze = length(p - hand) - 0.112;
		r = su(r, vec3(tatze, M_FUSS, 0.020), 0.03);
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 5.0);
#if ART == 0
	vec3 fell = mix(hex(0x5c36ae), hex(0x9a68ec), smoothstep(-0.45, 0.42, k.y));
	vec3 bauch = hex(0xc9acf6);
	vec3 dunkel = hex(0x45257e);
	vec3 horn = mix(hex(0xff9fc4), hex(0xffd3e4), smoothstep(0.35, 0.55, k.y));
#else
	vec3 fell = mix(hex(0xc23a1c), hex(0xf47840), smoothstep(-0.45, 0.42, k.y));
	vec3 bauch = hex(0xffc49a);
	vec3 dunkel = hex(0x8a2414);
	// Stacheln: unten cremeweiß, Spitze warnend rot
	float weit = length(k / LEIB);
	vec3 horn = mix(hex(0xfff0d0), hex(0xffd890), smoothstep(1.0, 1.25, weit));
	horn = mix(horn, hex(0xff3a1c), smoothstep(1.32, 1.52, weit));
#endif
	if (m == M_BRAUE || m == M_A) {
		return vec4(dunkel * (0.85 + 0.35 * fleck), 0.0);
	}
	if (m == M_FUSS) {
		return vec4(dunkel * 1.35 * (0.85 + 0.35 * fleck), 0.0);
	}
	if (m == M_HORN) {
		return vec4(horn, 0.38);
	}
	float b = smoothstep(0.40, 0.28, length((k - vec3(0.0, -0.27, 0.40)) * vec3(0.92, 1.25, 0.8)));
	vec3 c = mix(fell, bauch, b);
	// rosa Bäckchen
	float ba = smoothstep(0.13, 0.03, length(vec2(abs(k.x) - 0.385, k.y + 0.075))) * step(0.0, k.z);
	c = mix(c, ART == 0 ? hex(0xf07ac8) : hex(0xff5a4a), ba * 0.45);
	return vec4(c * (0.88 + 0.24 * fleck), 0.0);
}

#if ART == 1
#define EIGENE_MASKE
float maske(float m) {
	return m == M_HORN ? 1.0 : 0.0;
}
#endif

#include "res://tools/studio/gegner_ende.gdshaderinc"
