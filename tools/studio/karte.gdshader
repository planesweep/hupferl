// Weltkarte als Modell aus Plüsch und Knete: Gelände aus der Höhenkarte, darauf Bäume, Tannen, Korallen, Kristalle, Lutscher ...
shader_type canvas_item;
render_mode blend_disabled, unshaded;
#include "res://tools/studio/karte.gdshaderinc"

uniform sampler2D hoehe : filter_linear, repeat_disable;    // R Höhe, G Glut, B Küste
uniform vec4 kachel = vec4(0.0, 0.0, 1280.0, 720.0);        // Ausschnitt im Bild (x, y, b, h)
uniform vec4 torte = vec4(1206.0, 0.0, 40.0, 0.0);          // x, z, Radius der großen Torte
uniform vec4 muehle = vec4(0.0);

const vec3 LICHT = vec3(-0.50, 0.74, 0.45);
const float WASSER = 2.0;     // Wasserspiegel der Lagune

float gel(vec2 xz) { return texture(hoehe, d_uv(xz)).r - 20.0; }

float kugel(vec3 p, float r) { return length(p) - r; }
float kapsel(vec3 p, float h, float r) { p.y -= clamp(p.y, 0.0, h); return length(p) - r; }
float kegel(vec3 p, float h, float r) {
	vec2 q = vec2(length(p.xz), p.y);
	vec2 a = vec2(r, 0.0);
	vec2 b = vec2(0.0, h);
	vec2 e = b - a;
	vec2 v = q - a;
	float t = clamp(dot(v, e) / dot(e, e), 0.0, 1.0);
	float d = length(v - e * t);
	float innen = max(dot(v, normalize(vec2(e.y, -e.x))), -q.y);
	return innen < 0.0 ? max(innen, -d) : d;
}
float zylinder(vec3 p, float r, float h, float rund) {
	vec2 d = vec2(length(p.xz) - r + rund, abs(p.y - h * 0.5) - h * 0.5 + rund);
	return min(max(d.x, d.y), 0.0) + length(max(d, 0.0)) - rund;
}
float oktaeder(vec3 p, float r, float hoch) {
	p = abs(p);
	return (p.x + p.z + p.y * r / hoch - r) * 0.55;
}

