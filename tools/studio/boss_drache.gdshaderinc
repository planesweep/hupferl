// Schattendrache nach dem Spielzeug: schwarz glänzend, rote Rückenplatten, helle Hörner und Krallen, große rote Flügel.
// Hintere Füße auf y = 0, schaut nach +Z.
//   j[0] Rumpf xyz, w Streckung   j[1] Rumpf-Drehung   j[2] Kopf xyz   j[3] Kopf-Drehung
//   j[4] Flügel hoch, Maul auf, Schwindel, Zeit   j[5] Lid, Glut im Maul, Beine angezogen, -
//   j[8] bis j[12] Schwanz
#include "res://tools/studio/sdf.gdshaderinc"

const float M_HAUT = 1.0;
const float M_BAUCH = 2.0;
const float M_AUGE = 3.0;
const float M_HORN = 4.0;
const float M_PLATTE = 5.0;
const float M_HAUTFLUG = 6.0;
const float M_MUND = 7.0;
const float M_ZAHN = 8.0;
const float M_GLUT = 9.0;
const float M_KNOCHEN = 10.0;
const vec3 AP = vec3(0.225, 0.185, 0.315);
const vec3 AR = vec3(0.175, 0.195, 0.150);

vec3 im_rumpf(vec3 p) {
	return transpose(dreh(j[1].xyz)) * (p - j[0].xyz);
}

vec3 im_kopf(vec3 p) {
	return transpose(dreh(j[3].xyz)) * (p - j[2].xyz);
}

vec3 kopf(vec3 p) {
	vec3 q = im_kopf(p);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	float auf = j[4].y;
	float d = ell(q, vec3(0.42, 0.37, 0.43));
	// lange runde Schnauze mit Nüstern
	float ob = ell(q - vec3(0.0, -0.02, 0.50), vec3(0.28, 0.20, 0.36));
	ob = smin(ob, length(s - vec3(0.120, 0.080, 0.74)) - 0.092, 0.08);
	d = smin(d, ob, 0.16);
	d = smax(d, -(length(s - vec3(0.125, 0.125, 0.82)) - 0.040), 0.02);
	d = smin(d, kapsel(s, vec3(0.10, 0.335, 0.36), vec3(0.36, 0.400, 0.17), 0.062, 0.055), 0.06);
	// Unterkiefer
	vec3 uq = dreh(vec3(-0.62 * auf, 0.0, 0.0)) * (q - vec3(0.0, -0.17, 0.10));
	float un = ell(uq - vec3(0.0, -0.030, 0.36), vec3(0.235, 0.105, 0.37));
	vec3 r = vec3(smin(d, un, 0.05 + 0.04 * (1.0 - auf)), M_HAUT, 0.0);
	if (auf > 0.05) {
		float mund = ell(q - vec3(0.0, -0.19 - 0.09 * auf, 0.42), vec3(0.205, 0.02 + 0.13 * auf, 0.36));
		if (-mund > r.x - 0.005) {
			r = vec3(max(r.x, -mund), M_MUND, 0.0);
		}
		if (j[5].y > 0.05) {
			r = uu(r, vec3(length(q - vec3(0.0, -0.22 - 0.06 * auf, 0.52)) - 0.15 * j[5].y, M_GLUT, 0.0));
		}
	}
	// Zähnchen
	for (int i = 0; i < 3; i++) {
		float z = 0.42 + 0.14 * float(i);
		float x = 0.215 - 0.055 * float(i) * float(i) * 0.6;
		r = uu(r, vec3(kapsel(s, vec3(x, -0.135, z), vec3(x + 0.004, -0.235, z + 0.012), 0.036, 0.008), M_ZAHN, 0.0));
	}
	// Augen
	r = uu(r, vec3(ell(s - AP, AR), M_AUGE, 0.0));
	// zwei große Hörner, kleine Backenstacheln
	float ho = kapsel(s, vec3(0.20, 0.28, -0.08), vec3(0.32, 0.56, -0.26), 0.105, 0.075);
	ho = smin(ho, kapsel(s, vec3(0.32, 0.56, -0.26), vec3(0.34, 0.86, -0.26), 0.075, 0.014), 0.05);
	ho -= 0.006 * sin(s.y * 60.0);
	ho = min(ho, kapsel(s, vec3(0.38, -0.04, -0.02), vec3(0.60, 0.02, -0.22), 0.070, 0.012));
	r = uu(r, vec3(ho * 0.9, M_HORN, 0.0));
	// roter Kamm auf der Stirn
	float ka = 1e3;
	for (int i = 0; i < 3; i++) {
		vec3 fu = vec3(0.0, 0.33 - 0.05 * float(i), 0.10 - 0.19 * float(i));
		ka = min(ka, kapsel(vec3(q.x * 1.7, q.y, q.z), fu, fu + vec3(0.0, 0.20 - 0.02 * float(i), -0.10), 0.095, 0.020));
	}
	r = uu(r, vec3(ka * 0.6, M_PLATTE, 0.0));
	return r;
}

