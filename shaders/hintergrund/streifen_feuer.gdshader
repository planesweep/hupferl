shader_type canvas_item;
render_mode unshaded;
// Hügelstreifen für Vulkan, Drachenwelt und Finale, aus Lichtkanälen (R direktes Licht, G Umgebung, B Farbton,
// A Deckung). Wie streifen.gdshader, aber B über 0.7 ist der Zierstoff der Welt: Glut, Kristall oder Sahne.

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

uniform vec3 a = vec3(0.4);           // Stein dunkel und hell
uniform vec3 b = vec3(0.6);
uniform vec3 zier = vec3(1.0);        // Zierstoff
uniform float leuchten = 0.0;         // Eigenleuchten des Zierstoffs
uniform vec3 tal = vec3(1.0, 0.4, 0.1);
uniform float tal_staerke = 0.0;      // Schein, der aus den Tälern aufsteigt
uniform float fluss = 0.0;            // > 0: die Glut wandert und atmet
uniform float dunst_mal = 0.72;       // diese Welten sind kräftiger als die Wiese
uniform float glanz = 0.0;            // Glanzlicht auf dem Zierstoff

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
	float z = smoothstep(0.62, 0.86, k.b);
	vec3 alb = mix(lin(mix(a, b, clamp(k.b / 0.6, 0.0, 1.0))), lin(zier), z);
	vec3 s = texture(struktur, vec2(wx, lp.y) / struktur_skala).rgb;
	alb *= 1.0 + (s.r - 0.5) * 2.0 * struktur_staerke;
	float direkt = k.r / 0.85;
	vec3 c = alb * (lin(sonne) * direkt * licht + lin(himmel) * (0.12 + k.g) * umgebung);
	float puls = 1.0;
	if (fluss > 0.0) {
		// zwei gegeneinander wandernde Lagen: die Glut fließt träge
		float n1 = texture(struktur, vec2(wx - TIME * 5.0, lp.y - TIME * 3.0) / 190.0).g;
		float n2 = texture(struktur, vec2(wx + TIME * 4.0, lp.y + 31.0) / 130.0).r;
		puls = mix(1.0, 0.25 + 2.6 * n1 * n2 * 1.6, fluss);
	}
	c += lin(zier) * leuchten * z * puls;
	c += vec3(1.0) * glanz * z * smoothstep(0.86, 1.0, k.r);
	// heller Randschein an der Oberkante (zum Licht hin)
	float oben = texture(kanaele, vec2(u - rand_breite * 0.35 / periode, v - rand_breite / welt_hoehe)).a;
	c += lin(rand_farbe) * (1.0 - oben) * rand_staerke * (0.6 + 0.4 * direkt);
	float h = dunst_mal * mix(dunst_oben, dunst_unten, smoothstep(0.0, dunst_hoehe, lp.y));
	c = mix(c, lin(dunst), h);
	// Schein aus dem Tal, stärker in den Mulden
	c += lin(tal) * tal_staerke * smoothstep(40.0, 230.0, lp.y) * (0.45 + 0.55 * k.g);
	COLOR = vec4(ausgabe(c), k.a);
}
