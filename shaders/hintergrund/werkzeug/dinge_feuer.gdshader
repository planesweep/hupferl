shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Erzeuger: Dinge für Vulkan, Drachenwelt und Finale. Lichtkanäle wie dinge.gdshader.
// Werkstoffe in vier Stufen: B = 0, 1/3, 2/3, 1.

#include "res://shaders/hintergrund/werkzeug/sdf.gdshaderinc"

uniform int art = 0;
uniform float glanz = 0.35;
uniform float umwickeln = 0.3;

const float W0 = 0.0;
const float W1 = 0.3333;
const float W2 = 0.6667;
const float W3 = 1.0;

float zw(float k) { return hash1(saat * 13.1 + k); }

float ast(vec3 p, vec3 a, vec3 b, float r1, float r2) {
	vec3 pa = p - a;
	vec3 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return (length(pa - ba * h) - mix(r1, r2, h)) * 0.95;
}

void nimm(inout float d, inout float m, float dd, float mm) {
	if (dd < d) {
		d = dd;
		m = mm;
	}
}

float sechseck(vec2 p, float r) {
	p = abs(p);
	return max(p.x, p.x * 0.5 + p.y * 0.8660254) - r;
}

// Sechskantkristall, Fuß bei y = 0, Spitze bei y = h
float kristall6(vec3 p, float h, float r) {
	float s = sechseck(p.xz, r);
	float spitze = (sechseck(p.xz, r) + (p.y - h + r * 1.7) * 0.6) * 0.857;
	return max(max(s, spitze), -p.y) - 0.6;
}

// ------------------------------------------------------------ Vulkan: Kegel mit Krater, Lavaströme
// 0 dunkler Fels, 1/3 heller Fels, 1 Lava
float vulkan(vec3 p, out float m) {
	float h = 178.0 + zw(1.0) * 50.0;
	float krater = 30.0 + zw(2.0) * 12.0;
	float fuss = 170.0;
	float w = atan(p.z, p.x);
	float r = length(p.xz);
	float t = clamp(p.y / h, 0.0, 1.0);
	float soll = mix(krater, fuss, pow(1.0 - t, 1.75));
	// Rinnen den Hang hinab
	float rille = sin(w * 9.0 + fbm(p / 40.0, 2) * 5.0) * 0.5 + sin(w * 17.0 + 2.0) * 0.25;
	soll += rille * mix(9.0, 2.0, t) + (fbm(p / 13.0, 3) - 0.45) * 9.0;
	float kante = h + 5.0 * sin(w * 3.0 + saat) + 3.0 * sin(w * 7.0);
	float kegel = max((r - soll) * 0.66, p.y - kante);
	float loch = sd_ellipsoid(p - vec3(0.0, h + 6.0, 0.0), vec3(krater * 0.86, 24.0, krater * 0.86));
	float d = smax(kegel, -loch, 5.0) * 0.85;
	m = rille + (fbm(p / 22.0, 2) - 0.5) * 2.0 > 0.15 ? W1 : W0;
	// Lavasee im Krater
	float see = max(r - krater * 0.8, abs(p.y - h + 11.0) - 3.0) * 0.8;
	nimm(d, m, see, W3);
	// Ströme über den Rand: schmal am Rand, unten breiter, mit dunkler Kruste an den Seiten und Schollen darauf
	float strom = 1e9;
	for (int k = 0; k < 4; k++) {
		float fk = float(k);
		float a0 = 0.55 + fk * 0.68 + (zw(fk + 5.0) - 0.5) * 0.45;
		float lang = k == 1 ? 0.02 : 0.22 + 0.5 * zw(fk + 9.0);
		float a = a0 + sin(p.y / 17.0 + fk * 2.0) * 0.09 + sin(p.y / 41.0 + fk) * 0.13;
		float breit = mix(7.0, 3.2, sqrt(t)) * (0.6 + 0.6 * zw(fk + 12.0)) * smoothstep(lang - 0.02, lang + 0.14, t);
		breit *= 0.75 + 0.5 * fbm(p / 11.0, 2);
		strom = min(strom, max(abs(w - a) * r - breit, (lang - 0.02 - t) * h));
	}
	nimm(d, m, max(kegel - 1.6, (strom - 2.6) * 0.8), W2);
	float scholle = smoothstep(0.55, 0.62, fbm(p / 8.0 + 4.0, 2));
	nimm(d, m, max(kegel - 2.4, strom * 0.8 + scholle * 4.0), W3);
	return d;
}