// Ein Ding in einer Zelle des Rasters. Gibt Abstand und Material zurück.
// Material: 10 Stamm, 11 Laub, 12 Tanne, 13 Koralle, 14 Watte-Baum, 15 Fels, 16 Kristall, 17 Stiel, 18 Lutscher, 19 Pilz, 20 Blume, 21 Palme/Seegras
vec2 ding(vec3 p, vec2 zelle, float Z, out vec4 zufall) {
	zufall = h4(zelle + 71.0);
	vec2 c = (zelle + 0.5 + (zufall.xy - 0.5) * 0.55) * Z;
	float pd = weg_abstand(c);
	vec4 g = texture(hoehe, d_uv(c)) - vec4(20.0, 0.0, 64.0, 0.0);
	if (pd < 32.0 || g.b < 12.0 || g.g > 0.05) return vec2(1e3, 0.0);
	float w[7];
	welten(c, w);
	int b = -1;
	for (int k = 0; k < 7; k++) if (w[k] > 0.85) b = k;
	if (b < 0) return vec2(1e3, 0.0);
	// auf steilen Bergen wächst nichts
	if (b != 2 && (g.r > 46.0 || abs(gel(c + vec2(5.0, 0.0)) - gel(c - vec2(5.0, 0.0))) > 8.0)) return vec2(1e3, 0.0);
	vec3 q = p - vec3(c.x, g.r - 1.0, c.y);
	float s = mix(0.8, 1.25, zufall.z);
	vec2 e = vec2(1e3, 0.0);
	if (b == 0) {
		if (zufall.w < 0.62) {
			e = vec2(kapsel(q, 9.0 * s, 1.7), 10.0);
			float l = kugel(q - vec3(0.0, 16.0 * s, 0.0), 8.6 * s) - 0.9 * sin(q.x * 0.9) * sin(q.y * 0.9) * sin(q.z * 0.9);
			if (l < e.x) e = vec2(l, 11.0);
		} else if (zufall.w < 0.82) {
			e = vec2(kugel(q - vec3(0.0, 2.6, 0.0), 2.6), 20.0);
		}
	} else if (b == 1) {
		if (zufall.w < 0.66) {
			float t = kegel(q - vec3(0.0, 3.0, 0.0), 13.0 * s, 8.4 * s);
			t = min(t, kegel(q - vec3(0.0, 10.0 * s, 0.0), 11.5 * s, 6.6 * s));
			t = min(t, kegel(q - vec3(0.0, 17.0 * s, 0.0), 10.0 * s, 4.8 * s)) - 0.9;
			e = vec2(min(t, 1e3), 12.0);
			float st = kapsel(q, 4.0, 1.6);
			if (st < e.x) e = vec2(st, 10.0);
		}
	} else if (b == 2) {
		if (zufall.w < 0.44) {
			// Korallen: drei runde Finger
			float a = zufall.x * 6.28;
			float t = 1e3;
			for (int i = 0; i < 3; i++) {
				float f = a + float(i) * 2.1;
				vec3 r = q - vec3(cos(f) * 3.2, 0.0, sin(f) * 3.2);
				r.x -= r.y * cos(f) * 0.28;
				r.z -= r.y * sin(f) * 0.28;
				t = min(t, kapsel(r, 9.0 * s + float(i) * 2.0, 2.5));
			}
			e = vec2(t, 13.0);
		} else if (zufall.w < 0.56) {
			e = vec2(kugel((q - vec3(0.0, 3.0, 0.0)) * vec3(1.0, 1.4, 1.0), 6.0 * s) * 0.7, 15.0);
		}
	} else if (b == 3) {
		if (zufall.w < 0.40) {
			e = vec2(kapsel(q, 11.0 * s, 1.5), 17.0);
			float l = 1e3;
			l = min(l, kugel(q - vec3(0.0, 17.0 * s, 0.0), 6.6 * s));
			l = min(l, kugel(q - vec3(5.0, 14.5 * s, 1.0), 4.8 * s));
			l = min(l, kugel(q - vec3(-5.0, 14.5 * s, 1.0), 4.8 * s));
			if (l < e.x) e = vec2(l, 14.0);
		}
	} else if (b == 4) {
		if (zufall.w < 0.42) e = vec2(kugel((q - vec3(0.0, 2.0, 0.0)) * vec3(1.0, 1.35, 1.0), 6.4 * s) * 0.7, 15.0);
	} else if (b == 5) {
		if (zufall.w < 0.50) {
			float a = (zufall.x - 0.5) * 0.7;
			vec3 r = q;
			r.x -= r.y * a;
			float t = oktaeder(r - vec3(0.0, 9.0 * s, 0.0), 5.4 * s, 17.0 * s);
			r = q - vec3(5.5, 0.0, 2.0);
			r.x -= r.y * (a + 0.4);
			t = min(t, oktaeder(r - vec3(0.0, 5.0 * s, 0.0), 3.6 * s, 10.0 * s));
			e = vec2(t, 16.0);
		} else if (zufall.w < 0.66) {
			e = vec2(kapsel(q, 7.0 * s, 1.6), 17.0);
			vec3 r = (q - vec3(0.0, 8.0 * s, 0.0)) * vec3(1.0, 1.5, 1.0);
			float l = max(kugel(r, 6.4 * s), -r.y) * 0.7;
			if (l < e.x) e = vec2(l, 19.0);
		}
	} else {
		if (zufall.w < 0.55) {
			e = vec2(kapsel(q, 15.0 * s, 1.2), 17.0);
			vec3 r = q - vec3(0.0, 21.0 * s, 0.0);
			float l = length(vec2(max(length(r.xy) - 5.4 * s, 0.0), max(abs(r.z) - 0.8, 0.0))) - 1.2;
			if (l < e.x) e = vec2(l, 18.0);
		} else if (zufall.w < 0.72) {
			e = vec2(zylinder(q, 4.6 * s, 6.0, 1.0), 22.0);
			float l = kugel((q - vec3(0.0, 8.0, 0.0)) * vec3(1.0, 1.15, 1.0), 5.4 * s) * 0.85;
			if (l < e.x) e = vec2(l, 14.0);
		}
	}
	return e;
}

