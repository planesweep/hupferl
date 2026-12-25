shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Warnung vor dem Feuersturm: pulsierendes Emaille-Schild mit lodernder Flamme, davor Pfeile nach links.
// Feld: x von -3.9 bis 1.6, y von -1.6 bis 1.6 in Schildradien.

#include "res://art/gegner/rauschen.gdshaderinc"

uniform vec4 rahmen : source_color = vec4(0.92, 0.20, 0.12, 1.0);
uniform vec4 creme : source_color = vec4(1.0, 0.95, 0.84, 1.0);
uniform vec4 orange : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform vec4 gelb : source_color = vec4(1.0, 0.82, 0.25, 1.0);

// Flammenform mit Spitze oben und rundem Fuß bei y = 0.55; über 0 = innen
float zunge(vec2 p, float breit) {
	float h = clamp((0.55 - p.y) / 1.25, 0.0, 1.0);
	return (breit * pow(1.0 - h, 0.85) * sqrt(clamp(h / 0.24, 0.0, 1.0)) - abs(p.x)) / breit;
}

void fragment() {
	vec2 p = vec2(mix(-3.9, 1.6, UV.x), mix(-1.6, 1.6, UV.y));
	float puls = 0.5 + 0.5 * sin(TIME * 18.0);
	float fw = fwidth(p.x) * 1.4;
	float r = length(p);
	// Schein ringsum
	float schein = exp(-r * r * 0.9) * (0.35 + 0.55 * puls) * (1.0 - smoothstep(1.2, 1.6, r));
	vec3 c = orange.rgb * schein;
	// Schild mit Wölbung
	float schild = 1.0 - smoothstep(1.0 - fw, 1.0, r);
	float licht = 1.0 - 0.20 * p.y - 0.12 * p.x;
	vec3 sc = creme.rgb * licht * mix(1.0, 0.86, smoothstep(0.55, 0.82, r));
	float wulst = clamp(1.0 - abs(r - 0.89) / 0.11, 0.0, 1.0);
	sc = mix(sc, rahmen.rgb * (0.70 + 0.55 * wulst) * licht * (1.0 + 0.7 * puls), smoothstep(0.78 - fw, 0.78, r));
	sc += vec3(0.7) * (1.0 - smoothstep(0.02, 0.06, abs(r - 0.90))) * (1.0 - smoothstep(0.2, 0.5, abs(atan(p.y, p.x) + 2.2)));
	// lodernde Flamme auf dem Schild
	float wank = (wolkig(vec2(p.x * 2.0, p.y * 2.2 + TIME * 4.0)) - 0.5) * 0.55 * smoothstep(-0.5, 0.6, -p.y);
	sc = mix(sc, orange.rgb * 1.5, smoothstep(0.0, 0.12, zunge(vec2(p.x + wank, p.y), 0.46)));
	sc = mix(sc, gelb.rgb * 1.9, smoothstep(0.0, 0.20, zunge(vec2(p.x + wank * 0.7, (p.y - 0.50) * 1.65 + 0.50), 0.25)));
	c = mix(c, sc, schild);
	// Pfeile wandern nach links
	float x = -p.x - 1.25;
	float q = fract((x - TIME * 2.6 + 0.75 * abs(p.y)) / 0.72) - 0.5;
	float pf = (1.0 - smoothstep(0.17 - fw, 0.17 + fw, abs(q))) * (1.0 - smoothstep(0.34 - fw, 0.34 + fw, abs(p.y)));
	pf *= smoothstep(0.0, 0.25, x) * (1.0 - smoothstep(1.0, 2.4, x));
	c = mix(c, orange.rgb * (1.3 + 0.7 * puls), pf);
	COLOR = vec4(c, max(max(schild, pf), schein * 0.7));
}
