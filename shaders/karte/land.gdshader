// Das Land der Weltkarte: Glut pulsiert, Wolkenschatten ziehen darüber, gesperrte Welten liegen unter Nebel
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D daten : filter_linear, repeat_disable;   // R = Fortschritt auf dem Weg / 26, B = Abstand zum Weg / 160
uniform bool linear_raum = true;   // Forward+ mit HDR 2D rechnet linear, Compatibility (Fire TV) in sRGB
uniform float frei = 1.0;                                  // so viele Levels sind offen

float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float rau(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
vec2 h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }

// Wattebäusche: der höchste Ball gewinnt. x = Höhe (kleiner 0: Lücke), yz = Neigung
vec3 watte(vec2 p, float voll) {
	vec2 i = floor(p);
	vec3 bester = vec3(-1.0, 0.0, 0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y));
		vec2 z = h2(c);
		vec2 m = c + 0.5 + 0.30 * sin(TIME * 0.25 * (0.6 + z.x) + z * 6.28);
		float r = 0.50 + 0.34 * z.y + voll;
		if (r < 0.08) continue;
		vec2 d = (p - m) / r;
		float h = (1.0 - dot(d, d)) * r;
		if (h > bester.x) bester = vec3(h, d);
	}
	return bester;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (linear_raum) c.rgb = pow(max(c.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec2 p = UV * vec2(1280.0, 720.0);
	vec4 d = texture(daten, UV);
	float f = d.r * 26.0;
	// Glut der Vulkane
	float glut = smoothstep(0.45, 0.75, c.r - c.b) * smoothstep(15.4, 15.7, f) * (1.0 - smoothstep(19.4, 19.7, f)) * smoothstep(0.075, 0.10, d.b);
	c.rgb += vec3(0.30, 0.13, 0.0) * glut * (0.5 + 0.5 * sin(TIME * 1.6 + p.x * 0.03 + p.y * 0.05));
	// ziehende Wolkenschatten
	c.rgb *= 1.0 - 0.13 * smoothstep(0.54, 0.72, rau(p / 170.0 + vec2(-TIME * 0.045, 0.0)));
	// Nebel über allem, was noch gesperrt ist
	float zu = smoothstep(frei - 0.55, frei - 0.15, f + (rau(p / 26.0) - 0.5) * 0.35) * smoothstep(1.0, 0.72, d.b);
	float a = c.a;
	if (zu > 0.0) {
		vec3 grau = vec3(dot(c.rgb, vec3(0.3, 0.55, 0.15)));
		c.rgb = mix(c.rgb, mix(grau, vec3(0.62, 0.60, 0.82), 0.45), 0.62 * zu);
		vec2 q = vec2(p.x, p.y * 1.35) + vec2(TIME * 2.0, 0.0);
		float voll = (rau(q / 150.0 + 40.0) - 0.70) * 0.95 - (1.0 - zu) * 0.9;
		vec3 g = watte(q / 46.0, voll);
		vec3 k = watte(q / 19.0 + 7.0, voll * 0.6 - 0.10);
		float hoch = max(g.x, k.x * 0.55 + min(g.x, 0.0) * 1.5);
		vec2 neigung = g.yz * 0.75 + k.yz * 0.40 * step(0.0, k.x);
		float licht = clamp(0.66 - neigung.x * 0.30 - neigung.y * 0.52, 0.0, 1.0);
		float dicht = smoothstep(0.0, 0.10, hoch);
		vec3 wolke = mix(vec3(0.62, 0.60, 0.86), vec3(1.0, 0.99, 1.0), smoothstep(0.05, 0.85, licht));
		float neu = dicht * 0.93;
		a = max(c.a, neu);
		c.rgb = mix(c.rgb, wolke, c.a > 0.001 ? neu / max(a, 0.001) : 1.0);
	}
	COLOR = vec4(linear_raum ? pow(max(c.rgb, vec3(0.0)), vec3(2.2)) : c.rgb, a);
}
