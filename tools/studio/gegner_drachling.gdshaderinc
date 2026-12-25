// Drachling: pummeliges Drachenbaby mit Fledermausflügeln. Ursprung in der Körpermitte.
//   10-13: Schwanzkette   14: Flügelschlag, Backen, -, -
#define KOPF
#include "res://tools/studio/gegner_basis.gdshaderinc"

const vec3 AUGE_POS = vec3(0.165, 0.095, 0.265);
const vec3 AUGE_R = vec3(0.140, 0.165, 0.110);
const vec3 SCHAEDEL = vec3(0.380, 0.330, 0.340);
const float FELL = 0.024;
#define LID 0xf0563a
#define IRIS_D 0x8a4a00
#define IRIS_H 0xffe04a
#define IRIS_GR 0.60
#define PUPILLE 0.32

vec3 fluegelraum(vec3 s) {
	return transpose(dreh(vec3(-0.10, 0.40, j[14].x))) * (s - vec3(0.12, 0.08, -0.22)) / 1.22;
}

vec3 koerper(vec3 p) {
	vec3 k = im_koerper(p);
	vec3 s = vec3(abs(k.x), k.y, k.z);
	float leib = ell(k, vec3(0.300, 0.330, 0.290));
	vec3 r = vec3(leib, M_FELL, FELL);
	r = su(r, vec3(ell(k - vec3(0.0, -0.04, 0.085), vec3(0.225, 0.265, 0.235)), M_BAUCH, 0.012), 0.03);
	// Schwanz mit Herzspitze
	float sw = 1e3;
	for (int i = 10; i < 13; i++) {
		float t = float(i - 10) / 3.0;
		sw = smin(sw, kapsel(p, j[i].xyz, j[i + 1].xyz, mix(0.150, 0.050, t), mix(0.150, 0.050, t + 0.333)), 0.05);
	}
	r = su(r, vec3(sw, M_FELL, FELL), 0.08);
	vec3 ri = normalize(j[13].xyz - j[12].xyz);
	vec3 qu = normalize(cross(ri, vec3(1.0, 0.0, 0.0)));
	vec3 lp = p - j[13].xyz;
	vec3 lq = vec3(lp.x, abs(dot(lp, qu)), dot(lp, ri));
	float sp = kapsel(lq, vec3(0.0, 0.055, 0.03), vec3(0.0, 0.0, 0.20), 0.070, 0.022);
	r = uu(r, vec3(sp, M_A, 0.0));
	// Flügel: Flughaut mit Bögen unten, dazu drei Fingerknochen
	vec3 w = fluegelraum(s);
	vec2 a = w.xy;
	float haut = length((a - vec2(0.30, 0.10)) / vec2(0.36, 0.27)) - 1.0;
	haut *= 0.24;
	haut = max(haut, 0.155 - length(a - vec2(0.17, -0.19)));
	haut = max(haut, 0.165 - length(a - vec2(0.45, -0.15)));
	haut = max(haut, abs(w.z + 0.10 * a.x * a.x) - 0.016) - 0.010;
	r = uu(r, vec3(haut * 0.95, M_FLUEGEL, 0.0));
	vec3 g = vec3(0.24, 0.35, 0.0);
	float kn = kapsel(w, vec3(0.0), g, 0.042, 0.034);
	kn = min(kn, kapsel(w, g, vec3(0.66, 0.15, -0.04), 0.030, 0.014));
	kn = min(kn, kapsel(w, g, vec3(0.31, -0.05, -0.01), 0.024, 0.012));
	r = uu(r, vec3(kn, M_FELL, 0.0));
	r = uu(r, vec3(kapsel(w, g, g + vec3(-0.02, 0.075, 0.0), 0.030, 0.010), M_HORN, 0.0));

	// Kopf
	vec3 q = im_kopf(p);
	vec3 sq = vec3(abs(q.x), q.y, q.z);
	float kopf = ell(q, SCHAEDEL);
	float schn = ell(q - vec3(0.0, -0.095, 0.270), vec3(0.245, 0.165, 0.225));
	kopf = smin(kopf, schn, 0.12);
	kopf = smin(kopf, ell(sq - vec3(0.22, -0.11, 0.14), vec3(0.15, 0.13, 0.15) * (1.0 + 0.40 * j[14].y)), 0.08);
	// Nüstern
	float nu = length(sq - vec3(0.085, 0.000, 0.455)) - 0.046;
	kopf = smin(kopf, nu, 0.03);
	kopf = smax(kopf, -(length(sq - vec3(0.090, 0.000, 0.500)) - 0.022), 0.012);
	r = su(r, vec3(kopf, M_FELL, FELL), 0.09);
	// Hörnchen und Rückenzacken
	float h = kapsel(sq, vec3(0.19, 0.26, -0.03), vec3(0.27, 0.44, -0.10), 0.075, 0.034);
	r = uu(r, vec3(h, M_HORN, 0.0));
	float z = kapsel(q, vec3(0.0, 0.30, 0.06), vec3(0.0, 0.42, 0.00), 0.070, 0.028);
	z = min(z, kapsel(q, vec3(0.0, 0.27, -0.17), vec3(0.0, 0.38, -0.26), 0.070, 0.028));
	z = min(z, kapsel(k, vec3(0.0, 0.10, -0.27), vec3(0.0, 0.15, -0.38), 0.065, 0.026));
	r = uu(r, vec3(z, M_A, 0.0));
	// Maul
	float auf = j[2].y;
	vec3 m = q - vec3(0.0, -0.125, 0.475);
	float loch = maul(m, 0.165 + 0.02 * auf, 0.030 + 0.16 * auf, 0.050 * (1.0 - 0.6 * auf), 0.17);
	r = schneiden(r, loch);
	if (loch < 0.10) {
		vec3 ms = vec3(abs(m.x), m.yz);
		r = uu(r, vec3(zahn(ms, vec3(0.095, 0.020, -0.035), 0.050, 0.028), M_ZAHN, 0.0));
		if (j[3].z > 0.05) {
			r = uu(r, vec3(flamme(m, vec3(0.0, -0.045 - 0.05 * auf, -0.10), normalize(vec3(0.0, 0.12, 1.0)), 0.16 + 0.26 * j[3].z, 0.062 * j[3].z + 0.012, j[3].w), M_FLAMME, 0.0));
		} else {
			r = uu(r, vec3(max(ell(m - vec3(0.0, -0.05 - 0.10 * auf, -0.08), vec3(0.09, 0.04, 0.09)), loch - 0.004), M_ZUNGE, 0.0));
		}
	}
	if (!ist_platt()) {
		r = uu(r, vec3(braue(sq, AUGE_POS, AUGE_R, 0.115, 0.036, j[3].x), M_BRAUE, 0.0));
	}
	// Pfoten
	mat3 kr = dreh(j[1].xyz);
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		vec3 f = p - j[6 + i].xyz;
		float fu = kapsel(p, j[0].xyz + kr * vec3(0.17 * seite, -0.20, 0.02), j[6 + i].xyz, 0.115, 0.080);
		fu = smin(fu, ell(f - vec3(0.0, -0.01, 0.06), vec3(0.095, 0.070, 0.125)), 0.04);
		fu = smin(fu, kapsel(p, j[0].xyz + kr * vec3(0.24 * seite, 0.05, 0.10), j[8 + i].xyz, 0.060, 0.066), 0.03);
		r = su(r, vec3(fu, M_FELL, FELL * 0.7), 0.03);
	}
	return r;
}

