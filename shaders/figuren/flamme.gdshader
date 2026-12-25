shader_type canvas_item;
render_mode unshaded;
// Feuer-Chili: weiche Flammen, die um die Figur hochzüngeln. Werte über 1 leuchten.

float zufall(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rausch(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1.0, 0.0)), f.x), mix(zufall(i + vec2(0.0, 1.0)), zufall(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.66)) * vec2(2.0, 2.5);
	float t = mod(TIME, 200.0);
	float n = rausch(vec2(p.x * 3.2, p.y * 2.2 + t * 2.6)) * 0.65 + rausch(vec2(p.x * 6.5 + 9.0, p.y * 4.5 + t * 4.2)) * 0.35;
	float hoch = max(-p.y, 0.0);
	p.x += (n - 0.5) * 0.35 * hoch;
	float r = length(vec2(p.x * (1.10 + 0.45 * hoch), p.y > 0.0 ? p.y * 1.45 : p.y * 0.70));
	float f = 0.80 - r + (n - 0.5) * (0.35 + 0.75 * hoch);
	float a = smoothstep(0.0, 0.22, f);
	vec3 c = mix(vec3(1.0, 0.13, 0.02), vec3(1.0, 0.42, 0.05), smoothstep(0.05, 0.25, f));
	c = mix(c, vec3(1.0, 0.80, 0.25), smoothstep(0.22, 0.52, f));
	COLOR = vec4(c * 1.25, a * 0.72 * smoothstep(1.0, 0.75, length((UV - 0.5) * 2.0)));
}
