// Gemeinsames für die Hintergründe der Geheimräume. Farben kommen in sRGB und werden hier linear gerechnet.
uniform vec2 ecke;        // linke obere Raumecke (Weltpixel)
uniform vec2 ursprung;    // linke obere Ecke der Fläche
uniform vec2 groesse;
uniform vec2 raum;        // Breite, Höhe bis zum Boden
uniform bool linear_raum = true;

vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 aus(vec3 c) { return linear_raum ? c : pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(1.0 / 2.2)); }

float z1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 z2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float rau(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z1(i), z1(i + vec2(1.0, 0.0)), f.x), mix(z1(i + vec2(0.0, 1.0)), z1(i + vec2(1.0, 1.0)), f.x), f.y);
}