vec4 teilfarbe(vec3 p, vec3 n, float m) {
	vec3 k = im_koerper(p);
	vec3 q = im_kopf(p);
	float fleck = fbm(p * 5.0);
	if (m == M_FLAMME) {
		return flammenfarbe(p, n, 0.0);
	}
	if (m == M_HORN) {
		return vec4(hex(0xfff0d0), 0.40);
	}
	if (m == M_A) {
		return vec4(mix(hex(0xff8a1c), hex(0xffc83a), fleck), 0.32);
	}
	if (m == M_BRAUE) {
		return vec4(hex(0x7a1410), 0.10);
	}
	if (m == M_BAUCH) {
		float rippe = smoothstep(0.15, 0.75, abs(sin(k.y * 21.0)));
		return vec4(mix(hex(0xe89a50), hex(0xffdca0), rippe), 0.0);
	}
	if (m == M_FLUEGEL) {
		vec3 w = fluegelraum(vec3(abs(k.x), k.yz));
		return vec4(mix(hex(0xff7a1c), hex(0xffc04a), smoothstep(0.35, -0.10, w.y)), 0.18);
	}
	bool am_kopf = length(q / SCHAEDEL) < 1.75 && q.y > -0.33;
	vec3 fell = mix(hex(0xc42418), hex(0xf8583a), smoothstep(-0.35, 0.30, am_kopf ? q.y : k.y));
	// Schuppen: versetzte helle Bögen auf Stirn und Rücken
	vec2 su2 = vec2(atan(k.x, k.z) * 6.0, p.y * 11.0);
	su2.x += 0.5 * mod(floor(su2.y), 2.0);
	float schup = smoothstep(0.42, 0.52, length(fract(su2) - vec2(0.5, 0.95)));
	fell *= mix(0.90, 1.06, schup);
	if (am_kopf) {
		float mu = smoothstep(-0.06, -0.12, q.y) * smoothstep(0.20, 0.32, q.z);
		fell = mix(fell, hex(0xffc890), mu * 0.85);
		float ba = smoothstep(0.10, 0.03, length(vec2(abs(q.x) - 0.285, q.y + 0.075))) * step(0.0, q.z);
		fell = mix(fell, hex(0xff9a4a), ba * (0.45 + 0.5 * j[14].y));
	}
	return vec4(fell * (0.90 + 0.20 * fleck), 0.0);
}

#include "res://tools/studio/gegner_ende.gdshaderinc"
