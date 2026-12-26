// Wasserströmung: sanft schimmerndes Band mit mitfließenden Strichen und Bläschen.
// Jede Zelle wird einmal gezeichnet; Rot der Zeichenfarbe = Richtung (1 rechts, 0 links),
// Grün/Blau = oben/unten geht die Strömung weiter, UV.x/UV.y = links/rechts geht sie weiter. Bereich welt.
// Im Finale (guss) ist es eine Rutsche: zäher Zuckerguss mit Streuseln, der am Boden entlang und über Stufen läuft.
// Alpha der Zeichenfarbe: 1 = eben, 0.75 = kommt von einer Stufe oben, 0.5 = läuft gleich hinunter, 0.25 = beides.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/farbe.gdshaderinc"
#include "res://shaders/welt/glitzer.gdshaderinc"

const float T = 48.0;
const float TEMPO = 76.0;   // Pixel je Sekunde

uniform bool guss = false;

varying vec2 welt;

void vertex() {
	welt = VERTEX;
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

vec4 zuckerguss(vec2 zl, float d, vec4 art, vec2 weiter) {
	float u = d > 0.0 ? zl.x : 1.0 - zl.x;          // 0 = hier kommt er her, 1 = da läuft er hin
	float y = (1.0 - zl.y) * T;                     // Höhe über dem Boden
	bool von_oben = art.a < 0.3 || (art.a > 0.6 && art.a < 0.9);
	bool hinunter = art.a < 0.6;
	float lauf = welt.x - d * TIME * TEMPO * 1.6;
	float h = 13.0 + 2.0 * sin(lauf * 0.075) + 1.3 * sin(lauf * 0.19 + 1.0);
	if (von_oben) h += 37.0 * (1.0 - smoothstep(0.0, 0.92, u));
	if (hinunter) h *= 1.0 - 0.75 * smoothstep(0.62, 1.0, u);
	bool her = d > 0.0 ? weiter.x > 0.5 : weiter.y > 0.5;
	bool hin = d > 0.0 ? weiter.y > 0.5 : weiter.x > 0.5;
	if (!her && !von_oben) h *= sqrt(smoothstep(0.0, 0.7, u));
	if (!hin && !hinunter) h *= sqrt(smoothstep(1.0, 0.3, u));
	float a = smoothstep(-0.8, 0.8, h - y);
	float t = clamp(y / max(h, 1.0), 0.0, 1.0);
	vec3 c = mix(vec3(0.95, 0.42, 0.66), vec3(1.0, 0.80, 0.90), smoothstep(0.0, 0.85, t));
	// Schlieren im Guss, Glanzkante oben
	c = mix(c, vec3(1.0, 0.93, 0.97), 0.55 * smoothstep(0.55, 1.0, sin(lauf * 0.05 + y * 0.35 + sin(lauf * 0.021) * 2.0)));
	c += 0.35 * smoothstep(3.2, 0.6, abs(h - y - 3.6)) * (0.6 + 0.4 * sin(lauf * 0.11));
	// Streusel schwimmen mit
	float seg = floor(lauf / 19.0);
	vec2 r = hash22(vec2(seg, floor(welt.y / T) + 3.0));
	vec2 q = vec2(lauf - (seg + 0.5) * 19.0, y - h * (0.35 + 0.35 * r.x));
	float w = r.y * 6.28;
	q = vec2(q.x * cos(w) + q.y * sin(w), q.y * cos(w) - q.x * sin(w));
	float st = length(vec2(max(abs(q.x) - 3.2, 0.0), q.y)) - 1.9;
	vec3 bunt = 0.62 + 0.38 * cos(6.28 * (r.x * 3.0 + vec3(0.0, 0.33, 0.67)));
	c = mix(c, bunt, smoothstep(0.6, -0.6, st) * step(0.25, r.y));
	return vec4(c, a);
}

void fragment() {
	float d = COLOR.r > 0.5 ? 1.0 : -1.0;
	vec2 zl = fract(welt / T);
	if (guss) {
		vec4 g = COLOR.b < 0.5 ? zuckerguss(zl, d, COLOR, UV) : vec4(0.0);
		COLOR = vec4(konst(g.rgb) * g.a, g.a);
	} else {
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
}
