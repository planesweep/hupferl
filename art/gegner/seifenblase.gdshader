shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Schillernde Seifenblase: dünner Regenbogenfilm am Rand, Fensterlicht oben links, fast klare Mitte.

#include "res://art/gegner/rauschen.gdshaderinc"

uniform float wabbeln = 1.0;

vec3 film(float h) {
	return 0.62 + 0.38 * cos(6.28318 * (h + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.24;
	float w = atan(p.y, p.x);
	float r = length(p) * (1.0 + wabbeln * (0.022 * sin(w * 2.0 + TIME * 5.0) + 0.016 * sin(w * 3.0 - TIME * 7.0)));
	float fw = fwidth(r) * 1.4;
	float a = 1.0 - smoothstep(1.0 - fw, 1.0, r);
	float t = clamp(r, 0.0, 1.0);
	float dick = t * t * 1.3 + 0.35 * wolkig(p * 1.4 + vec2(TIME * 0.25, TIME * 0.18)) + 0.12 * p.y - TIME * 0.07;
	vec3 farbe = film(dick * 1.7);
	float saum = pow(t, 5.0);
	float rand = smoothstep(0.86, 0.97, t);
	float deck = 0.07 + 0.42 * saum + 0.40 * rand;
	vec3 c = mix(vec3(0.75, 0.92, 1.0), farbe, 0.35 + 0.6 * saum) * deck * 1.15;
	// Fensterlicht oben links und Widerschein unten rechts
	float bogen = smoothstep(0.075, 0.035, abs(t - 0.74)) * smoothstep(0.55, 0.25, abs(w + 2.25));
	float punkt = smoothstep(0.10, 0.05, length(p - vec2(-0.16, -0.70)));
	float unten = smoothstep(0.055, 0.025, abs(t - 0.82)) * smoothstep(0.42, 0.15, abs(w - 0.85));
	float g = max(max(bogen, punkt), unten * 0.55);
	c += vec3(1.35) * g;
	deck = max(deck, g);
	COLOR = vec4(c, deck) * a;
}
