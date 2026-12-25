shader_type canvas_item;
render_mode unshaded;
// Flauschige Feder mit Kiel und Fransen. Die Spitze zeigt nach oben.

#include "res://art/gegner/rauschen.gdshaderinc"

uniform vec4 aussen : source_color = vec4(1.0, 0.62, 0.22, 1.0);
uniform vec4 innen : source_color = vec4(1.0, 0.90, 0.62, 1.0);
uniform vec4 kiel : source_color = vec4(1.0, 0.97, 0.88, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.6, 2.3);
	p.x += 0.16 * p.y * p.y - 0.06;
	float t = clamp((p.y + 1.0) / 1.7, 0.0, 1.0);           // 0 = Spitze, 1 = Flaum unten
	float breit = 0.50 * pow(sin(3.14159 * pow(clamp(t, 0.001, 0.999), 0.62)), 0.75);
	// Fransen laufen schräg vom Kiel nach oben außen
	float s = p.y + abs(p.x) * 0.85;
	float franse = rausch(vec2(s * 17.0, sign(p.x) * 4.0)) * 0.7 + rausch(vec2(s * 40.0, 2.0)) * 0.3;
	float d = abs(p.x) - breit * (0.72 + 0.38 * franse);
	float fw = max(fwidth(d), 0.02);
	float a = 1.0 - smoothstep(-fw, fw, d);
	a *= step(-1.0, p.y) * step(p.y, 0.72);
	float weit = clamp(abs(p.x) / 0.45, 0.0, 1.0);
	vec3 c = mix(innen.rgb, aussen.rgb, smoothstep(0.75, 0.05, t) * 0.75 + weit * 0.35);
	c *= 0.80 + 0.35 * franse;
	c *= mix(1.10, 0.80, smoothstep(-0.4, 0.4, p.x));        // Licht von links
	float k = 1.0 - smoothstep(0.022, 0.022 + fw, abs(p.x) - 0.012 * t);
	k *= step(-0.80, p.y) * step(p.y, 1.05);
	c = mix(c, kiel.rgb, k);
	COLOR = vec4(c, max(a, k));
}
