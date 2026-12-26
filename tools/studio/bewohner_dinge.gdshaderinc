// Sachen der Bewohner, j[0].x = welche (Reihenfolge wie FigurAnim.DINGE):
//   0 Maulwurfshügel  1 Holzstoß  2 Törtchen  3 Donut  4 Tortenstück  5 alte Socke  6 Schatztruhe  7 Quietscheente
//   8 Klecks  9 Schal (Stück, läuft nahtlos weiter)  10 Schal-Ende mit Fransen
#include "res://tools/studio/sdf.gdshaderinc"

const float BREIT = 2.6;      // so viele Einheiten ist ein Bild breit (für den nahtlosen Schal)

int ding() {
	return int(j[0].x + 0.5);
}

float erde(vec3 p) {
	return 0.055 * (fbm(p * 4.2) - 0.5) + 0.030 * (rausch(p * 11.0) - 0.5);
}

vec3 huegel(vec3 p) {
	float r = length(p.xz);
	float d = ell(p - vec3(0.0, -0.10, 0.0), vec3(1.05, 0.78, 0.92));
	d = smin(d, ell(p - vec3(0.55, -0.06, 0.38), vec3(0.42, 0.26, 0.34)), 0.12);
	d = smin(d, ell(p - vec3(-0.62, -0.08, 0.30), vec3(0.38, 0.24, 0.34)), 0.12);
	// Loch oben
	d = smax(d, -ell(p - vec3(0.0, 0.78, 0.0), vec3(0.50, 0.34, 0.42)), 0.12);
	d = max(d + erde(p), -p.y);
	vec3 res = vec3(d * 0.75, 1.0, 0.0);
	// Erdklumpen und Steinchen
	float kl = length(p - vec3(0.86, 0.08, 0.62)) - 0.110;
	kl = min(kl, length(p - vec3(-0.98, 0.07, 0.48)) - 0.090);
	kl = min(kl, length(p - vec3(0.28, 0.44, 0.66)) - 0.095);
	res = uu(res, vec3((kl + erde(p * 1.5)) * 0.75, 1.0, 0.0));
	res = uu(res, vec3(ell(p - vec3(-0.34, 0.34, 0.70), vec3(0.120, 0.085, 0.080)), 2.0, 0.0));
	// Gräser am Fuß
	for (int i = 0; i < 7; i++) {
		float x = -1.06 + 0.355 * float(i) + 0.05 * sin(float(i) * 4.0);
		vec3 a = vec3(x, 0.0, 0.52 + 0.22 * cos(float(i) * 2.3));
		float g = kapsel(p, a, a + vec3(-0.07, 0.20, 0.03), 0.042, 0.010);
		g = min(g, kapsel(p, a + vec3(0.05, 0.0, 0.0), a + vec3(0.12, 0.17, 0.04), 0.038, 0.010));
		res = uu(res, vec3(g * 0.9, 3.0, 0.0));
	}
	return res;
}

vec3 holz(vec3 p) {
	vec3 res = vec3(1e3, 1.0, 0.0);
	// Steinkreis
	float w = atan(p.z, p.x);
	float seg = TAU / 9.0;
	float i = floor(w / seg) + 0.5;
	vec3 m = vec3(cos(i * seg) * 0.88, 0.10, sin(i * seg) * 0.72);
	res = uu(res, vec3((ell(p - m, vec3(0.24, 0.16 + 0.04 * sin(i * 7.0), 0.22)) + 0.02 * (rausch(p * 7.0) - 0.5)) * 0.8, 2.0, 0.0));
	// Scheite, zum Kegel gestellt
	for (int s = 0; s < 5; s++) {
		float b = TAU * float(s) / 5.0 + 0.4;
		vec3 a = vec3(cos(b) * 0.56, 0.10, sin(b) * 0.48);
		vec3 e = vec3(-cos(b) * 0.10, 0.66, -sin(b) * 0.10);
		res = uu(res, vec3((kapsel(p, a, e, 0.115, 0.095) + 0.012 * sin(atan(p.z - a.z, p.x - a.x) * 9.0)) * 0.9, 4.0, 0.0));
	}
	res = uu(res, vec3(ell(p - vec3(0.0, 0.05, 0.0), vec3(0.60, 0.12, 0.50)) + 0.05 * (rausch(p * 9.0) - 0.5), 5.0, 0.0));
	return res;
}

