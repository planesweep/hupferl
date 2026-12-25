// Münze: dreht sich (24 vorgerechnete Bilder in art/welt/muenze.png), schwebt und funkelt ab und zu.
// Alle Münzen teilen ein Material. Blau der Zeichenfarbe = 1: ruhende Münze schwebt. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/farbe.gdshaderinc"
#include "res://shaders/welt/glitzer.gdshaderinc"

const vec2 RASTER = vec2(6.0, 4.0);
const float BILDER = 24.0;
const float TEMPO = 0.95;   // halbe Umdrehungen je Sekunde

varying vec4 modul;
varying vec2 lokal;
varying float phase;

void vertex() {
	vec2 ort = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	phase = ort.x * 0.013;
	modul = COLOR;
	lokal = VERTEX;
	VERTEX.y += sin(TIME * 2.5 + ort.x * 0.05) * 3.0 * COLOR.b;
}

void fragment() {
	float f = floor(fract(TIME * TEMPO + phase) * BILDER);
	vec2 zelle = vec2(mod(f, RASTER.x), floor(f / RASTER.x));
	vec4 c = texture(TEXTURE, (zelle + UV) / RASTER);
	vec4 erg = vec4(lin(c.rgb) * c.a, c.a);
	// alle 2,5 Sekunden ein kurzes Funkeln oben rechts
	float g = mod(TIME * 0.7 + phase, 2.5);
	float k = g < 0.35 ? sin(g / 0.35 * PI) : 0.0;
	float s = funkel(lokal - vec2(7.0, -10.0), 7.0 * k) * k;
	erg = vec4(vec3(1.25, 1.2, 1.05) * s, s) + erg * (1.0 - s);
	vec3 gerade = aus(erg.rgb / max(erg.a, 1e-4));
	COLOR = vec4(gerade * erg.a, erg.a) * modul.a;
}