// Die große Torte im Finale: drei Stufen mit Guss und Kerzen
vec2 grosse_torte(vec3 p) {
	vec3 q = p - vec3(torte.x, gel(torte.xy) - 2.0, torte.y);
	float R = torte.z;
	if (length(q.xz) > R + 44.0) return vec2(length(q.xz) - R - 8.0, 0.0);
	vec2 e = vec2(1e3, 0.0);
	float w = atan(q.z, q.x);
	for (int i = 0; i < 3; i++) {
		float r = R * (1.0 - 0.29 * float(i));
		vec3 s = q - vec3(0.0, float(i) * 21.0, 0.0);
		float t = zylinder(s, r, 21.0, 2.0);
		if (t < e.x) e = vec2(t, 23.0);
		// Guss mit Nasen
		float nase = 5.0 + 3.6 * sin(w * (9.0 - float(i) * 2.0) + float(i));
		vec3 g = s - vec3(0.0, 21.0 - nase, 0.0);
		float u = zylinder(g, r + 1.6, nase + 2.2, 2.0);
		if (u < e.x) e = vec2(u, 24.0);
	}
	for (int i = 0; i < 5; i++) {
		float a = float(i) * 1.2566 + 0.4;
		vec3 k = q - vec3(cos(a) * R * 0.27, 64.0, sin(a) * R * 0.27);
		float t = kapsel(k, 11.0, 1.7);
		if (t < e.x) e = vec2(t, 25.0);
		t = kugel((k - vec3(0.0, 16.5, 0.0)) * vec3(1.0, 0.62, 1.0), 2.3) * 0.7;
		if (t < e.x) e = vec2(t, 26.0);
	}
	return e;
}

// Windmühle auf der Wiese
vec2 windmuehle(vec3 p) {
	vec3 q = (p - vec3(muehle.x, gel(muehle.xy) - 1.0, muehle.y)) / 1.55;
	if (length(q.xz) > 64.0) return vec2((length(q.xz) - 34.0) * 1.55, 0.0);
	float r = mix(9.0, 6.0, clamp(q.y / 30.0, 0.0, 1.0));
	vec2 e = vec2(max(length(q.xz) - r, max(q.y - 30.0, -q.y)) * 0.9, 27.0);
	float d = kegel(q - vec3(0.0, 29.0, 0.0), 11.0, 8.6);
	if (d < e.x) e = vec2(d, 28.0);
	vec3 f = q - vec3(0.0, 29.0, 9.6);
	for (int i = 0; i < 4; i++) {
		float a = float(i) * 1.5708 + 0.45;
		vec2 u = vec2(cos(a) * f.x + sin(a) * f.y, -sin(a) * f.x + cos(a) * f.y);
		float bl = length(max(abs(vec3(u.x - 11.0, u.y - 1.6, f.z)) - vec3(9.0, 2.5, 0.4), 0.0)) - 0.5;
		if (bl < e.x) e = vec2(bl, 29.0);
	}
	float nabe = kugel(f, 2.0);
	if (nabe < e.x) e = vec2(nabe, 28.0);
	return vec2(e.x * 1.55, e.y);
}

vec2 karte(vec3 p, out vec4 zufall) {
	zufall = vec4(0.0);
	float g = gel(p.xz);
	vec2 e = vec2((p.y - g) * 0.30, 1.0);
	if (p.y < 86.0) {
		const float Z = 27.0;
		vec2 m = floor(p.xz / Z);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec4 zf;
			vec2 d = ding(p, m + vec2(float(x), float(y)), Z, zf);
			if (d.x < e.x) { e = d; zufall = zf; }
		}
	}
	vec2 t = grosse_torte(p);
	if (t.x < e.x) { e = t; if (t.y == 0.0) e.y = 1.0; }
	t = windmuehle(p);
	if (t.x < e.x) { e = t; if (t.y == 0.0) e.y = 1.0; }
	return e;
}

vec3 normale(vec3 p) {
	vec4 z;
	vec2 e = vec2(0.45, 0.0);
	return normalize(vec3(karte(p + e.xyy, z).x - karte(p - e.xyy, z).x, karte(p + e.yxy, z).x - karte(p - e.yxy, z).x, karte(p + e.yyx, z).x - karte(p - e.yyx, z).x));
}

vec3 srgb(vec3 c) { return pow(c, vec3(2.2)); }

