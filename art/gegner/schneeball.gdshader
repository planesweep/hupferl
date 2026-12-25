shader_type canvas_item;
render_mode unshaded;
// Schneeball: runde, körnige Kugel mit Glitzer, dreht sich im Flug.

#include "res://art/gegner/rauschen.gdshaderinc"

uniform vec4 licht : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 schatten : source_color = vec4(0.50, 0.58, 0.86, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * 2.3;
	float w = TIME * 5.0;
	mat2 d = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w)));
	vec2 q = d * p;
	float beule = (rausch(q * 2.6 + 7.0) - 0.5) * 0.10 + (rausch(q * 7.0) - 0.5) * 0.05;
	float r = length(p) - beule;
	float a = 1.0 - smoothstep(1.0 - fwidth(r) * 1.5, 1.0, r);
	vec3 n = vec3(p, sqrt(max(0.0, 1.0 - r * r)));
	n.xy += (vec2(rausch(q * 6.0), rausch(q * 6.0 + 9.0)) - 0.5) * 0.55;
	n = normalize(n);
	float l = clamp(dot(n, normalize(vec3(-0.42, -0.82, 0.62))) * 0.6 + 0.45, 0.0, 1.0);
	vec3 c = mix(schatten.rgb, licht.rgb, smoothstep(0.05, 0.80, l));
	c += pow(1.0 - n.z, 3.0) * 0.18 * schatten.rgb;
	float gl = step(0.93, zufall(floor(q * 7.0))) * step(0.4, l) * (1.0 - smoothstep(0.12, 0.38, length(fract(q * 7.0) - 0.5)));
	c += gl * (0.4 + 0.6 * sin(TIME * 11.0 + q.x * 20.0));
	COLOR = vec4(c, a);
}
