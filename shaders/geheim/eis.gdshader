// Blankes Eis auf dem Boden: durchscheinend, mit Glanzstreifen, die beim Vorbeilaufen wandern
shader_type canvas_item;
render_mode unshaded;

uniform vec2 groesse = vec2(480.0, 18.0);
uniform bool linear_raum = true;

varying float welt_x;

void vertex() {
	welt_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

vec3 lin(vec3 c) { return linear_raum ? pow(c, vec3(2.2)) : c; }

void fragment() {
	vec2 p = UV * groesse;
	float r = 9.0;
	vec2 q = abs(p - groesse * 0.5) - groesse * 0.5 + r;
	float d = length(max(q, 0.0)) - r;
	float streif = sin(welt_x * 0.055 + p.y * 0.16) * 0.5 + 0.5;
	streif = smoothstep(0.62, 0.95, streif) * (0.55 + 0.45 * sin(welt_x * 0.013 + TIME * 0.7));
	vec3 c = mix(lin(vec3(0.62, 0.90, 1.0)), lin(vec3(0.24, 0.62, 0.92)), smoothstep(2.0, groesse.y, p.y));
	c = mix(c, vec3(1.1), max(streif * 0.75, smoothstep(5.0, 1.0, p.y) * 0.85));
	COLOR = vec4(c, smoothstep(0.7, -0.7, d) * 0.92);
}