// ------------------------------------------------------------ Basaltnadeln mit Glutrissen
float nadeln(vec3 p, out float m) {
	float d = 1e9;
	m = W0;
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		vec3 q = p - vec3((fk - 2.5) * 11.0 + (zw(fk) - 0.5) * 5.0, -3.0, (zw(fk + 7.0) - 0.5) * 16.0);
		q.xy = dreh(-(fk - 2.5) * 0.045) * q.xy;
		float h = mix(64.0, 20.0, abs(fk - 2.5) / 2.5) * (0.7 + 0.6 * zw(fk + 3.0));
		float s = max(sechseck(q.xz, 5.6), q.y - h - q.x * 0.35) - 1.4;
		s += (fbm(p / 5.0, 2) - 0.5) * 1.2;
		nimm(d, m, s, zw(fk + 15.0) > 0.5 ? W1 : W0);
	}
	float n = abs(fbm(p / 13.0, 2) - 0.38) * 26.0;
	nimm(d, m, max(d - 0.5, n - 0.35 + max(p.y - 34.0, 0.0) * 0.12 + max(8.0 - p.y, 0.0) * 0.3), W3);
	return d;
}

// ------------------------------------------------------------ Kristallberg: 0 Fels, 1/3 Violett, 2/3 Türkis, 1 helle Spitze
float kristallberg(vec3 p, out float m) {
	float fels = sd_ellipsoid(p - vec3(0.0, -8.0, 0.0), vec3(104.0, 44.0, 60.0)) + (fbm(p / 17.0, 3) - 0.45) * 12.0;
	float d = fels * 0.8;
	m = W0;
	for (int k = 0; k < 13; k++) {
		float fk = float(k);
		float u = (fk - 6.0) / 6.0;
		vec3 q = p - vec3(u * 80.0 + (zw(fk) - 0.5) * 12.0, 2.0, (zw(fk + 20.0) - 0.4) * 46.0 - (1.0 - abs(u)) * 12.0);
		q.xy = dreh(-u * 0.62 - (zw(fk + 40.0) - 0.5) * 0.2) * q.xy;
		q.yz = dreh((zw(fk + 60.0) - 0.5) * 0.35) * q.yz;
		q.xz = dreh(zw(fk + 80.0) * 3.0) * q.xz;
		float h = mix(215.0, 74.0, pow(abs(u), 0.8)) * (0.62 + 0.45 * zw(fk + 100.0));
		float r = 9.0 + h * 0.062 + zw(fk + 120.0) * 4.0;
		nimm(d, m, kristall6(q, h, r), q.y > h - r * 1.25 ? W3 : (zw(fk + 140.0) > 0.55 ? W2 : W1));
	}
	return d;
}

