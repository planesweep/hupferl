shader_type canvas_item;
render_mode unshaded;
// Seifenblase: innen fast durchsichtig, am Rand schillernd, zwei Glanzlichter.

uniform float zeit_versatz = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = mod(TIME, 600.0) + zeit_versatz;
	float w = atan(p.y, p.x);
	p *= 1.06 + 0.022 * sin(w * 2.0 + t * 2.1) + 0.014 * sin(w * 3.0 - t * 1.6);
	float r = length(p);
	float kante = fwidth(r);
	float in_blase = 1.0 - smoothstep(1.0 - kante, 1.0 + kante, r);
	float rand = pow(clamp(r, 0.0, 1.0), 5.0);
	// Farbspiel dünner Seifenhaut
	float dick = r * r * 2.2 + 0.35 * sin(p.x * 2.6 + t * 0.7) + 0.30 * sin(p.y * 3.1 - t * 0.5);
	vec3 schiller = 0.55 + 0.45 * cos(TAU * (dick * 0.55 + vec3(0.0, 0.33, 0.67)));
	vec3 c = mix(vec3(0.60, 0.88, 1.0), schiller, 0.60);
	float a = 0.10 + 0.72 * rand;
	float g1 = smoothstep(0.26, 0.06, length((p - vec2(-0.42, -0.50)) * mat2(vec2(0.77, 0.64), vec2(-0.64, 0.77)) * vec2(0.62, 1.25)));
	float g2 = smoothstep(0.13, 0.03, length(p - vec2(0.44, 0.52)));
	c = mix(c, vec3(1.25), clamp(g1 + g2 * 0.7, 0.0, 1.0));
	a = max(a, max(g1 * 0.95, g2 * 0.55));
	COLOR = vec4(c, a * in_blase);
}