vec3 toertchen(vec3 p) {
	p.y -= 0.18;
	float w = atan(p.z, p.x);
	float becher = kegel(p, 0.52, 0.42, 0.60) - 0.018 + 0.020 * cos(w * 20.0);
	vec3 r = vec3(becher * 0.8, 6.0, 0.0);
	// Sahnehaube: drei Ringe, die sich nach oben drehen
	float t = p.y - 0.60;
	float sah = ell(p - vec3(0.0, 0.62, 0.0), vec3(0.66, 0.22, 0.66));
	sah = smin(sah, ell(p - vec3(0.02, 0.84, 0.0), vec3(0.48, 0.20, 0.48)), 0.03);
	sah = smin(sah, ell(p - vec3(0.0, 1.02, 0.0), vec3(0.29, 0.18, 0.29)), 0.03);
	sah += 0.018 * sin(w * 7.0 + t * 12.0);
	r = uu(r, vec3(sah * 0.85, 7.0, 0.0));
	r = uu(r, vec3(length(p - vec3(0.02, 1.27, 0.0)) - 0.150, 8.0, 0.0));
	r = uu(r, vec3(kapsel(p, vec3(0.02, 1.38, 0.0), vec3(0.14, 1.62, 0.0), 0.020, 0.016), 3.0, 0.0));
	return r;
}

vec3 donut(vec3 p) {
	vec3 q = dreh(vec3(-0.95, 0.0, 0.0)) * (p - vec3(0.0, 0.76, 0.0));
	float w = atan(q.z, q.x);
	float d = length(vec2(length(q.xz) - 0.46, q.y)) - 0.265;
	vec3 r = vec3(d, 9.0, 0.0);
	float guss = length(vec2(length(q.xz) - 0.46, q.y - 0.030)) - 0.285;
	guss = smax(guss, 0.030 + 0.045 * sin(w * 5.0) + 0.02 * sin(w * 11.0) - q.y, 0.04);
	return uu(r, vec3(guss, 10.0, 0.0));
}

vec3 stueck(vec3 p) {
	vec3 q = dreh(vec3(0.0, 0.62, 0.0)) * (p - vec3(0.0, 0.10, 0.0));
	// Keil
	float keil = max(abs(q.x) * 0.93 - (q.z + 0.68) * 0.40, q.z - 0.56);
	float d = smax(keil, abs(q.y - 0.42) - 0.42, 0.05);
	vec3 r = vec3(d * 0.9, 11.0, 0.0);
	float sah = smax(keil - 0.035, abs(q.y - 0.88) - 0.075, 0.06);
	sah = smin(sah, smax(keil - 0.03, abs(q.z - 0.57) - 0.05, 0.05) + step(1.0, abs(q.y - 0.46) / 0.48) * 0.2, 0.04);
	r = uu(r, vec3(sah * 0.85, 7.0, 0.0));
	float he = ell(q - vec3(0.0, 1.08, 0.26), vec3(0.170, 0.170, 0.170));
	he = smin(he, ell(q - vec3(0.0, 1.00, 0.26), vec3(0.110, 0.140, 0.110)), 0.05);
	return uu(r, vec3(he, 8.0, 0.0));
}

vec3 socke(vec3 p) {
	vec3 q = p - vec3(0.02, 0.62, 0.0);
	float k = 0.010 * abs(sin(q.y * 34.0));
	float bein = kapsel(q, vec3(-0.12, 0.62, 0.0), vec3(-0.08, -0.10, 0.0), 0.235, 0.215);
	float fuss = kapsel(q, vec3(-0.06, -0.24, 0.0), vec3(0.44, -0.40, 0.04), 0.235, 0.205);
	float d = smin(bein, fuss, 0.12);
	d = smax(d, q.y - 0.70, 0.05) - k;
	vec3 r = vec3(d * 0.85, 12.0, 0.0);
	r = uu(r, vec3(length(vec2(length((q - vec3(-0.12, 0.66, 0.0)).xz) - 0.215, (q.y - 0.66) * 0.7)) - 0.055, 13.0, 0.0));
	return r;
}