// ------------------------------------------------------------ Schwebender Fels: 0 Fels, 1/3 Moos, 2/3 Kristall, 1 Wurzeln
float schwebefels(vec3 p, out float m) {
	float b = 46.0 + zw(1.0) * 22.0;
	float tief = 48.0 + zw(2.0) * 34.0;
	float r = length(p.xz * vec2(1.0, 1.35));
	float t = clamp(-p.y / tief, 0.0, 1.0);
	float soll = b * pow(1.0 - t, 0.72) + (fbm(p / 14.0, 3) - 0.45) * 20.0;
	float d = max(max((r - soll) * 0.55, p.y + 2.0), -p.y - tief) * 0.9;
	m = W0;
	float moos = sd_ellipsoid(p - vec3(0.0, -3.0, 0.0), vec3(b * 1.02, 11.0 + 4.0 * zw(3.0), b * 0.76));
	for (int k = 0; k < 5; k++) {
		float fk = float(k);
		moos = smin(moos, sd_kugel(p - vec3((fk - 2.0) * b * 0.42, 2.0 + 3.0 * zw(fk + 4.0), b * 0.42), 8.0 + 4.0 * zw(fk + 9.0)), 6.0);
	}
	moos += (fbm(p / 3.0, 2) - 0.5) * 2.4;
	nimm(d, m, moos * 0.85, W1);
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		bool oben = k < 3;
		vec3 q = p - vec3(((oben ? fk - 1.0 : fk - 4.0) * 0.30 + (zw(fk + 21.0) - 0.5) * 0.25) * b, oben ? 0.0 : -tief * 0.42, b * 0.24);
		q.xy = dreh(-(oben ? fk - 1.0 : fk - 4.0) * (oben ? 0.3 : 0.28)) * q.xy;
		if (!oben) {
			q.y = -q.y;
		}
		nimm(d, m, kristall6(q, (oben ? 22.0 : 34.0) + 20.0 * zw(fk + 30.0), 4.2 + 2.0 * zw(fk + 36.0)), W2);
	}
	return d;
}

// ------------------------------------------------------------ Kristallgruppe: 0 Stein, 1/3 .. 2/3 Kristall, 1 Spitzen
float kristalle(vec3 p, out float m) {
	float d = sd_ellipsoid(p - vec3(0.0, -2.0, 0.0), vec3(17.0, 6.0, 11.0)) + (fbm(p / 4.0, 2) - 0.5) * 2.0;
	m = W0;
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		float u = (fk - 2.5) / 2.5;
		vec3 q = p - vec3(u * 11.0, -1.0, (zw(fk) - 0.4) * 9.0);
		q.xy = dreh(-u * 0.55 - (zw(fk + 4.0) - 0.5) * 0.25) * q.xy;
		q.xz = dreh(zw(fk + 8.0) * 3.0) * q.xz;
		float h = mix(44.0, 17.0, abs(u)) * (0.75 + 0.45 * zw(fk + 12.0));
		float r = 2.6 + h * 0.07;
		nimm(d, m, kristall6(q, h, r), q.y > h - r * 1.3 ? W3 : W2);
	}
	return d;
}

// ------------------------------------------------------------ Leuchtpilz: 1/3 Stiel, 2/3 Hut, 1 Tupfen
float pilz(vec3 p, out float m) {
	float d = 1e9;
	m = W1;
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float s = k == 0 ? 1.0 : 0.45 + 0.25 * zw(fk);
		vec3 q = (p - vec3(k == 0 ? 0.0 : (fk - 1.5) * 26.0, 0.0, k == 0 ? 0.0 : 6.0)) / s;
		float h = 27.0 + 8.0 * zw(fk + 3.0);
		float stiel = ast(q, vec3(0.0, -2.0, 0.0), vec3(1.5, h, 0.0), 4.8, 3.0);
		vec3 c = q - vec3(1.5, h, 0.0);
		float hut = smax(sd_ellipsoid(c, vec3(17.0, 14.0, 17.0)), -sd_ellipsoid(c + vec3(0.0, 9.0, 0.0), vec3(19.0, 11.0, 19.0)), 2.5);
		nimm(d, m, stiel * s, W1);
		nimm(d, m, hut * s, W2);
		for (int j = 0; j < 6; j++) {
			float a = float(j) * 1.15 + zw(fk) * 6.0;
			vec3 r = normalize(vec3(cos(a), 0.55 + 0.35 * sin(a * 2.7), 0.65 + 0.3 * sin(a)));
			nimm(d, m, (sd_kugel(c - r * vec3(17.0, 14.0, 17.0) * 0.96, 2.5)) * s, W3);
		}
	}
	return d;
}

