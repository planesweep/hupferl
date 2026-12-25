shader_type canvas_item;
render_mode unshaded;
// Rauchfahne hinter der Kanonenkugel: weiche Wölkchen, die nach hinten (-x) kleiner und blasser werden.

#include "res://art/gegner/rauschen.gdshaderinc"

uniform vec4 hell : source_color = vec4(0.96, 0.95, 1.0, 1.0);
uniform vec4 dunkel : source_color = vec4(0.55, 0.54, 0.72, 1.0);

void fragment() {
	vec2 p = vec2((1.0 - UV.x) * 4.0, (UV.y - 0.5) * 2.0);      // x: 0 vorne, 4 hinten
	float a = 0.0;
	float l = 0.0;
	for (int i = 0; i < 6; i++) {
		float x = fract(float(i) / 6.0 + TIME * 0.85);
		float s = zufall(vec2(float(i), 3.0)) - 0.5;
		vec2 m = vec2(x * 3.7, s * 0.7 * x - 0.22 * x);
		float gr = mix(0.52, 0.26, x) * smoothstep(0.0, 0.12, x);
		vec2 q = p - m;
		float d = length(q) + (rausch(q * 5.0 + float(i) * 7.0) - 0.5) * 0.22;
		float b = (1.0 - smoothstep(gr * 0.45, gr + 0.001, d)) * (1.0 - x) * 0.80;
		l = mix(l, clamp(0.55 - q.y * 1.4, 0.0, 1.0), b);
		a = a + b * (1.0 - a);
	}
	COLOR = vec4(mix(dunkel.rgb, hell.rgb, l), a);
}
