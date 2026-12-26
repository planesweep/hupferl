// ART 41 goldene Krone für alle, die jeden Geheimraum gefunden haben.
#include "res://tools/studio/sdf.gdshaderinc"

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
