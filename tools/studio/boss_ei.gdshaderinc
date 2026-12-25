// ART 40 Osterei mit sieben Mustern (j[0].z = Welt 0..6), 41 goldene Krone für alle, die jedes Ei gefunden haben.
#include "res://tools/studio/sdf.gdshaderinc"

#if ART == 40
vec3 map(vec3 p) {
	// unten rund, oben etwas spitzer
	float r = 0.62 * (1.0 - 0.20 * p.y);
	float d = (length(vec3(p.x / r, p.y / 0.80, p.z / r)) - 1.0) * 0.52;
	return vec3(d, 1.0, 0.0);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	float w = atan(p.x, p.z);
	float y = p.y;
	int welt = int(j[0].z + 0.5);
	vec3 a = hex(0xffffff);
	vec3 b = a;
	float k = 0.0;
	if (welt == 0) {          // Wiese: Blümchen auf Grün
		a = mix(hex(0x4cc04a), hex(0xa4ea6a), smoothstep(-0.8, 0.8, y));
		vec2 q = vec2(fract(w * 1.3 + 0.5 * mod(floor(y * 2.6), 2.0)) - 0.5, (fract(y * 2.6) - 0.5) * 0.8);
		float bl = length(q) - 0.17 - 0.07 * cos(atan(q.y, q.x) * 5.0);
		b = mix(hex(0xffffff), hex(0xffc42e), smoothstep(0.10, 0.07, length(q)));
		k = smoothstep(0.02, -0.01, bl);
	} else if (welt == 1) {   // Schnee: Zickzack und Punkte
		a = mix(hex(0x5aa8f0), hex(0xc4ecff), smoothstep(-0.8, 0.8, y));
		float z = abs(fract(w * 1.6) - 0.5) * 0.28;
		k = smoothstep(0.050, 0.034, abs(abs(y) - 0.22 - z)) + smoothstep(0.10, 0.07, length(vec2(fract(w * 1.6 + 0.5) - 0.5, y * 1.6)));
		b = hex(0xffffff);
	} else if (welt == 2) {   // Wasser: Wellen
		a = mix(hex(0x1468b8), hex(0x3ad0e0), smoothstep(-0.8, 0.8, y));
		k = smoothstep(0.10, 0.05, abs(fract(y * 2.4 + 0.14 * sin(w * 5.0)) - 0.5));
		b = hex(0xfff0a0);
	} else if (welt == 3) {   // Wolken: Regenbogen
		a = 0.62 + 0.38 * cos(TAU * (y * 0.62 + 0.10 + vec3(0.0, 0.33, 0.67)));
		k = smoothstep(0.070, 0.050, abs(fract(y * 3.2) - 0.02));
	} else if (welt == 4) {   // Vulkan: Risse und Glut
		a = mix(hex(0x3a1c20), hex(0x7a2a1e), smoothstep(-0.8, 0.8, y));
		k = smoothstep(0.050, 0.015, abs(fbm(p * 4.6) - 0.50));
		b = vec3(1.6, 0.62, 0.08);
	} else if (welt == 5) {   // Drache: Schuppen
		vec2 q = vec2(w * 2.4 + 0.5 * mod(floor(y * 4.6), 2.0), y * 4.6);
		vec2 f = vec2(fract(q.x) - 0.5, fract(q.y));
		a = mix(hex(0xb03ad0), hex(0x6a1c9a), smoothstep(0.35, 0.62, length(vec2(f.x, f.y - 0.95) * vec2(1.1, 0.8))));
		k = smoothstep(0.16, 0.12, abs(y - 0.02));
		b = hex(0xffc42e);
	} else {                  // Finale: Torte mit Streuseln
		a = y > 0.12 + 0.10 * sin(w * 5.0) ? hex(0xff7ab8) : hex(0xffe2b0);
		vec3 z = floor(p * 6.0);
		vec3 f = fract(p * 6.0) - 0.5;
		k = smoothstep(0.20, 0.14, length(f)) * step(0.62, hash31(z));
		b = 0.60 + 0.40 * cos(TAU * (hash31(z + 5.0) + vec3(0.0, 0.33, 0.67)));
	}
	return vec4(mix(a, b, clamp(k, 0.0, 1.0)), 0.55);
}
#endif

#if ART == 41
vec3 map(vec3 p) {
	float r = length(p.xz);
	float w = atan(p.x, p.z);
	float z = abs(fract(w / TAU * 6.0) - 0.5) * 2.0;
	float hoch = 0.12 + 0.46 * pow(z, 1.3);
	float d = max(abs(r - 0.62 - 0.14 * max(p.y, 0.0)) - 0.045, max(p.y - hoch, -p.y - 0.22)) * 0.55 - 0.02;
	vec3 t = vec3(d, 1.0, 0.0);
	t = uu(t, vec3(ring(p + vec3(0.0, 0.20, 0.0), 0.63, 0.075), 1.0, 0.0));
	float s = TAU / 6.0;
	float ww = mod(w, s) - s * 0.5;
	// Kugeln auf den Zacken, Edelsteine im Reif
	float wz = mod(w + s * 0.5, s) - s * 0.5;
	t = uu(t, vec3(length(vec3(sin(wz) * r, p.y - 0.62, cos(wz) * r - 0.71)) - 0.090, 1.0, 0.0));
	t = uu(t, vec3(length(vec3(sin(ww) * r, p.y + 0.02, cos(ww) * r - 0.66)) - 0.095, 2.0, 0.0));
	return t;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		float i = floor(atan(p.x, p.z) / TAU * 6.0 + 6.0);
		return vec4(mod(i, 2.0) < 0.5 ? hex(0xff3a6a) : hex(0x38b8ff), 0.95);
	}
	return vec4(mix(hex(0xf0980c), hex(0xffdc4a), smoothstep(-0.3, 0.6, p.y)), 0.9);
}
#endif

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