vec3 boden_farbe(vec3 p, vec3 n, float glut, out vec3 leuchten) {
	vec2 xz = p.xz;
	leuchten = vec3(0.0);
	float w[7];
	welten(xz, w);
	float f1 = fbm(xz / 30.0);
	float fein = rau(xz * 0.9) * 0.6 + rau(xz * 2.1) * 0.4;
	float steil = 1.0 - smoothstep(0.55, 0.86, n.y);
	vec3 c = vec3(0.0);
	c += w[0] * mix(mix(srgb(vec3(0.44, 0.74, 0.36)), srgb(vec3(0.68, 0.90, 0.48)), f1), srgb(vec3(0.55, 0.38, 0.22)), steil * 0.7);
	c += w[1] * mix(mix(srgb(vec3(0.86, 0.93, 1.0)), srgb(vec3(0.98, 0.99, 1.0)), f1), srgb(vec3(0.55, 0.68, 0.90)), steil * 0.75);
	c += w[2] * mix(srgb(vec3(0.97, 0.87, 0.60)), srgb(vec3(0.90, 0.76, 0.48)), f1);
	c += w[3] * mix(srgb(vec3(0.86, 0.78, 1.0)), srgb(vec3(1.0, 0.96, 1.0)), smoothstep(0.3, 0.9, n.y * 0.7 + f1 * 0.4));
	vec3 vk = mix(srgb(vec3(0.34, 0.24, 0.30)), srgb(vec3(0.52, 0.38, 0.42)), f1);
	c += w[4] * mix(vk, srgb(vec3(0.25, 0.16, 0.22)), steil * 0.6);
	vec3 dk = mix(srgb(vec3(0.42, 0.30, 0.64)), srgb(vec3(0.60, 0.44, 0.82)), f1);
	dk = mix(dk, srgb(vec3(0.28, 0.66, 0.64)), smoothstep(0.52, 0.66, fbm(xz / 22.0 + 50.0)) * (1.0 - steil) * 0.75);
	c += w[5] * mix(dk, srgb(vec3(0.30, 0.20, 0.46)), steil * 0.7);
	vec3 fk = mix(srgb(vec3(1.0, 0.72, 0.84)), srgb(vec3(1.0, 0.86, 0.92)), f1);
	vec4 st = h4(floor(xz / 5.5));
	vec2 sp = (fract(xz / 5.5) - 0.2 - 0.6 * st.xy) * mat2(vec2(cos(st.z * 6.3), sin(st.z * 6.3)), vec2(-sin(st.z * 6.3), cos(st.z * 6.3)));
	if (st.w < 0.42) fk = mix(fk, st.z < 0.25 ? srgb(vec3(1.0, 0.35, 0.5)) : (st.z < 0.5 ? srgb(vec3(1.0, 0.82, 0.2)) : (st.z < 0.75 ? srgb(vec3(0.3, 0.75, 1.0)) : vec3(1.0))), smoothstep(0.05, 0.0, max(abs(sp.x) - 0.22, abs(sp.y) - 0.07)));
	c += w[6] * mix(fk, srgb(vec3(0.62, 0.36, 0.22)), steil * 0.85);
	float summe = w[0] + w[1] + w[2] + w[3] + w[4] + w[5] + w[6];
	c /= max(summe, 0.01);
	// Lavarisse
	vec3 zv = zellen(xz / 21.0);
	float riss = w[4] * smoothstep(0.09, 0.02, zv.y) * smoothstep(0.45, 0.65, fbm(xz / 40.0 + 12.0)) * smoothstep(22.0, 40.0, weg_abstand(xz));
	float lava = max(glut, riss);
	c = mix(c, vec3(0.9, 0.16, 0.02), lava);
	leuchten += vec3(1.5, 0.42, 0.05) * lava * (0.75 + 0.5 * f1);
	// Strand
	float k = texture(hoehe, d_uv(xz)).b - 64.0;
	float strand = smoothstep(13.0, 3.0, k + (fein - 0.5) * 5.0) * (1.0 - w[3]) * (1.0 - w[6]) * smoothstep(13.5, 9.0, p.y);
	c = mix(c, mix(srgb(vec3(0.98, 0.88, 0.62)), srgb(vec3(0.46, 0.34, 0.42)), w[4] * 0.95 + w[5] * 0.7), strand * (1.0 - w[1] * 0.6));
	// Weg: heller Sand mit dunklerem Rand
	float pd = weg_abstand(xz) + (rau(xz / 5.0) - 0.5) * 2.6;
	vec3 wegf = mix(srgb(vec3(1.0, 0.93, 0.74)), srgb(vec3(0.93, 0.82, 0.60)), rau(xz / 6.0) * 0.7);
	wegf = mix(wegf, srgb(vec3(0.78, 0.86, 0.98)), w[1] * 0.45);
	wegf = mix(wegf, srgb(vec3(1.0, 0.90, 0.72)), w[3] * 0.3);
	c = mix(c, c * 0.62, smoothstep(12.5, 9.5, pd) * 0.75);
	c = mix(c, wegf, smoothstep(9.6, 8.0, pd));
	leuchten *= smoothstep(8.0, 11.0, pd);
	return c * (0.87 + 0.24 * fein);
}

