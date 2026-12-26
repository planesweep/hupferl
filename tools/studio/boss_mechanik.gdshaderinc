// ART 50 Taktstein (weiß, wird im Spiel eingefärbt), 51 Hängezapfen mit sieben Mustern (j[0].z = Welt 0..6),
// 52 Geburtstagskerze (Bild 0 bis 3 brennt, 4 ist ausgepustet), 53 goldener Bilderrahmen für das Papabild.
#include "res://tools/studio/sdf.gdshaderinc"

#if ART == 50
float kissen(vec3 p, vec3 b, float r) {
	vec3 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

vec3 map(vec3 p) {
	vec3 t = vec3(kissen(p, vec3(0.78, 0.78, 0.42), 0.26), 1.0, 0.0);
	// Rille rundherum, vorne eine Note
	t.x += 0.035 * smoothstep(0.055, 0.0, abs(max(abs(p.x), abs(p.y)) - 0.60)) * step(0.0, p.z);
	vec3 q = p - vec3(0.0, 0.0, 0.42);
	float note = ell(q - vec3(-0.13, -0.24, 0.0), vec3(0.17, 0.13, 0.07));
	note = min(note, kissen(q - vec3(0.015, 0.05, 0.0), vec3(0.035, 0.30, 0.06), 0.03));
	note = min(note, kissen(q - vec3(0.13, 0.26, 0.0), vec3(0.14, 0.065, 0.06), 0.05));
	return uu(t, vec3(note, 2.0, 0.0));
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		return vec4(vec3(1.0), 0.7);
	}
	return vec4(vec3(0.74) * (0.94 + 0.10 * smoothstep(-0.7, 0.7, p.y)), 0.6);
}
#endif

#if ART == 51
vec3 map(vec3 p) {
	int welt = int(j[0].z + 0.5);
	float y = p.y;
	if (welt == 0) {          // Wiese: dicke Eichel mit Hütchen
		float d = ell(p - vec3(0.0, -0.22, 0.0), vec3(0.42, 0.62, 0.42));
		d = min(d, length(p - vec3(0.0, -0.84, 0.0)) - 0.07);
		vec3 t = vec3(d, 1.0, 0.0);
		float h = max(ell(p - vec3(0.0, 0.16, 0.0), vec3(0.54, 0.40, 0.54)), -(p.y - 0.10));
		t = uu(t, vec3(h, 2.0, 0.0));
		return uu(t, vec3(max(length(p.xz) - 0.08, abs(p.y - 0.66) - 0.22), 2.0, 0.0));
	}
	if (welt == 6) {          // Finale: Kirsche am Stiel
		vec3 t = vec3(length(p - vec3(0.0, -0.36, 0.0)) - 0.50, 1.0, 0.0);
		return uu(t, vec3(max(length(p.xz - vec2(0.10 * sin(y * 2.0), 0.0)) - 0.055, abs(p.y - 0.45) - 0.45), 2.0, 0.0));
	}
	if (welt == 3) {          // Wolken: Hagelkorn
		vec3 q = p - vec3(0.0, -0.20, 0.0);
		return vec3((length(q) - 0.56 - 0.07 * sin(q.x * 9.0) * sin(q.y * 8.0) * sin(q.z * 9.0)) * 0.7, 1.0, 0.0);
	}
	// Zapfen: oben breit, unten spitz, mit Wülsten
	float r = mix(-0.03, 0.56, pow(clamp((y + 0.95) / 1.75, 0.0, 1.0), 0.72));
	float wulst = welt == 5 ? 0.0 : 0.045 * sin(y * 11.0 + 2.0 * sin(atan(p.x, p.z) * 2.0));
	float rr = welt == 5 ? max(abs(p.x) * 0.92 + abs(p.z) * 0.55, abs(p.z) * 1.04 + abs(p.x) * 0.10) : length(p.xz);
	float d = max(rr - r - wulst * smoothstep(-0.95, -0.4, y), abs(y + 0.075) - 0.85) * 0.62 - 0.03;
	return vec3(d, 1.0, 0.0);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	int welt = int(j[0].z + 0.5);
	float y = p.y;
	if (welt == 0) {
		if (m == 2.0) {
			float s = abs(fract((p.x + p.y) * 5.0) - 0.5) + abs(fract((p.x - p.y) * 5.0) - 0.5);
			return vec4(mix(hex(0x6e4422), hex(0x9a6a34), smoothstep(0.2, 0.7, s)), 0.1);
		}
		return vec4(mix(hex(0xb8782a), hex(0xf0bc5a), smoothstep(-0.8, 0.2, y)), 0.75);
	}
	if (welt == 1) return vec4(mix(hex(0xe8fbff), hex(0x6cc4f4), smoothstep(-0.9, 0.7, y)), 0.95);
	if (welt == 2) return vec4(mix(hex(0xffd0b0), hex(0xe8685a), smoothstep(-0.9, 0.6, y + 0.12 * sin(p.x * 14.0))), 0.35);
	if (welt == 3) return vec4(mix(hex(0xb8c4f4), hex(0xffffff), smoothstep(-0.6, 0.4, y)), 0.85);
	if (welt == 4) {
		float k = smoothstep(0.050, 0.015, abs(fbm(p * 4.2) - 0.50));
		return vec4(mix(mix(hex(0x30222a), hex(0x64505a), smoothstep(-0.9, 0.7, y)), vec3(1.6, 0.62, 0.08), k * 0.9), 0.2);
	}
	if (welt == 5) return vec4(mix(hex(0xffb8ff), hex(0x9a4af0), smoothstep(-0.9, 0.6, y)), 0.95);
	return m == 2.0 ? vec4(hex(0x4f9a3a), 0.4) : vec4(mix(hex(0xb00c34), hex(0xff3a5a), smoothstep(-0.9, 0.2, y)), 0.95);
}
#endif

