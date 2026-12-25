shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Feuerball mit züngelndem Schweif. Der Kopf sitzt bei x = 0, der Schweif zeigt nach -x.
// Das Feld ist 6.4 Kopfradien breit (-4.6 bis 1.8) und 3.6 hoch.

#include "res://art/gegner/rauschen.gdshaderinc"

uniform vec4 kern : source_color = vec4(1.0, 0.97, 0.75, 1.0);
uniform vec4 gelb : source_color = vec4(1.0, 0.80, 0.22, 1.0);
uniform vec4 orange : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform vec4 rot : source_color = vec4(0.85, 0.12, 0.06, 1.0);
uniform float schweif = 3.6;         // Länge in Kopfradien
uniform float hell = 1.0;

void fragment() {
	vec2 p = vec2(mix(-4.6, 1.8, UV.x), mix(-1.8, 1.8, UV.y));
	float t = clamp(-p.x / schweif, 0.0, 1.0);
	float n = wolkig(vec2(p.x * 0.85 + TIME * 6.5, p.y * 1.5 + 3.0));
	float n2 = wolkig(vec2(p.x * 1.9 + TIME * 9.0, p.y * 2.6 - TIME * 0.7));
	float y = p.y + (n - 0.5) * 1.1 * t + 0.10 * sin(p.x * 2.2 + TIME * 13.0) * t;
	float breit = 1.02 * pow(1.0 - t, 0.75);
	float d = p.x > 0.0 ? length(p) : abs(y) / max(breit, 0.02);
	// Wärme: innen hoch, nach außen und hinten kälter, vom Rauschen angeknabbert
	float w = 1.12 - d * 0.98 - t * 0.62 + (n2 - 0.5) * (0.35 + 0.95 * t);
	w -= smoothstep(0.80, 1.0, t) * 1.5;                     // Schweifende läuft sauber aus
	float a = smoothstep(0.02, 0.16, w);
	vec3 c = mix(rot.rgb, orange.rgb, smoothstep(0.06, 0.28, w));
	c = mix(c, gelb.rgb, smoothstep(0.30, 0.56, w));
	c = mix(c, kern.rgb, smoothstep(0.60, 0.92, w));
	c *= mix(1.15, 2.3, smoothstep(0.2, 0.9, w)) * hell;
	// weicher Schein ringsum, wird nur dazugezählt
	float r = length(vec2(max(p.x, 0.0) + min(p.x, 0.0) * 0.45, p.y));
	float schein = exp(-r * r * 1.35) * 0.50 * (1.0 - smoothstep(1.2, 1.8, abs(p.y))) * (1.0 - smoothstep(1.2, 1.8, p.x)) * smoothstep(-4.6, -3.0, p.x);
	COLOR = vec4(c * a + orange.rgb * schein * (1.0 - a * 0.7), max(a * 0.98, schein * 0.5));
}