// ------------------------------------------------------------ Drachenskelett: 0 Augenlicht, 1/3 Knochen, 2/3 Moos, 1 Kristall
vec3 rueckgrat(float u) {
	// u = 0 Schwanzspitze .. 1 Schädel
	return vec3(mix(-205.0, 118.0, u), 14.0 + 92.0 * pow(sin(clamp(u, 0.0, 1.0) * 2.35), 1.4) + 26.0 * smoothstep(0.82, 1.0, u), 0.0);
}

float skelett(vec3 p, out float m) {
	float knochen = 1e9;
	for (int k = 0; k < 22; k++) {
		float u = float(k) / 21.0;
		vec3 a = rueckgrat(u);
		vec3 b = rueckgrat(u + 1.0 / 21.0);
		float dick = mix(2.6, 8.2, sin(u * 2.6));
		if (k < 21) {
			knochen = smin(knochen, ast(p, a, b, dick * 0.62, dick * 0.62), 2.0);
		}
		// Wirbel mit runden Dornen
		knochen = smin(knochen, sd_kugel(p - a, dick), 3.0);
		vec3 dorn = normalize(vec3(-0.35, 1.0, 0.0));
		knochen = smin(knochen, ast(p, a, a + dorn * dick * 2.5, dick * 0.5, dick * 0.24), 2.0);
	}
	// Rippen: Bögen vom Rückgrat in den Boden, vorne und hinten
	for (int k = 0; k < 8; k++) {
		float fk = float(k);
		vec3 o = rueckgrat(0.42 + fk * 0.057);
		float r = o.y * 0.56;
		vec3 q = p - vec3(o.x + 4.0, o.y - r, 0.0);
		q.xz = dreh(0.62) * q.xz;
		q.xy = dreh(0.16) * q.xy;
		float ring = length(vec2(length(q.yz * vec2(1.0, 1.25)) - r, q.x)) - mix(4.4, 2.6, clamp(-q.y / r, 0.0, 1.0));
		knochen = smin(knochen, ring * 0.8, 2.5);
	}
	// Schädel, freundlich rund
	vec3 s = p - (rueckgrat(1.0) + vec3(24.0, 4.0, 0.0));
	s.xy = dreh(0.22) * s.xy;
	float kopf = sd_ellipsoid(s, vec3(30.0, 25.0, 24.0));
	kopf = smin(kopf, sd_ellipsoid(s - vec3(33.0, -7.0, 0.0), vec3(28.0, 13.5, 17.0)), 14.0);
	float kiefer = sd_ellipsoid(s - vec3(25.0, -25.0, 0.0), vec3(31.0, 6.5, 15.0));
	kiefer = smin(kiefer, sd_kugel(s - vec3(-3.0, -18.0, 0.0), 8.0), 7.0);
	float augen = sd_ellipsoid(s - vec3(9.0, 4.0, 20.0), vec3(9.5, 10.5, 12.0));
	kopf = smax(kopf, -augen, 3.0);
	kopf = smax(kopf, -sd_ellipsoid(s - vec3(53.0, -1.0, 9.0), vec3(4.0, 2.8, 6.0)), 1.5);
	for (int k = -1; k <= 1; k += 2) {
		float fk = float(k);
		vec3 h0 = vec3(-14.0, 17.0, fk * 13.0);
		vec3 h1 = h0 + vec3(-26.0, 17.0, fk * 6.0);
		vec3 h2 = h1 + vec3(-25.0, -1.0, fk * 3.0);
		kopf = smin(kopf, ast(s, h0, h1, 7.5, 5.2), 4.0);
		kopf = smin(kopf, ast(s, h1, h2, 5.2, 2.0), 3.0);
	}
	for (int k = 0; k < 5; k++) {
		float fk = float(k);
		kiefer = smin(kiefer, sd_ellipsoid(s - vec3(14.0 + fk * 9.0, -18.0, 12.5 - fk * 0.7), vec3(2.5, 4.4, 2.5)), 1.0);
	}
	knochen = min(knochen, min(kopf, kiefer));
	knochen += (fbm(p / 6.0, 2) - 0.5) * 1.2;
	float d = knochen;
	m = W1;
	nimm(d, m, sd_kugel(s - vec3(9.0, 3.0, 11.0), 5.0), W0);
	for (int k = 0; k < 9; k++) {
		float fk = float(k);
		vec3 c = rueckgrat(0.1 + 0.085 * fk);
		c.y = zw(fk) > 0.5 ? c.y : -4.0;
		vec3 q = p - c - vec3(0.0, 0.0, c.y < 0.0 ? 34.0 : 2.0);
		q.xy = dreh((zw(fk + 9.0) - 0.5) * 1.1) * q.xy;
		nimm(d, m, kristall6(q, 20.0 + 20.0 * zw(fk + 30.0), 4.0 + 2.5 * zw(fk + 40.0)), W3);
	}
	return d;
}