vec3 ding_farbe(vec3 p, float mat, vec4 z, vec3 n, out vec3 leuchten) {
	leuchten = vec3(0.0);
	float fein = 0.86 + 0.26 * rau(p.xz * 1.4 + p.y * 1.7);
	vec3 c = vec3(0.6);
	if (mat < 10.5) c = srgb(vec3(0.55, 0.37, 0.24));
	else if (mat < 11.5) c = mix(srgb(vec3(0.25, 0.60, 0.26)), srgb(vec3(0.46, 0.78, 0.32)), z.x);
	else if (mat < 12.5) c = mix(srgb(vec3(0.16, 0.44, 0.38)), srgb(vec3(0.97, 0.99, 1.0)), smoothstep(0.35, 0.62, n.y + (z.x - 0.5) * 0.1));
	else if (mat < 13.5) c = z.x < 0.33 ? srgb(vec3(1.0, 0.45, 0.50)) : (z.x < 0.66 ? srgb(vec3(1.0, 0.66, 0.25)) : srgb(vec3(0.78, 0.45, 0.95)));
	else if (mat < 14.5) c = z.x < 0.4 ? srgb(vec3(1.0, 0.72, 0.86)) : (z.x < 0.7 ? srgb(vec3(0.72, 0.80, 1.0)) : srgb(vec3(1.0, 0.95, 0.99)));
	else if (mat < 15.5) c = mix(srgb(vec3(0.42, 0.34, 0.40)), srgb(vec3(0.60, 0.52, 0.52)), z.x);
	else if (mat < 16.5) {
		c = z.x < 0.36 ? srgb(vec3(0.35, 0.92, 0.95)) : (z.x < 0.7 ? srgb(vec3(1.0, 0.48, 0.86)) : srgb(vec3(0.72, 0.48, 1.0)));
		leuchten = c * 0.28;
		fein = 1.0;
	}
	else if (mat < 17.5) c = srgb(vec3(0.97, 0.94, 0.90));
	else if (mat < 18.5) {
		float a = z.x;
		c = a < 0.3 ? srgb(vec3(1.0, 0.38, 0.55)) : (a < 0.6 ? srgb(vec3(0.35, 0.75, 1.0)) : srgb(vec3(1.0, 0.78, 0.25)));
		c = mix(c, vec3(0.95), step(0.5, fract(p.x * 0.17 + p.y * 0.12)) * 0.8);
	}
	else if (mat < 19.5) { c = z.x < 0.5 ? srgb(vec3(0.36, 0.95, 0.88)) : srgb(vec3(1.0, 0.62, 0.92)); leuchten = c * 0.35; }
	else if (mat < 20.5) c = z.x < 0.3 ? srgb(vec3(1.0, 0.45, 0.55)) : (z.x < 0.6 ? srgb(vec3(1.0, 0.86, 0.3)) : srgb(vec3(0.98, 0.98, 1.0)));
	else if (mat < 22.5) c = srgb(vec3(0.72, 0.46, 0.30));
	else if (mat < 23.5) c = mix(srgb(vec3(0.93, 0.72, 0.46)), srgb(vec3(0.62, 0.36, 0.22)), smoothstep(0.35, 0.5, abs(fract(p.y / 10.5) - 0.5)));
	else if (mat < 24.5) c = srgb(vec3(1.0, 0.70, 0.84));
	else if (mat < 25.5) c = mix(srgb(vec3(1.0, 0.98, 0.94)), srgb(vec3(0.95, 0.32, 0.42)), step(0.5, fract(p.y * 0.22 + p.x * 0.12)));
	else if (mat < 26.5) { c = vec3(1.0, 0.75, 0.25); leuchten = vec3(1.4, 0.75, 0.2); }
	else if (mat < 27.5) c = srgb(vec3(0.97, 0.93, 0.85));
	else if (mat < 28.5) c = srgb(vec3(0.86, 0.33, 0.28));
	else c = srgb(vec3(0.90, 0.80, 0.62));
	return c * fein;
}