#if ART == 52
float flackern() {
	return j[0].z * 1.57;
}

vec3 map(vec3 p) {
	// gedrehte Kerze mit Zuckerguss-Tropfen, steht in einem Tupfen Sahne
	float d = length(p.xz) - 0.265;
	float w = atan(p.x, p.z);
	d += 0.020 * cos(w * 3.0 - p.y * 7.0);
	d = smax(d, abs(p.y + 0.32) - 0.82, 0.10);
	vec3 t = vec3(d * 0.85, 1.0, 0.0);
	float oben = 0.40 - 0.10 * (0.5 + 0.5 * sin(w * 4.0 + 1.0)) - 0.05 * sin(w * 7.0);
	float wachs = max(length(p.xz) - 0.295, max(oben - p.y, p.y - 0.53));
	t = su(t, vec3(wachs * 0.7 - 0.02, 2.0, 0.0), 0.03);
	float sahne = 1e3;
	for (int i = 0; i < 7; i++) {
		float a = TAU * float(i) / 7.0 + 0.3;
		sahne = smin(sahne, length(p - vec3(cos(a) * 0.31, -1.10, sin(a) * 0.31)) - 0.17, 0.05);
	}
	t = uu(t, vec3(sahne, 3.0, 0.0));
	t = uu(t, vec3(kapsel(p, vec3(0.0, 0.50, 0.0), vec3(0.02, 0.68, 0.0), 0.028, 0.024), 4.0, 0.0));
	if (j[0].z < 3.5) {
		float f = flackern();
		vec3 q = p - vec3(0.02, 0.86, 0.0);
		q.x -= (0.07 * sin(f) + 0.03) * max(q.y + 0.1, 0.0) * 1.6;
		float h = 1.0 + 0.10 * cos(f);
		float r = 0.175 * smoothstep(0.42 * h, -0.10, q.y) * smoothstep(-0.24, -0.02, q.y);
		t = uu(t, vec3(max(length(q.xz) - r, abs(q.y - 0.08) - 0.40) * 0.55, 5.0, 0.0));
	}
	return t;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 5.0) {
		float y = (p.y - 0.62) / 0.62;
		vec3 c = mix(vec3(1.0, 0.90, 0.55), vec3(1.0, 0.48, 0.06), smoothstep(0.15, 0.95, y));
		c = mix(c, vec3(1.0, 1.0, 0.92), smoothstep(0.15, 0.02, length(vec2(p.x * 1.4, (y - 0.30) * 0.5))));
		return vec4(c * 1.6, 2.0);
	}
	if (m == 4.0) {
		return vec4(hex(0x3a2a2a), 0.0);
	}
	if (m == 3.0) {
		return vec4(hex(0xfff6fa), 0.35);
	}
	if (m == 2.0) {
		return vec4(hex(0xfffaf2), 0.6);
	}
	float s = smoothstep(-0.15, 0.15, cos(atan(p.x, p.z) * 3.0 - p.y * 7.0));
	return vec4(mix(vec3(0.42), vec3(0.95), s), 0.55);
}
#endif

#if ART == 53
float kasten(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec3 map(vec3 p) {
	vec2 gr = vec2(0.80, 0.93);
	float a = kasten(p.xy, gr, 0.22);
	// dicker Rahmen mit Hohlkehle und Kugeln, dahinter ein Samttuch
	vec2 q = vec2(a, p.z);
	float leiste = length(q) - 0.135;
	leiste = smin(leiste, length(q - vec2(-0.13, 0.03)) - 0.055, 0.03);
	leiste = smax(leiste, -(length(q - vec2(-0.065, 0.155)) - 0.050), 0.03);
	vec3 t = vec3(leiste, 1.0, 0.0);
	vec2 e = vec2(abs(p.x), abs(p.y));
	t = su(t, vec3(length(vec3(e - gr + vec2(0.10), p.z - 0.05)) - 0.20, 1.0, 0.0), 0.06);
	t = uu(t, vec3(length(vec3(e - gr + vec2(0.10), p.z - 0.22)) - 0.085, 3.0, 0.0));
	// kleine Krone oben auf der Leiste
	vec3 k = p - vec3(0.0, gr.y + 0.10, 0.02);
	float zack = 0.10 + 0.13 * pow(abs(cos(k.x * 9.0)), 1.5);
	t = uu(t, vec3(max(max(abs(k.x) - 0.26, abs(k.z) - 0.05), max(-k.y - 0.02, k.y - zack)) * 0.7 - 0.02, 1.0, 0.0));
	t = uu(t, vec3(max(a, abs(p.z + 0.12) - 0.05), 2.0, 0.0));
	return t;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 2.0) {
		float r = length(p.xy * vec2(1.0, 0.85));
		return vec4(mix(hex(0x9a4ab8), hex(0x43206a), smoothstep(0.15, 1.0, r)) * (0.9 + 0.2 * fbm(p * 14.0)), 0.0);
	}
	if (m == 3.0) {
		return vec4(hex(0xff4a78), 0.9);
	}
	return vec4(mix(hex(0xd98a1e), hex(0xffd862), smoothstep(-0.05, 0.16, p.z)), 0.75);
}
#endif

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
