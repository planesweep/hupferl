shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Lava blubbert, gleich springt ein Feuerball: wachsende Glutblasen. "fort" geht von 0 bis 1.

#include "res://art/gegner/rauschen.gdshaderinc"

uniform vec4 orange : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform vec4 gelb : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform vec4 rot : source_color = vec4(0.85, 0.12, 0.06, 1.0);
uniform float fort = 0.0;

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 4.0, (1.0 - UV.y) * 2.4 - 0.5);      // y nach oben, Lava bei 0
	float schein = exp(-dot(p, p) * 1.3) * (0.3 + 0.8 * fort) * (1.0 - smoothstep(1.4, 2.0, abs(p.x))) * (1.0 - smoothstep(1.3, 1.9, p.y)) * smoothstep(-0.5, -0.1, p.y);
	vec3 c = orange.rgb * schein;
	float a = min(schein, 1.0) * 0.7;
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		float z = fract(TIME * 1.9 + f * 0.37);
		float gr = (0.18 + 0.30 * fort) * (0.5 + 0.6 * zufall(vec2(f, 2.0))) * smoothstep(0.0, 0.7, z) * (1.0 - smoothstep(0.88, 1.0, z)) + 0.001;
		vec2 m = vec2((zufall(vec2(f, 9.0)) - 0.5) * 1.8, 0.10 + 0.45 * z * fort);
		float d = length(p - m) / gr;
		float b = (1.0 - smoothstep(0.90, 1.0, d)) * smoothstep(0.02, 0.06, gr);
		vec3 k = mix(gelb.rgb * 1.9, orange.rgb * 1.3, smoothstep(0.1, 0.75, length(p - m - vec2(-0.3, 0.3) * gr) / gr));
		k = mix(k, rot.rgb, smoothstep(0.75, 1.0, d) * 0.7);
		c = mix(c, k, b);
		a = mix(a, 1.0, b);
	}
	COLOR = vec4(c, a);
}
