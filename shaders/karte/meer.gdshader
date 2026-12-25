// Meer rund um die Weltkarte: flach und türkis an der Küste, Schaumkanten, die ans Ufer laufen
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D daten : filter_linear, repeat_disable;   // G = Nähe zur Küste
uniform vec2 fenster = vec2(1280.0, 720.0);
uniform vec2 versatz = vec2(0.0);
uniform bool linear_raum = true;   // Forward+ mit HDR 2D rechnet linear, Compatibility (Fire TV) in sRGB

float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float rau(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
// Lichtnetz im Wasser: Abstand zu den Zellgrenzen
float netz(vec2 p, float t) {
	vec2 i = floor(p);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y));
		vec2 z = h2(c);
		float d = length(p - c - 0.5 - 0.36 * sin(t + z * 6.28));
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}

void fragment() {
	vec2 p = UV * fenster - versatz;
	vec2 q = vec2(p.x, p.y / 0.62);        // liegt flach, wie das Land
	vec2 uv = clamp(p / vec2(1280.0, 720.0), vec2(0.001), vec2(0.999));
	float k = (texture(daten, uv).g - 0.5) * 160.0;
	k -= length(p - clamp(p, vec2(0.0), vec2(1280.0, 720.0)));
	float n = rau(q / 26.0 + TIME * 0.12);
	float tief = smoothstep(2.0, -58.0, k + (n - 0.5) * 10.0);
	vec3 c = mix(vec3(0.36, 0.85, 0.86), vec3(0.15, 0.56, 0.84), tief);
	c = mix(c, vec3(0.11, 0.44, 0.76), smoothstep(0.35, 0.75, rau(q / 150.0 + 3.0)) * tief * 0.55);
	// Lichtnetz
	float l = netz(q / 46.0 + (n - 0.5) * 0.5, TIME * 0.7);
	c += vec3(0.22, 0.26, 0.24) * smoothstep(0.13, 0.0, l) * mix(0.75, 0.30, tief);
	// Schatten der Insel im Wasser
	c *= mix(1.0, 0.80, smoothstep(-20.0, 0.0, k));
	// Schaum: fester Rand und zwei Wellen, die ans Ufer laufen
	float s = smoothstep(-7.5, -4.5, k + (n - 0.5) * 7.0);
	float welle = sin(k * 0.30 - TIME * 1.1 + n * 3.0);
	s = max(s, smoothstep(0.86, 0.97, welle) * smoothstep(-34.0, -10.0, k) * 0.65 * smoothstep(0.25, 0.5, rau(q / 19.0 + 9.0)));
	c = mix(c, vec3(0.97, 1.0, 1.0), s * 0.92);
	// Glitzern: jede Zelle blinkt langsam und für sich
	vec2 z = floor(q / 38.0);
	vec2 r = h2(z);
	vec2 f = (q - (z + 0.2 + 0.6 * r) * 38.0) * vec2(1.0, 0.62);
	float g = pow(max(0.0, sin(TIME * (0.5 + r.x * 0.6) + r.y * 6.28)), 10.0);
	float stern = max(0.0, 1.0 - abs(f.x) / 7.0) * max(0.0, 1.0 - abs(f.y) / 1.3) + max(0.0, 1.0 - abs(f.y) / 7.0) * max(0.0, 1.0 - abs(f.x) / 1.3);
	c += vec3(1.0) * stern * g * step(0.55, r.y) * 0.9;
	COLOR = vec4(linear_raum ? pow(max(c, vec3(0.0)), vec3(2.2)) : c, 1.0);
}