vec3 map(vec3 p) {
	vec3 q = im_rumpf(p);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	mat3 kr = dreh(j[1].xyz);
	float st = j[0].w;
	float d = ell(q, vec3(0.52 / sqrt(st), 0.62 * st, 0.50 / sqrt(st)));
	d = smin(d, ell(q - vec3(0.0, -0.28, -0.05), vec3(0.54, 0.44, 0.50)), 0.2);
	vec3 r = vec3(d, M_HAUT, 0.0);
	r = su(r, vec3(ell(q - vec3(0.0, -0.10, 0.20), vec3(0.36, 0.56, 0.38)), M_BAUCH, 0.0), 0.05);
	// Hals
	vec3 h0 = j[0].xyz + kr * vec3(0.0, 0.42, 0.08);
	vec3 h1 = j[2].xyz + dreh(j[3].xyz) * vec3(0.0, -0.18, -0.14);
	r = su(r, vec3(kapsel(p, h0, h1, 0.27, 0.215), M_HAUT, 0.0), 0.12);
	// Beine mit großen Krallen
	float zu = j[5].z;
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		vec3 hu = vec3(0.36 * seite, -0.36, -0.02);
		vec3 kn = hu + mix(vec3(0.16 * seite, -0.26, 0.22), vec3(0.10 * seite, -0.16, 0.26), zu);
		vec3 fu = kn + mix(vec3(0.0, -0.27, -0.06), vec3(0.0, -0.22, -0.22), zu);
		float b = smin(kapsel(q, hu, kn, 0.225, 0.165), kapsel(q, kn, fu, 0.165, 0.120), 0.06);
		b = smin(b, ell(q - fu - vec3(0.0, -0.02, 0.10), vec3(0.200, 0.120, 0.265)), 0.06);
		r = su(r, vec3(b, M_HAUT, 0.0), 0.08);
		for (int k = 0; k < 3; k++) {
			vec3 kp = fu + vec3((float(k) - 1.0) * 0.125, -0.050, 0.315 - 0.035 * abs(float(k) - 1.0));
			r = uu(r, vec3(ell(q - kp, vec3(0.056, 0.056, 0.095)), M_HORN, 0.0));
		}
		// Ärmchen
		vec3 sch = vec3(0.42 * seite, 0.16, 0.18);
		vec3 ell2 = sch + vec3(0.17 * seite, -0.22, 0.12);
		vec3 hand = ell2 + vec3(-0.06 * seite, -0.04, 0.26);
		float a = smin(kapsel(q, sch, ell2, 0.125, 0.095), kapsel(q, ell2, hand, 0.095, 0.095), 0.05);
		r = su(r, vec3(a, M_HAUT, 0.0), 0.06);
		for (int k = 0; k < 3; k++) {
			vec3 ri = normalize(vec3((float(k) - 1.0) * 0.6, -0.5, 0.8));
			r = uu(r, vec3(kapsel(q - hand, ri * 0.07, ri * 0.19, 0.038, 0.008), M_HORN, 0.0));
		}
	}
	// Schwanz mit Pfeilspitze
	float sw = 1e3;
	for (int i = 8; i < 12; i++) {
		float t = float(i - 8) / 4.0;
		sw = smin(sw, kapsel(p, j[i].xyz, j[i + 1].xyz, mix(0.27, 0.08, t), mix(0.27, 0.08, t + 0.25)), 0.05);
	}
	r = su(r, vec3(sw, M_HAUT, 0.0), 0.12);
	vec3 sri = normalize(j[12].xyz - j[11].xyz);
	vec3 squ = normalize(cross(sri, vec3(0.0, 0.0, 1.0)));
	float pf = kapsel(p, j[12].xyz, j[12].xyz + sri * 0.36, 0.115, 0.015);
	pf = smin(pf, kapsel(p, j[12].xyz + sri * 0.08, j[12].xyz + squ * 0.24 - sri * 0.05, 0.085, 0.015), 0.07);
	pf = smin(pf, kapsel(p, j[12].xyz + sri * 0.08, j[12].xyz - squ * 0.24 - sri * 0.05, 0.085, 0.015), 0.07);
	r = uu(r, vec3(pf, M_PLATTE, 0.0));
	// rote Rückenplatten
	float pl = 1e3;
	for (int i = 0; i < 4; i++) {
		float t = float(i) / 3.0;
		vec3 fu = vec3(0.0, mix(0.50, -0.34, t), mix(-0.36, -0.50, t));
		pl = min(pl, kapsel(vec3(q.x * 1.8, q.y, q.z), fu, fu + vec3(0.0, 0.15, -0.23), 0.130 - 0.02 * t, 0.022));
	}
	r = uu(r, vec3(pl * 0.55, M_PLATTE, 0.0));
	// Flügel: Finger und gespannte Haut
	float hub = j[4].x;
	vec3 fw = vec3(0.26, 0.30, -0.32);
	vec3 fe = fw + vec3(0.62 * cos(0.75 + hub * 0.5), 0.62 * sin(0.75 + hub * 0.5), -0.16);
	float kn = kapsel(s, fw, fe, 0.090, 0.068);
	float haut = 1e3;
	vec3 vor = fw + vec3(0.05, -0.40, -0.02);
	for (int i = 0; i < 4; i++) {
		float w = 0.72 + hub * 0.75 - 0.62 * float(i);
		vec3 sp2 = fe + vec3(cos(w), sin(w), -0.06) * (1.22 - 0.11 * float(i));
		if (i == 3) {
			sp2 = vor;
		} else {
			kn = min(kn, kapsel(s, fe, sp2, 0.056, 0.020));
		}
		if (i > 0) {
			// Dreieck Handgelenk - voriger Finger - dieser Finger, unten eingebuchtet
			float w0 = 0.72 + hub * 0.75 - 0.62 * float(i - 1);
			vec3 a = fe;
			vec3 b = fe + vec3(cos(w0), sin(w0), -0.06) * (1.22 - 0.11 * float(i - 1));
			vec3 c = sp2;
			vec3 nn = normalize(cross(b - a, c - a));
			vec3 pa = s - a;
			float e1 = dot(cross(normalize(b - a), pa), nn);
			float e2 = dot(cross(pa, normalize(c - a)), nn);
			vec3 m = (b + c) * 0.5;
			vec3 aus = normalize(m - a);
			float breit = length(c - b) * 0.5;
			float ent = length(pa - nn * dot(pa, nn) - (m - a) - aus * breit * 1.05) - breit * 1.42;
			float tri = max(max(-e1, -e2), max(-ent, dot(pa - (m - a), aus)));
			haut = min(haut, max(tri, abs(dot(pa, nn)) - 0.016));
		}
	}
	r = uu(r, vec3(haut * 0.60, M_HAUTFLUG, 0.0));
	r = uu(r, vec3(kn, M_KNOCHEN, 0.0));
	r = uu(r, vec3(kapsel(s, fe, fe + vec3(0.03, 0.20, 0.03), 0.052, 0.008), M_HORN, 0.0));
	r = uu(r, kopf(p));
	return r;
}