vec3 truhe(vec3 p) {
	vec3 q = dreh(vec3(0.0, 0.35, 0.0)) * p;
	float k = rbox(q - vec3(0.0, 0.33, 0.0), vec3(0.72, 0.33, 0.46), 0.06);
	k = smax(k, -rbox(q - vec3(0.0, 0.66, 0.0), vec3(0.62, 0.30, 0.37), 0.04), 0.02);
	vec3 r = vec3(k, 4.0, 0.0);
	// Deckel steht offen
	vec3 d = dreh(vec3(1.15, 0.0, 0.0)) * (q - vec3(0.0, 0.64, -0.44));
	d.z -= 0.44;
	float de = smax(length(vec2(d.y * 1.15, d.z)) - 0.46, -d.y, 0.03);
	de = smax(de, abs(d.x) - 0.72, 0.04);
	de = smax(de, -(length(vec2(d.y * 1.15, d.z)) - 0.38), 0.02);
	r = uu(r, vec3(de * 0.85, 4.0, 0.0));
	// Goldbänder
	float ba = min(abs(abs(q.x) - 0.50) - 0.055, 10.0);
	r = uu(r, vec3(smax(rbox(q - vec3(0.0, 0.33, 0.0), vec3(0.745, 0.345, 0.485), 0.06), max(ba, q.y - 0.62), 0.01), 14.0, 0.0));
	r = uu(r, vec3(ell(q - vec3(0.0, 0.50, 0.48), vec3(0.130, 0.140, 0.050)), 14.0, 0.0));
	// Goldberg aus Münzen
	float g = ell(q - vec3(0.0, 0.54, 0.02), vec3(0.60, 0.30, 0.36));
	vec3 z = vec3(fract(q.xz * 5.2 + 0.5 * vec2(floor(q.y * 9.0), 0.0)) - 0.5, 0.0);
	g -= 0.030 * smoothstep(0.42, 0.30, length(z.xy));
	r = uu(r, vec3(g * 0.7, 14.0, 0.0));
	r = uu(r, vec3(ell(q - vec3(0.24, 0.86, 0.12), vec3(0.120, 0.120, 0.100)), 15.0, 0.0));
	return r;
}

vec3 ente(vec3 p) {
	vec3 q = dreh(vec3(0.0, -0.85, 0.0)) * (p - vec3(0.0, 0.42, 0.0));
	float d = ell(q, vec3(0.50, 0.40, 0.64));
	d = smin(d, kapsel(q, vec3(0.0, 0.10, -0.46), vec3(0.0, 0.42, -0.74), 0.180, 0.050), 0.14);
	d = smin(d, length(q - vec3(0.0, 0.62, 0.30)) - 0.370, 0.10);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	d = smin(d, ell(s - vec3(0.46, 0.06, -0.10), vec3(0.100, 0.200, 0.330)), 0.05);
	vec3 r = vec3(d, 16.0, 0.0);
	float sch = ell(q - vec3(0.0, 0.560, 0.700), vec3(0.200, 0.050, 0.200));
	sch = smin(sch, ell(q - vec3(0.0, 0.500, 0.660), vec3(0.160, 0.050, 0.170)), 0.02);
	r = uu(r, vec3(sch, 17.0, 0.0));
	return uu(r, vec3(ell(s - vec3(0.165, 0.730, 0.590), vec3(0.075, 0.100, 0.060)), 18.0, 0.0));
}

