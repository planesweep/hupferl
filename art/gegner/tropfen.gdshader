shader_type canvas_item;
render_mode unshaded;
// Wassertropfen (art 0) und Tintenblase (art 1): glänzende Tropfen mit heller Kante und Fensterlicht.

#include "res://art/gegner/rauschen.gdshaderinc"

uniform int art = 0;
uniform vec4 tief : source_color = vec4(0.10, 0.38, 0.90, 1.0);
uniform vec4 hell : source_color = vec4(0.55, 0.88, 1.0, 1.0);
uniform vec4 kante : source_color = vec4(0.85, 0.97, 1.0, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * 2.6;
	float r;
	if (art == 0) {
		// Tropfenform: oben spitz
		p.y -= 0.20;
		float oben = clamp(-p.y, 0.0, 1.5);
		r = length(vec2(p.x * (1.0 + 1.1 * oben * oben), p.y * (p.y < 0.0 ? 0.70 : 1.0)));
		r *= 1.0 + 0.04 * sin(TIME * 14.0 + p.y * 4.0);
	} else {
		float w = atan(p.y, p.x);
		r = length(p) * (1.0 + 0.055 * sin(w * 3.0 + TIME * 6.0) + 0.040 * sin(w * 5.0 - TIME * 8.5));
	}
	float rand = 0.94;
	float a = 1.0 - smoothstep(rand - fwidth(r) * 1.5, rand, r);
	float t = clamp(r / rand, 0.0, 1.0);
	vec3 n = normalize(vec3(p, 1.15 * sqrt(max(0.001, 1.0 - t * t))));
	// Licht fällt durch und sammelt sich unten rechts
	float durch = smoothstep(-0.2, 0.9, dot(n.xy, normalize(vec2(0.45, 0.85)))) * t;
	vec3 c = mix(tief.rgb, hell.rgb, durch * 0.75);
	c = mix(c, kante.rgb, smoothstep(0.80, 0.98, t) * 0.65);
	if (art == 1) {
		// wabernde Schlieren in der Tinte
		c = mix(c, hell.rgb, smoothstep(0.55, 0.80, wolkig(p * 1.7 + vec2(TIME * 0.8, -TIME))) * 0.55 * (1.0 - t));
	}
	float g1 = smoothstep(0.24, 0.15, length((p - vec2(-0.32, art == 0 ? -0.10 : -0.40)) * vec2(1.0, 0.8)));
	float g2 = smoothstep(0.12, 0.06, length(p - vec2(0.34, 0.42)));
	c = mix(c, vec3(1.6), g1 * 0.95);
	c = mix(c, vec3(1.2), g2 * 0.55);
	COLOR = vec4(c, a * (art == 0 ? 0.94 : 0.97));
}
