// Gemeinsames der Weltkarte. Einheiten = Bildpunkte bei 1280x720. x nach rechts, y nach oben, z zum Betrachter.
// Schräger Blick von oben: Bild-y = z * SN - y * CS

const float SN = 0.62;
const float CS = 0.7846;
const vec2 GRUND0 = vec2(-40.0, -60.0);     // linke obere Ecke der Grundfläche (x, z)
const vec2 GRUND = vec2(1360.0, 1340.0);

uniform sampler2D daten : filter_linear, repeat_disable;        // R = Abstand zum Weg, G = Fortschritt auf dem Weg (0 ... 25)

float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
vec4 h4(vec2 p) { vec4 q = fract(vec4(p.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099)); q += dot(q, q.wzxy + 33.33); return fract((q.xxyz + q.yzzw) * q.zywx); }
float rau(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return rau(p) * 0.55 + rau(p * 2.03 + 17.0) * 0.29 + rau(p * 4.1 + 31.0) * 0.16; }

// Nächster Bausch: x = Abstand / Radius der Zelle, y = Abstand zur Zellgrenze, z = Zufall
vec3 zellen(vec2 p) {
	vec2 i = floor(p);
	float a = 9.0;
	float b = 9.0;
	float z = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y));
		float d = length(p - c - 0.15 - 0.7 * h2(c + 5.0));
		if (d < a) { b = a; a = d; z = h1(c + 9.0); } else if (d < b) { b = d; }
	}
	return vec3(a, b - a, z);
}

vec2 d_uv(vec2 xz) { return (xz - GRUND0) / GRUND; }
float weg_abstand(vec2 xz) { return texture(daten, d_uv(xz)).r; }
float fortschritt(vec2 xz) { return texture(daten, d_uv(xz)).g; }

// Anteil jeder Welt (0 Wiese ... 6 Finale); Übergänge sind ausgefranst
void welten(vec2 xz, out float w[7]) {
	float f = fortschritt(xz) + (fbm(xz / 34.0) - 0.5) * 0.5;
	float g[8] = {-9.0, 3.5, 7.5, 11.5, 15.5, 19.5, 24.45, 99.0};
	for (int k = 0; k < 7; k++) {
		w[k] = smoothstep(g[k] - 0.16, g[k] + 0.16, f) * (1.0 - smoothstep(g[k + 1] - 0.16, g[k + 1] + 0.16, f));
	}
}

// Abstand zur Küste, positiv = Land
float kueste(vec2 xz) {
	return 80.0 + (rau(xz / 74.0) - 0.5) * 52.0 + (rau(xz / 27.0 + 7.0) - 0.5) * 13.0 - weg_abstand(xz);
}
