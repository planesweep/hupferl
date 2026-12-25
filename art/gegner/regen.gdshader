shader_type canvas_item;
render_mode unshaded;
// Nieselregen unter der Grummelwolke

#include "res://art/gegner/rauschen.gdshaderinc"

uniform vec4 farbe : source_color = vec4(0.62, 0.84, 1.0, 1.0);

void fragment() {
	vec2 p = UV;
	p.x += p.y * 0.06;
	float sp = floor(p.x * 6.0);
	float x = (fract(p.x * 6.0) - 0.5) / 6.0;
	float y = fract(p.y * 1.3 - TIME * (2.2 + zufall(vec2(sp, 1.0))) + zufall(vec2(sp, 5.0)));
	float d = length(vec2(x * 7.5, max(abs(y - 0.5) - 0.10, 0.0) * 1.4));
	float a = (1.0 - smoothstep(0.08, 0.17, d)) * smoothstep(0.0, 0.10, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	COLOR = vec4(mix(farbe.rgb, vec3(1.0), smoothstep(0.55, 0.62, y) * 0.6), a * 0.85);
}