// ------------------------------------------------------------ Süßes
// Lutscher: 0 Stiel, 1/3 weiße Spirale, 2/3 Farbe, 1 Schleife
float lutscher(vec3 p, out float m) {
	float h = 58.0 + 26.0 * zw(1.0);
	float r = 20.0 + 5.0 * zw(2.0);
	float d = ast(p, vec3(0.0, -3.0, 0.0), vec3(0.0, h, 0.0), 2.3, 2.3);
	m = W0;
	vec3 q = p - vec3(0.0, h + r * 0.8, 0.0);
	q.xz = dreh(-0.22) * q.xz;
	float l = length(q.xy);
	float dreher = atan(q.y, q.x) / 6.2831853 * 2.0 - l / 9.5;
	float rille = cos(dreher * 6.2831853);
	float scheibe = sd_ellipsoid(q, vec3(r, r, 8.0)) - rille * 0.6;
	nimm(d, m, scheibe * 0.85, rille > 0.0 ? W2 : W1);
	float schleife = min(sd_ellipsoid(p - vec3(-6.0, h - 3.0, 3.0), vec3(6.0, 4.0, 2.5)), sd_ellipsoid(p - vec3(6.0, h - 3.0, 3.0), vec3(6.0, 4.0, 2.5)));
	nimm(d, m, min(schleife, sd_kugel(p - vec3(0.0, h - 3.0, 4.0), 2.8)), W3);
	return d;
}

// Zuckerstange: 1/3 weiß, 2/3 Streifen
float zuckerstange(vec3 p, out float m) {
	float h = 62.0;
	float r = 14.0;
	float s1 = ast(p, vec3(0.0, -4.0, 0.0), vec3(0.0, h, 0.0), 5.2, 5.2);
	vec3 q = p - vec3(r, h, 0.0);
	float bogen = length(vec2(length(q.xy) - r, q.z)) - 5.2;
	bogen = max(bogen, -q.y);
	float ende = ast(p, vec3(2.0 * r, h, 0.0), vec3(2.0 * r, h - 7.0, 0.0), 5.2, 5.2);
	float d = min(s1, min(bogen, ende));
	float lauf = p.y > h ? h + (3.14159 - atan(q.y, q.x)) * r : (p.x > r ? h + 3.14159 * r + h - p.y : p.y);
	float um = atan(p.z, p.y > h ? length(q.xy) - r : (p.x > r ? p.x - 2.0 * r : p.x));
	m = sin(lauf * 0.42 + um) > 0.1 ? W2 : W1;
	return d * 0.9;
}

float flamme(vec3 p) {
	return sd_ellipsoid(p - vec3(0.6 * sin(p.y * 0.5), 6.5, 0.0), vec3(3.6 * (1.0 - clamp(p.y / 26.0, 0.0, 0.8)), 8.5, 3.6)) * 0.7;
}