vec4 auge(vec3 p) {
	vec3 q = im_kopf(p);
	float seite = sign(q.x);
	vec2 u = (vec2(abs(q.x), q.y) - AP.xy) / AR.xy;
	u.x *= seite;
	float ri = length(u);
	if (j[4].z > 0.5) {
		float w = atan(u.y, u.x);
		float sp = abs(fract(ri * 2.2 - w / TAU * seite + j[4].w) - 0.5);
		return vec4(mix(hex(0x3a0a10), hex(0xffe9a0), clamp(smoothstep(0.13, 0.24, sp) + step(0.90, ri), 0.0, 1.0)), 0.4);
	}
	float oben = 0.50 + 0.45 * u.x * seite - 1.3 * j[5].x;
	if (u.y > oben) {
		return vec4(hex(0x2a2636), 0.6);
	}
	vec3 c = mix(hex(0xff8a1a), hex(0xffe45a), smoothstep(0.6, -0.7, u.y));
	float pr = length(u * vec2(2.5, 1.0) - vec2(0.10, -0.05));
	c = mix(c, hex(0x2a0406), smoothstep(0.66, 0.58, pr));
	c = mix(c, vec3(1.0), smoothstep(0.20, 0.14, length(u - vec2(-0.26, 0.20))));
	return vec4(c * mix(0.6, 1.0, smoothstep(0.0, 0.35, oben - u.y)), 0.6);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	vec3 q = im_rumpf(p);
	float f = fbm(p * 5.0);
	if (m == M_AUGE) { return auge(p); }
	if (m == M_HORN) { return vec4(mix(hex(0xcdbb9a), hex(0xfff6e0), f * 0.6 + 0.4), 0.45); }
	if (m == M_ZAHN) { return vec4(hex(0xfffaf0), 0.5); }
	if (m == M_MUND) { return vec4(hex(0x7a1020), 0.25); }
	if (m == M_GLUT) { return vec4(mix(vec3(1.0, 0.25, 0.02), vec3(1.0, 0.85, 0.35), clamp(n.z * 0.5 + 0.5, 0.0, 1.0)), 2.0); }
	if (m == M_PLATTE) { return vec4(mix(hex(0xb01420), hex(0xff4a36), smoothstep(-0.4, 0.8, n.y)), 0.55); }
	if (m == M_HAUTFLUG) {
		vec3 c = mix(hex(0x9c1024), hex(0xf0402c), smoothstep(0.4, 1.9, length(q.xy)));
		return vec4(c * (0.82 + 0.34 * f), 0.18);
	}
	if (m == M_BAUCH) {
		float ri = smoothstep(0.42, 0.50, abs(fract(q.y * 6.5) - 0.5));
		return vec4(mix(hex(0x5a5470), hex(0x37324a), ri), 0.35);
	}
	// glänzendes Schwarz mit violettem Schimmer und Schuppen
	vec3 c = mix(hex(0x1c1a28), hex(0x3c3654), smoothstep(-0.5, 0.9, n.y));
	vec3 z = fract(p * 9.0 + vec3(0.0, 0.5 * floor(p.x * 9.0), 0.0)) - 0.5;
	c *= 0.88 + 0.26 * smoothstep(0.45, 0.15, length(z));
	return vec4(c, m == M_KNOCHEN ? 0.5 : 0.62);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
