// Wasserströmung: sanft schimmerndes Band mit mitfließenden Strichen und Bläschen.
// Jede Zelle wird einmal gezeichnet; Rot der Zeichenfarbe = Richtung (1 rechts, 0 links),
// Grün/Blau = oben/unten geht die Strömung weiter, UV.x/UV.y = links/rechts geht sie weiter. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/farbe.gdshaderinc"
#include "res://shaders/welt/glitzer.gdshaderinc"

const float T = 48.0;
const float TEMPO = 76.0;   // Pixel je Sekunde

varying vec2 welt;

void vertex() {
	welt = VERTEX;
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

void fragment() {
	float d = COLOR.r > 0.5 ? 1.0 : -1.0;
	vec2 zl = fract(welt / T);
	float rand = 1.0;
	if (COLOR.g < 0.5) rand *= smoothstep(0.0, 0.35, zl.y);
	if (COLOR.b < 0.5) rand *= smoothstep(0.0, 0.35, 1.0 - zl.y);
	if (UV.x < 0.5) rand *= smoothstep(0.0, 0.5, zl.x);
	if (UV.y < 0.5) rand *= smoothstep(0.0, 0.5, 1.0 - zl.x);
	float pxw = max(fwidth(welt.x), 0.2);

	// im Takt der Strömung verschobene Koordinate
	float x = welt.x - d * TIME * TEMPO;
	// Grundschimmer
	float wel = sin(x * 0.045 + sin(welt.y * 0.08 + TIME * 0.7) * 1.6) * 0.5 + 0.5;
	float band = (0.06 + 0.06 * wel) * rand;
	vec4 erg = vec4(konst(vec3(0.55, 0.92, 1.0)) * band, band);

	// Strömungsstriche in Bahnen
	float bahn = floor(welt.y / 16.0);
	float yb = welt.y - (bahn + 0.5) * 16.0 - sin(x * 0.035 + bahn * 1.7) * 2.0;
	float px = x * d + bahn * 23.0;
	float seg = floor(px / 70.0);
	vec2 h = hash22(vec2(seg, bahn));
	float u = px - seg * 70.0 - h.x * 30.0;
	float laenge = 14.0 + h.y * 16.0;
	float s = u / laenge;
	if (s > 0.0 && s < 1.0 && fract(h.x * 7.31) > 0.45) {
		float dicke = 1.5 * sin(s * PI) + 0.2;
		float a = clamp((dicke - abs(yb)) / pxw + 0.5, 0.0, 1.0) * smoothstep(0.0, 0.3, s) * 0.5 * rand;
		erg = vec4(konst(vec3(0.9, 1.0, 1.0)) * a, a) + erg * (1.0 - a);
	}

	// Bläschen treiben mit
	float bx = x * d * 1.15 + 11.0;
	float bseg = floor(bx / 90.0);
	vec2 bh = hash22(vec2(bseg, floor(welt.y / T) + 7.0));
	vec2 bm = vec2((bseg + 0.2 + 0.6 * bh.x) * 90.0, (floor(welt.y / T) + 0.2 + 0.6 * bh.y) * T + sin(TIME * 2.0 + bseg) * 3.0);
	vec2 q = vec2(bx, welt.y) - bm;
	float r = 2.2 + bh.x * 1.6;
	float ring = clamp(0.5 - (abs(length(q) - r) - 0.55) / pxw, 0.0, 1.0);
	float glanz = exp(-dot(q + vec2(r * 0.35, r * 0.35), q + vec2(r * 0.35, r * 0.35)) / 0.7);
	float ba = max(ring * 0.75, glanz * 0.8) * rand * step(0.3, bh.y);
	erg = vec4(konst(vec3(0.92, 1.0, 1.0)) * ba, ba) + erg * (1.0 - ba);

	vec3 gerade = aus(erg.rgb / max(erg.a, 1e-4));
	COLOR = vec4(gerade * erg.a, erg.a);
}
