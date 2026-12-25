shader_type canvas_item;
render_mode unshaded;
// Dinge auf den Hügeln und in der Ferne (Bäume, Kristalle, Burg ...) aus Lichtkanälen:
// R direktes Licht, G Umgebung, B Werkstoff (0 / 0.5 / 1), A Deckung.
// Werkstoff 2 wird mit der Vertex-Farbe eingefärbt (z. B. Äpfel, Becher, Blüten in vielen Farben).

#include "res://shaders/hintergrund/gemeinsam.gdshaderinc"

uniform sampler2D atlas : filter_linear_mipmap;
uniform sampler2D struktur : repeat_enable, filter_linear_mipmap;
uniform vec3 werk0 = vec3(0.45, 0.3, 0.2);
uniform vec3 werk1 = vec3(0.35, 0.7, 0.3);
uniform vec3 werk2 = vec3(1.0, 0.35, 0.35);
uniform vec3 leuchten = vec3(0.0);      // Eigenleuchten je Werkstoff
uniform vec3 toenung = vec3(0.0, 0.0, 1.0);  // welcher Werkstoff die Vertex-Farbe annimmt
// vier Werkstoffe (Burg): Stufen 0, 1/3, 2/3, 1 statt 0, 1/2, 1
uniform bool vier = false;
uniform vec3 werk3 = vec3(1.0);
uniform float leuchten3 = 0.0;
uniform float toenung3 = 0.0;
uniform vec3 sonne = vec3(1.0, 0.95, 0.85);
uniform vec3 himmel = vec3(0.55, 0.65, 0.95);
uniform vec3 rand_farbe = vec3(1.0, 0.98, 0.85);
uniform vec3 dunst = vec3(0.8, 0.9, 1.0);
uniform float licht = 1.1;
uniform float umgebung = 0.55;
uniform float dunst_menge = 0.2;
uniform float rand_staerke = 0.35;
uniform float struktur_staerke = 0.12;

// Wasserlinie (Bild-y): darunter tauchen die Dinge ins Meer ein und blenden aus
uniform float wasser_y = 100000.0;

varying vec4 v_farbe;
varying vec2 v_welt;
varying float v_bild_y;

void vertex() {
	v_farbe = COLOR;
	v_welt = VERTEX;
	v_bild_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	vec4 k = texture(atlas, UV);
	if (k.a < 0.003) {
		discard;
	}
	float m = k.b;
	vec3 ton = vertex_farbe(v_farbe.rgb);
	vec3 a0 = lin(werk0) * mix(vec3(1.0), ton, toenung.x);
	vec3 a1 = lin(werk1) * mix(vec3(1.0), ton, toenung.y);
	vec3 a2 = lin(werk2) * mix(vec3(1.0), ton, toenung.z);
	vec3 alb;
	float e;
	if (vier) {
		vec3 a3 = lin(werk3) * mix(vec3(1.0), ton, toenung3);
		float t = m * 3.0;
		alb = t < 1.0 ? mix(a0, a1, t) : (t < 2.0 ? mix(a1, a2, t - 1.0) : mix(a2, a3, t - 2.0));
		e = t < 1.0 ? mix(leuchten.x, leuchten.y, t) : (t < 2.0 ? mix(leuchten.y, leuchten.z, t - 1.0)
				: mix(leuchten.z, leuchten3, t - 2.0));
	} else {
		alb = m < 0.5 ? mix(a0, a1, m * 2.0) : mix(a1, a2, m * 2.0 - 1.0);
		e = m < 0.5 ? mix(leuchten.x, leuchten.y, m * 2.0) : mix(leuchten.y, leuchten.z, m * 2.0 - 1.0);
	}
	alb *= 1.0 + (texture(struktur, v_welt / 64.0).r - 0.5) * 2.0 * struktur_staerke;
	float direkt = k.r / 0.85;
	vec3 c = alb * (lin(sonne) * direkt * licht + lin(himmel) * (0.12 + k.g) * umgebung);
	c += alb * e;
	vec2 px = 1.0 / vec2(textureSize(atlas, 0));
	float oben = texture(atlas, UV + vec2(-1.2, -3.0) * px).a;
	c += lin(rand_farbe) * (1.0 - oben) * rand_staerke * direkt;
	c = mix(c, lin(dunst), dunst_menge);
	float unter = smoothstep(wasser_y - 1.0, wasser_y + 9.0, v_bild_y);
	COLOR = vec4(ausgabe(c), k.a * v_farbe.a * (1.0 - unter));
}
