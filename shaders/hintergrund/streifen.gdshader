shader_type canvas_item;
render_mode unshaded;
// Hügelstreifen aus Lichtkanälen (R direktes Licht, G Umgebung, B Farbton, A Deckung).
// Erst hier bekommen die Formen Farbe, Licht der Tageszeit, Filzstruktur, hellen Rand und Dunst.

#include "res://shaders/hintergrund/gemeinsam.gdshaderinc"

uniform sampler2D kanaele : repeat_enable, filter_linear_mipmap;
uniform sampler2D struktur : repeat_enable, filter_linear_mipmap;
uniform vec2 rect_groesse = vec2(1280.0, 400.0);
uniform float versatz = 0.0;
uniform float periode = 2048.0;
uniform float welt_hoehe = 400.0;

uniform vec3 farbe_a = vec3(0.37, 0.75, 0.33);
uniform vec3 farbe_b = vec3(0.56, 0.83, 0.41);
uniform vec3 sonne = vec3(1.0, 0.95, 0.85);
uniform vec3 himmel = vec3(0.55, 0.65, 0.95);
uniform vec3 rand_farbe = vec3(1.0, 0.98, 0.85);
uniform vec3 dunst = vec3(0.8, 0.9, 1.0);
uniform float licht = 1.1;
uniform float umgebung = 0.55;
uniform float rand_staerke = 0.45;
uniform float rand_breite = 3.0;
uniform float dunst_oben = 0.2;
uniform float dunst_unten = 0.45;
uniform float dunst_hoehe = 260.0;
uniform float struktur_staerke = 0.14;
uniform float struktur_skala = 96.0;
uniform float leuchten_b = 0.0;      // Farbton 1 leuchtet (Lava-Risse)
uniform float kaustik = 0.0;
uniform vec3 kaustik_farbe = vec3(0.8, 1.0, 1.0);

// Wasser-Lichtflecken: Abstand zum nächsten wandernden Zellpunkt (0 in der Mitte, hell zum Rand)
float kaustik_zelle(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = zufall2(i + g);
			o = 0.5 + 0.42 * sin(t * (0.6 + o * 0.5) + 6.2831 * o);
			d1 = min(d1, length(g + o - f));
		}
	}
	return d1;
}

void fragment() {
	vec2 lp = UV * rect_groesse;
	float wx = lp.x + versatz;
	vec2 tex = vec2(textureSize(kanaele, 0));
	float u = wx / periode;
	// senkrecht nicht umbrechen (der Sampler wiederholt beide Achsen): oben im leeren Rand bleiben
	float v = clamp(lp.y / welt_hoehe, 2.0 / tex.y, 1.0 - 2.0 / tex.y);
	vec4 k = texture(kanaele, vec2(u, v));
	if (k.a < 0.003) {
		discard;
	}
	vec3 alb = lin(mix(farbe_a, farbe_b, k.b));
	vec3 s = texture(struktur, vec2(wx, lp.y) / struktur_skala).rgb;
	alb *= 1.0 + (s.r - 0.5) * 2.0 * struktur_staerke;
	float direkt = k.r / 0.85;
	vec3 c = alb * (lin(sonne) * direkt * licht + lin(himmel) * (0.12 + k.g) * umgebung);
	if (leuchten_b > 0.0) {
		c += lin(farbe_b) * leuchten_b * smoothstep(0.55, 1.0, k.b) * (0.8 + 0.2 * sin(TIME * 1.3 + wx * 0.01));
	}
	// heller Randschein an der Oberkante (zum Licht hin)
	float oben = texture(kanaele, vec2(u - rand_breite * 0.35 / periode, v - rand_breite / welt_hoehe)).a;
	c += lin(rand_farbe) * (1.0 - oben) * rand_staerke * (0.6 + 0.4 * direkt);
	if (kaustik > 0.0) {
		// nur in wandernden Flecken sichtbar (große Flecken, darum verzweigt die GPU einheitlich)
		vec2 fp = vec2(wx, lp.y) / 520.0 + vec2(TIME * 0.006, 0.0);
		float flecken = smoothstep(0.42, 0.72, texture(struktur, fp).b);
		if (flecken > 0.001) {
			// zwei gegeneinander wandernde Zellschichten, das Minimum ergibt ein weiches, unregelmäßiges Lichtnetz
			vec2 kp = vec2(wx, lp.y) / 30.0;
			kp += 0.3 * vec2(sin(kp.y * 1.3 + TIME * 0.8), sin(kp.x * 1.5 - TIME * 0.7));
			float z = min(kaustik_zelle(kp, TIME * 0.6), kaustik_zelle(kp * 0.8 + vec2(3.1, 1.7), -TIME * 0.5));
			float n = pow(clamp(z / 0.62, 0.0, 1.0), 3.5) * 1.6;
			c += lin(kaustik_farbe) * n * flecken * kaustik * (0.3 + 0.7 * direkt)
					* (1.0 - smoothstep(0.0, 260.0, lp.y) * 0.7);
		}
	}
	float h = mix(dunst_oben, dunst_unten, smoothstep(0.0, dunst_hoehe, lp.y));
	c = mix(c, lin(dunst), h);
	COLOR = vec4(ausgabe(c), k.a);
}
