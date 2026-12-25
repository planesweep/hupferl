// Summsi die Biene: flauschige Kugel mit Streifen, durchscheinenden Flügeln und Fühlern. Ursprung in der Mitte.
//   10: Flügelschlag, Fühler-Wippen, -, -
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.150, 0.080, 0.425);
const vec3 AUGE_R = vec3(0.140, 0.170, 0.105);
const vec3 LEIB = vec3(0.415, 0.390, 0.480);
const float FELL = 0.060;
#define LID 0xffd046
#define IRIS_D 0x3a1a08
#define IRIS_H 0xa86428
#define IRIS_GR 0.60
#define PUPILLE 0.38
#define EIGENE_MASKE

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float leib = ell(k, LEIB);
	leib = smin(leib, ell(k - vec3(0.0, 0.02, 0.18), vec3(0.405, 0.375, 0.36)), 0.10);
	leib = smin(leib, ell(k - vec3(0.0, 0.0, -0.38), vec3(0.24, 0.23, 0.24)), 0.16);
	// zwischen den Streifen leicht eingeschnürt
	leib += 0.012 * cos((k.z + 0.09) * 23.0) * smoothstep(0.12, -0.02, k.z);
	vec3 r = vec3(leib, M_FELL, FELL);
	float stachel = kapsel(k, vec3(0.0, 0.0, -0.58), vec3(0.0, 0.03, -0.80), 0.062, 0.010);
	r = uu(r, vec3(stachel, M_HORN, 0.0));
	// Flügel: zwei Paare, schräg nach oben hinten
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		vec3 w = transpose(dreh(vec3(-0.30 - 0.45 * f, 0.55, 0.75 + j[10].x * (1.0 - 0.25 * f)))) * (s - vec3(0.10, 0.33, -0.06 - 0.15 * f));
		float gr = 1.0 - 0.28 * f;
		float fl = ell(w - vec3(0.27 * gr, 0.0, 0.0), vec3(0.285, 0.030, 0.165) * gr);
		r = uu(r, vec3(fl, M_FLUEGEL, 0.0));
	}
	// Fühler
	vec3 spitze = vec3(0.20, 0.62 + j[10].y, 0.40);
	float fu = kapsel(s, vec3(0.09, 0.34, 0.24), vec3(0.12, 0.52, 0.30), 0.024, 0.020);
	fu = smin(fu, kapsel(s, vec3(0.12, 0.52, 0.30), spitze, 0.020, 0.020), 0.02);
	r = uu(r, vec3(fu, M_HORN, 0.0));
	r = uu(r, vec3(length(s - spitze) - 0.056, M_A, 0.022));
	// Maul: freches Lächeln mit einem Zähnchen
	vec3 m = k - vec3(0.0, -0.125, vorn(vec3(0.405, 0.375, 0.545), 0.0, -0.15));
	float loch = maul(m, 0.150, 0.055 + 0.13 * j[2].y, 0.055, 0.13);
	r = schneiden(r, loch);
	if (loch < 0.10) {
		r = uu(r, vec3(max(ell(m - vec3(0.01, -0.075 - 0.10 * j[2].y, -0.07), vec3(0.09, 0.045, 0.08)), loch - 0.004), M_ZUNGE, 0.0));
		r = uu(r, vec3(rbox(m - vec3(0.0, 0.002, -0.035), vec3(0.042, 0.036, 0.020), 0.016), M_ZAHN, 0.0));
	}
	if (!ist_platt()) {
		r = uu(r, vec3(braue(s, AUGE_POS, AUGE_R, 0.105, 0.027, j[3].x), M_BRAUE, 0.012));
	}
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		float arm = kapsel(k, vec3(0.32 * seite, -0.17, 0.16), vec3(0.37 * seite, -0.27, 0.26), 0.050, 0.062);
		r = uu(r, vec3(arm, M_A, 0.018));
		r = uu(r, vec3(kapsel(p, j[6 + i].xyz, j[0].xyz + vec3(j[6 + i].x * 0.9, -0.32, 0.0), 0.070, 0.045), M_A, 0.018));
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	float fleck = fbm(p * 5.0);
	vec3 schwarz = hex(0x33242e);
	if (m == M_HORN || m == M_BRAUE) {
		return vec4(schwarz, 0.30);
	}
	if (m == M_A) {
		return vec4(schwarz * 1.3 * (0.8 + 0.4 * fleck), 0.0);
	}
	if (m == M_FLUEGEL) {
		float ader = smoothstep(0.35, 0.65, abs(sin(k.x * 26.0) * sin(k.z * 17.0 + k.y * 14.0)));
		return vec4(mix(hex(0xa8dcff), hex(0xf4fdff), ader), 0.75);
	}
	vec3 gelb = mix(hex(0xf5a512), hex(0xffd84a), smoothstep(-0.35, 0.30, k.y));
	float st = smoothstep(-0.10, 0.10, sin((k.z + 0.02) * 23.0 + 0.6)) * smoothstep(0.10, 0.02, k.z);
	vec3 c = mix(gelb, schwarz * 1.25, 1.0 - st);
	c = mix(c, gelb, smoothstep(0.02, 0.06, k.z));
	c = mix(c, schwarz * 1.25, smoothstep(-0.46, -0.52, k.z));
	float b = smoothstep(0.27, 0.18, length((k - vec3(0.0, -0.17, 0.42)) * vec3(0.8, 1.0, 0.7)));
	c = mix(c, hex(0xfff0b0), b * 0.8);
	float ba = smoothstep(0.10, 0.03, length(vec2(abs(k.x) - 0.300, k.y + 0.085))) * step(0.1, k.z);
	c = mix(c, hex(0xff6a50), ba * 0.60);
	return vec4(c * (0.88 + 0.24 * fleck), 0.0);
}

float maske(float m) {
	return m == M_FLUEGEL ? 1.0 : 0.0;
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