// Riesentorte: 0 Flammen, 1/3 Kuchen, 2/3 Sahne, 1 Kerzen und Kirschen
float torte(vec3 p, out float m) {
	float d = 1e9;
	m = W1;
	float y0 = 0.0;
	float winkel = atan(p.z, p.x);
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float r = 118.0 - fk * 33.0;
		float h = 62.0 - fk * 4.0;
		vec3 q = p - vec3(0.0, y0 + h * 0.5, 0.0);
		float stufe = sd_zylinder(q, h * 0.5 - 7.0, r - 7.0) - 7.0;
		// Cremestreifen in der Mitte der Stufe
		float band = smoothstep(4.5, 2.5, abs(q.y + 9.0));
		nimm(d, m, stufe - band * 1.8 + (fbm(p / 5.0, 2) - 0.5) * 1.4 * (1.0 - band), band > 0.5 ? W2 : W1);
		float wl = winkel * r;
		float nase = pow(0.5 + 0.5 * sin(wl / 5.6 + fk), 2.0) * mix(7.0, 27.0, 0.5 + 0.5 * sin(wl / 17.0 + fk * 2.0));
		nimm(d, m, smax(stufe - 3.4, (h * 0.5 - 9.0 - nase - q.y) * 0.7, 4.0), W2);
		// Sahnetupfen auf dem Rand, dazwischen Kirschen
		float n = round((r - 10.0) * 6.2831853 / 19.0);
		float a = (floor(winkel / 6.2831853 * n) + 0.5) / n * 6.2831853;
		vec3 c = p - vec3(cos(a) * (r - 10.0), y0 + h + 2.0, sin(a) * (r - 10.0));
		float tupf = sd_ellipsoid(c, vec3(9.0, 8.0, 9.0)) - 0.7 * sin(atan(c.z, c.x) * 6.0 + c.y);
		nimm(d, m, smin(tupf, sd_kugel(c - vec3(0.0, 7.5, 0.0), 3.6), 4.0) * 0.8, W2);
		if (k < 2) {
			float n2 = n / 3.0;
			float a2 = (floor(winkel / 6.2831853 * floor(n2)) + 0.5) / floor(n2) * 6.2831853;
			nimm(d, m, sd_kugel(p - vec3(cos(a2) * (r - 9.0), y0 + h + 13.0, sin(a2) * (r - 9.0)), 6.4), W3);
		}
		y0 += h;
	}
	for (int k = 0; k < 5; k++) {
		float fk = float(k) - 2.0;
		vec3 q = p - vec3(fk * 17.0, y0, 14.0 - abs(fk) * 9.0);
		float streif = sin(q.y * 0.6 + atan(q.z, q.x));
		nimm(d, m, sd_zylinder(q - vec3(0.0, 17.0, 0.0), 16.0, 3.4) - 0.8, streif > 0.2 ? W2 : W3);
		nimm(d, m, flamme(q - vec3(0.0, 37.0, 0.0)), W0);
	}
	return d;
}

// Ballon: 0 Schnur, 2/3 Hülle, 1 Knoten
float ballon(vec3 p, out float m) {
	float t = clamp((p.y + 5.0) / 34.0, 0.0, 1.0);
	float d = sd_ellipsoid(p - vec3(0.0, 22.0, 0.0), vec3(20.0 * mix(0.80, 1.0, smoothstep(0.0, 0.7, t)), 25.0, 20.0)) * 0.85;
	m = W2;
	nimm(d, m, sd_kegel(p - vec3(0.0, -4.5, 0.0), 2.6, 3.6, 1.2) - 0.5, W3);
	vec3 q = p - vec3(sin(p.y / 9.0) * 2.6 * smoothstep(-6.0, -24.0, p.y), 0.0, 0.0);
	nimm(d, m, max(length(q.xz) - 0.75, max(q.y + 5.0, -58.0 - q.y)) * 0.8, W0);
	return d;
}

