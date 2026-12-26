// Sternblende für den Weg in den Geheimraum: ein runder Stern, der sich um die Figuren schließt und wieder öffnet
shader_type canvas_item;
render_mode unshaded;

uniform vec2 fenster = vec2(1280.0, 720.0);
uniform vec2 mitte = vec2(640.0, 360.0);
uniform float radius = 1.0;      // 0 = zu, 1 = ganz offen

void fragment() {
	vec2 p = UV * fenster - mitte;
	float w = atan(p.x, -p.y) + (1.0 - radius) * 1.4;
	float zacke = abs(fract(w / TAU * 5.0 + 0.5) - 0.5) * 2.0;
	float form = mix(1.0, 0.62, smoothstep(0.0, 1.0, zacke));
	float r = radius * length(fenster) * 1.75 * form;
	float a = smoothstep(r - 1.5, r + 1.5, length(p));
	float rand = smoothstep(r + 26.0, r, length(p)) * step(0.001, radius);
	COLOR = vec4(mix(vec3(0.028, 0.015, 0.09), vec3(1.0, 0.62, 0.05), rand * a), a);
}