float schatten(vec3 p, vec3 l) {
	float s = 1.0;
	float t = 1.6;
	vec4 z;
	for (int i = 0; i < 34; i++) {
		float d = karte(p + l * t, z).x;
		s = min(s, 9.0 * d / t);
		if (s < 0.02 || t > 150.0) break;
		t += clamp(d, 1.0, 9.0);
	}
	return clamp(s, 0.0, 1.0);
}

void fragment() {
	vec2 px = kachel.xy + UV * kachel.zw;
	vec3 ziel = normalize(vec3(0.0, -SN, -CS));
	// Start hoch über dem Gelände
	float y0 = 150.0;
	vec3 o = vec3(px.x, y0, (px.y + y0 * CS) / SN);
	float t = 0.0;
	float tmax = (y0 + 13.0) / SN;
	vec4 z;
	vec2 e = vec2(0.0);
	bool hit = false;
	for (int i = 0; i < 420; i++) {
		e = karte(o + ziel * t, z);
		if (e.x < 0.04) { hit = true; break; }
		t += max(e.x, 0.05);
		if (t > tmax) break;
	}
	vec3 l = normalize(LICHT);
	vec3 p = o + ziel * t;
	vec2 grund = vec2(px.x, px.y / SN);          // Punkt auf Höhe 0
	float w[7];
	welten(grund, w);
	vec4 g0 = texture(hoehe, d_uv(grund)) - vec4(20.0, 0.0, 64.0, 0.0);
	float lagune = smoothstep(0.3, 0.7, w[2]);
	vec3 aus = vec3(0.0);
	float deckung = 0.0;
	if (hit && p.y > -11.5) {
		vec3 n = normale(p);
		vec3 leuchten;
		vec3 c;
		if (e.y < 5.0) c = boden_farbe(p, n, texture(hoehe, d_uv(p.xz)).g, leuchten);
		else c = ding_farbe(p, e.y, z, n, leuchten);
		float s = schatten(p + n * 0.8, l);
		float ndl = dot(n, l);
		float licht = clamp(ndl * 0.62 + 0.38, 0.0, 1.0) * mix(0.30, 1.0, s);
		float ao = 0.0;
		vec4 zz;
		for (int i = 1; i <= 4; i++) {
			float h = float(i) * 3.2;
			ao += max(0.0, h - karte(p + n * h, zz).x) / h;
		}
		ao = 1.0 - clamp(ao * 0.20, 0.0, 0.75);
		vec3 warm = vec3(1.30, 1.18, 1.0);
		vec3 kuehl = vec3(0.50, 0.50, 0.80);
		float rand = pow(1.0 - clamp(dot(n, -ziel), 0.0, 1.0), 3.0);
		aus = c * (warm * licht + kuehl * 0.62 * ao * (0.6 + 0.4 * n.y)) * mix(0.75, 1.0, ao) + c * rand * 0.35 + leuchten;
		if (e.y > 15.5 && e.y < 16.5) aus += vec3(0.7) * pow(max(dot(reflect(ziel, n), l), 0.0), 18.0);
		// unter dem Meeresspiegel ausblenden, dort malt das Spiel das Wasser
		deckung = smoothstep(-4.5, -1.5, p.y);
		// Lagune: türkises Wasser über dem Sand
		if (p.y < WASSER && lagune > 0.0) {
			float tief = clamp((WASSER - p.y) / 9.0, 0.0, 1.0);
			vec3 wasser = mix(srgb(vec3(0.62, 0.95, 0.90)), srgb(vec3(0.20, 0.74, 0.86)), tief);
			vec3 zw = zellen(grund / 17.0 + rau(grund / 20.0));
			wasser += vec3(0.25, 0.32, 0.3) * smoothstep(0.10, 0.0, zw.y) * (1.0 - tief * 0.6);
			aus = mix(aus, wasser * (0.72 + 0.4 * s), mix(0.0, 0.78, smoothstep(0.0, 0.25, tief)) * lagune);
			deckung = max(deckung, smoothstep(-13.0, -7.5, p.y) * lagune);
			deckung = max(deckung, smoothstep(-2.0, 9.0, g0.b) * lagune);
		}
	}
	aus = pow(clamp(aus, vec3(0.0), vec3(1.0)), vec3(1.0 / 2.2));
	COLOR = vec4(aus, deckung);
}