// Törtchen: 0 Becher, 1/3 Kuchen, 2/3 Sahne, 1 Kirsche
float toertchen(vec3 p, out float m) {
	float w = atan(p.z, p.x);
	float d = sd_kegel(p - vec3(0.0, 13.0, 0.0), 13.0, 14.0, 20.0) - 1.2 - 0.8 * sin(w * 18.0);
	d *= 0.8;
	m = W0;
	nimm(d, m, sd_ellipsoid(p - vec3(0.0, 26.0, 0.0), vec3(22.0, 7.0, 22.0)), W1);
	float sahne = 1e9;
	for (int k = 0; k < 4; k++) {
		float fk = float(k);
		float r = 15.5 - fk * 4.2;
		float a = w + fk;
		sahne = smin(sahne, sd_torus(p - vec3(0.0, 32.5 + fk * 7.6 + 1.6 * sin(a), 0.0), vec2(max(r, 0.5), 6.2 - fk * 0.7)), 2.5);
	}
	sahne = smin(sahne, sd_ellipsoid(p - vec3(0.0, 38.0, 0.0), vec3(12.0, 15.0, 12.0)), 3.0);
	nimm(d, m, sahne, W2);
	nimm(d, m, sd_kugel(p - vec3(0.0, 64.0, 0.0), 6.2), W3);
	return d;
}

float szene(vec3 p, out float m) {
	m = W1;
	if (art == 0) {
		return vulkan(p, m);
	} else if (art == 1) {
		return nadeln(p, m);
	} else if (art == 2) {
		return kristallberg(p, m);
	} else if (art == 3) {
		return schwebefels(p, m);
	} else if (art == 4) {
		return kristalle(p, m);
	} else if (art == 5) {
		return pilz(p, m);
	} else if (art == 6) {
		return skelett(p, m);
	} else if (art == 7) {
		return lutscher(p, m);
	} else if (art == 8) {
		return zuckerstange(p, m);
	} else if (art == 9) {
		return torte(p, m);
	} else if (art == 10) {
		return ballon(p, m);
	}
	return toertchen(p, m);
}

float karte(vec3 p) {
	float m;
	return szene(p, m);
}

#include "res://shaders/hintergrund/werkzeug/raymarch.gdshaderinc"

void fragment() {
	vec2 pix0 = kachel_pos + UV * kachel_groesse - 0.5;
	vec3 summe = vec3(0.0);
	float deck = 0.0;
	int n = unterproben;
	vec3 l = normalize(LICHT);
	float groesse = max(welt.z, welt.w);
	for (int j = 0; j < n; j++) {
		for (int i = 0; i < n; i++) {
			vec2 w = welt_punkt(pix0 + (vec2(float(i), float(j)) + 0.5) / float(n));
			vec3 ro;
			vec3 rd;
			strahl(w, groesse * 1.5, ro, rd);
			float t = marsch(ro, rd, groesse * 3.0);
			if (t > 0.0) {
				vec3 p = ro + rd * t;
				vec3 nr = normale(p, 0.25);
				float mat;
				szene(p, mat);
				float nv = clamp(dot(nr, -rd), 0.0, 1.0);
				float dif = clamp((dot(nr, l) + umwickeln) / (1.0 + umwickeln), 0.0, 1.0);
				float sch = schatten(p + nr * 1.8, l, 1.8, groesse * 1.5, 5.0);
				float ao = verdeckung(p, nr, groesse * 0.10);
				float sheen = pow(1.0 - nv, 3.0) * smoothstep(-0.1, 0.7, nr.y) * mix(0.4, 1.0, sch);
				float blank = pow(max(dot(nr, normalize(l - rd)), 0.0), 34.0) * sch;
				float r = clamp(dif * sch * 0.85 + sheen * glanz + blank * glanz, 0.0, 1.0);
				float g = ao * (0.45 + 0.55 * clamp(nr.y * 0.5 + 0.5, 0.0, 1.0));
				summe += vec3(r, g, mat);
				deck += 1.0;
			}
		}
	}
	COLOR = vec4(deck > 0.0 ? summe / deck : vec3(0.0), deck / float(n * n));
}