vec3 klecks(vec3 p) {
	float w = atan(p.z, p.x);
	float rand = 0.78 + 0.13 * sin(w * 5.0 + 1.0) + 0.07 * sin(w * 9.0);
	float d = ell(p, vec3(rand, 0.20, rand * 0.72));
	d = smin(d, ell(p - vec3(0.05, 0.10, 0.0), vec3(0.40, 0.24, 0.32)), 0.12);
	d = min(d, ell(p - vec3(1.02, 0.03, 0.20), vec3(0.120, 0.080, 0.100)));
	d = min(d, ell(p - vec3(-1.00, 0.03, -0.02), vec3(0.095, 0.070, 0.090)));
	vec3 r = vec3(max(d * 0.7, -p.y), 7.0, 0.0);
	return uu(r, vec3(length(p - vec3(0.16, 0.36, 0.10)) - 0.130, 8.0, 0.0));
}

vec3 schal(vec3 p, bool ende) {
	vec3 q = p - vec3(0.0, 0.19, 0.0);
	// Maschen: die Wellenlänge geht genau in die Bildbreite auf
	float m = TAU / BREIT;
	float zopf = 0.024 * abs(sin(q.x * m * 12.0 + 2.4 * abs(sin(q.z * 16.0)))) + 0.012 * abs(sin(q.z * 16.0));
	float d = length(max(abs(vec2(q.y, q.z)) - vec2(0.06, 0.30), vec2(0.0))) - 0.115 - zopf;
	if (!ende) {
		return vec3(d * 0.72, 19.0, 0.0);
	}
	d = smax(d, q.x - 0.45, 0.06);
	vec3 r = vec3(d * 0.72, 19.0, 0.0);
	for (int i = 0; i < 5; i++) {
		float z = -0.32 + 0.16 * float(i);
		float f = kapsel(q, vec3(0.42, -0.02, z), vec3(0.72, -0.06, z * 1.15 + 0.02), 0.052, 0.045);
		f = smin(f, kapsel(q, vec3(0.72, -0.06, z * 1.15 + 0.02), vec3(0.98 + 0.05 * sin(float(i) * 3.0), -0.12, z * 1.35), 0.045, 0.060), 0.03);
		r = uu(r, vec3(f * 0.9, 20.0, 0.0));
	}
	return r;
}

