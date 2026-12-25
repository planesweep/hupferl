// Papas Handschuh zum Winken (Ballon-Einlage). Handgelenk auf y = 0, Finger nach oben.
#include "res://tools/studio/sdf.gdshaderinc"

vec3 map(vec3 p) {
	float d = ell(p - vec3(0.0, 0.52, 0.0), vec3(0.36, 0.36, 0.19));
	for (int i = 0; i < 4; i++) {
		float w = (float(i) - 1.5) * 0.26;
		vec3 a = vec3(sin(w) * 0.30, 0.62 + 0.08 * cos(w), 0.0);
		float l = 0.38 - 0.05 * abs(float(i) - 1.6);
		d = smin(d, kapsel(p, a, a + vec3(sin(w) * l, cos(w) * l, 0.0), 0.115, 0.105), 0.06);
	}
	d = smin(d, kapsel(p, vec3(0.22, 0.42, 0.04), vec3(0.52, 0.60, 0.08), 0.120, 0.105), 0.08);
	vec3 r = vec3(d, 1.0, 0.0);
	r = uu(r, vec3(ring(p - vec3(0.0, 0.17, 0.0), 0.20, 0.090), 2.0, 0.0));
	r = uu(r, vec3(kapsel(p, vec3(0.0, -0.30, 0.0), vec3(0.0, 0.12, 0.0), 0.175, 0.175), 3.0, 0.0));
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == 3.0) {
		float s = step(0.5, fract(p.y * 5.0));
		return vec4(mix(hex(0x3a6ad8), hex(0xf4f6ff), s), 0.1);
	}
	float naht = 1.0 - 0.25 * smoothstep(0.02, 0.008, abs(abs(p.x) - 0.11)) * step(p.y, 0.62) * step(0.30, p.y) * step(0.0, p.z);
	return vec4(hex(0xffffff) * naht, 0.15);
}

vec3 kaemmen(vec3 p, float m) {
	return vec3(0.0, -1.0, 0.0);
}

float maske(float m) {
	return 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