vec3 map(vec3 p) {
	int d = ding();
	if (d == 0) return huegel(p);
	if (d == 1) return holz(p);
	if (d == 2) return toertchen(p);
	if (d == 3) return donut(p);
	if (d == 4) return stueck(p);
	if (d == 5) return socke(p);
	if (d == 6) return truhe(p);
	if (d == 7) return ente(p);
	if (d == 8) return klecks(p);
	return schal(p, d == 10);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	float f = fbm(p * 5.0);
	int d = ding();
	if (m == 1.0) {
		return vec4(mix(hex(0x6a4028), hex(0xa8703f), smoothstep(-0.3, 0.9, n.y)) * (0.75 + 0.50 * f), 0.0);
	}
	if (m == 2.0) {
		return vec4(mix(hex(0x7a7890), hex(0xc4c2d4), smoothstep(-0.2, 0.9, n.y)) * (0.85 + 0.30 * f), 0.10);
	}
	if (m == 3.0) {
		return vec4(mix(hex(0x3f9a3a), hex(0x8edb63), smoothstep(0.0, 0.20, p.y)), 0.0);
	}
	if (m == 4.0) {
		vec3 c = mix(hex(0x7a4a26), hex(0xb8783e), fbm(vec3(p.x * 14.0, p.y * 3.0, p.z * 14.0)));
		if (d == 6) {
			c = mix(hex(0x8a3a20), hex(0xc8683a), fbm(vec3(p.x * 3.0, p.y * 16.0, p.z * 6.0)));
		} else {
			c = mix(c, hex(0x2a1c1c), smoothstep(0.42, 0.66, p.y));      // oben angekohlt
		}
		return vec4(c, 0.12);
	}
	if (m == 5.0) {
		float g = smoothstep(0.45, 0.70, rausch(p * 7.0));
		return vec4(mix(hex(0x2a2026), hex(0xff6a1c), g * 0.8), 0.0);
	}
	if (m == 6.0) {
		float st = step(0.0, cos(atan(p.z, p.x) * 10.0));
		return vec4(mix(hex(0x46b8e8), hex(0xfff4e0), st), 0.15);
	}
	if (m == 7.0) {
		vec3 c = mix(hex(0xff8fbc), hex(0xffd4e4), smoothstep(-0.3, 0.9, n.y));
		if (d == 2) {
			c = mix(hex(0xffe4b0), hex(0xfffdf4), smoothstep(-0.4, 0.8, n.y));
			// bunte Streusel
			vec3 z = p * 8.5;
			float s = step(length(fract(z) - 0.5), 0.20) * step(0.55, hash31(floor(z)));
			float h = hash31(floor(z) + 3.0);
			c = mix(c, h < 0.33 ? hex(0xff4f7a) : (h < 0.66 ? hex(0x3fb0f0) : hex(0x6ad04a)), s);
		}
		return vec4(c, 0.35);
	}
	if (m == 8.0) {
		return vec4(mix(hex(0xd8142c), hex(0xff4a50), smoothstep(-0.4, 0.9, n.y)), 0.72);
	}
	if (m == 9.0) {
		return vec4(mix(hex(0xc87a34), hex(0xf0b468), f), 0.10);
	}
	if (m == 10.0) {
		vec3 c = hex(0xff6fae);
		vec3 z = p * 7.5;
		float s = step(length((fract(z) - 0.5) * vec3(1.0, 1.0, 1.0)), 0.21) * step(0.45, hash31(floor(z)));
		float h = hash31(floor(z) + 5.0);
		return vec4(mix(c, h < 0.33 ? hex(0xfff04a) : (h < 0.66 ? hex(0x5fe0ff) : hex(0xffffff)), s), 0.55);
	}
	if (m == 11.0) {
		// Biskuit mit zwei Schichten Creme
		float y = p.y - 0.10;
		float cr = smoothstep(0.060, 0.045, abs(y - 0.30)) + smoothstep(0.060, 0.045, abs(y - 0.60));
		vec3 c = mix(hex(0xb8622c), hex(0xe8a45a), f);
		return vec4(mix(c, hex(0xfff0dc), clamp(cr, 0.0, 1.0)), 0.05);
	}
	if (m == 12.0) {
		float s = step(0.5, fract(p.y * 3.4));
		vec3 c = mix(hex(0x6ab04a), hex(0xf4ecd0), s);
		c = mix(c, hex(0x7a6a44), 0.55 * smoothstep(0.55, 0.75, fbm(p * 3.2 + 4.0)));    // die war lange unter der Erde
		// Flicken
		float fl = max(abs(p.x - 0.36) - 0.105, abs(p.y - 0.30) - 0.095);
		return vec4(mix(c, hex(0xe8503c), smoothstep(0.012, 0.0, fl) * step(0.0, p.z)), 0.0);
	}
	if (m == 13.0) {
		return vec4(hex(0xe8503c), 0.0);
	}
	if (m == 14.0) {
		return vec4(mix(hex(0xe89a10), hex(0xffdf5a), smoothstep(-0.4, 0.9, n.y)), 0.80);
	}
	if (m == 15.0) {
		return vec4(hex(0x3fd0ff), 0.85);
	}
	if (m == 16.0) {
		return vec4(mix(hex(0xffb81c), hex(0xffe84a), smoothstep(-0.5, 0.8, n.y)), 0.60);
	}
	if (m == 17.0) {
		return vec4(hex(0xff7a1c), 0.55);
	}
	if (m == 18.0) {
		vec3 q = dreh(vec3(0.0, -0.85, 0.0)) * (p - vec3(0.0, 0.42, 0.0));
		return vec4(mix(hex(0x18141c), vec3(1.0), smoothstep(0.034, 0.024, length(vec2(abs(q.x) - 0.150, q.y - 0.770)))), 0.70);
	}
	// Schal: rot, creme, blau wie auf Omas Nadeln
	float st = mod(floor(p.x / (BREIT / 6.0) + 6.0), 3.0);
	vec3 c = st < 0.5 ? hex(0xff5f7a) : (st < 1.5 ? hex(0xfff0dc) : hex(0x46b8e8));
	if (m == 20.0) {
		c = hex(0xfff0dc);
	}
	return vec4(c * (0.86 + 0.24 * f), 0.0);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
