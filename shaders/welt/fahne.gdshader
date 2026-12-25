// Fahnentuch aus Filz: weht im Wind, Falten im Licht, aufgenähter Stern.
// lokal (0, 0) = obere Ecke am Mast. Zielfahne in wandernden Regenbogenfarben. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/farbe.gdshaderinc"
#include "res://shaders/welt/glitzer.gdshaderinc"

uniform vec4 farbe : source_color = vec4(0.63, 0.64, 0.72, 1.0);
uniform float bunt = 0.0;                  // 1 = Zielfahne (Regenbogen)
uniform vec2 groesse = vec2(48.0, 32.0);   // Breite und Höhe des Tuchs

varying vec2 lokal;
varying vec4 modul;

void vertex() {
	lokal = VERTEX;
	modul = COLOR;
}

float flaum(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float t = TIME;
	float x = lokal.x - 3.0;
	float phase = t * 5.0 - x * 0.08;
	float welle = sin(phase) * x * 0.08;
	float steigung = sin(phase) * 0.08 - cos(phase) * 0.08 * x * 0.08;
	float oben = welle;
	float unten = groesse.y + welle - x * 0.12;
	// Abstand zum Tuchrand mit runden Ecken (in Pixeln)
	const float R = 3.0;
	vec2 dd = vec2(max(-x, x - groesse.x), max(oben - lokal.y, lokal.y - unten));
	float d = length(max(dd + R, 0.0)) + min(max(dd.x + R, dd.y + R), 0.0) - R;
	d += (flaum(lokal * 0.9) - 0.5) * 0.9;
	float pxw = max(fwidth(lokal.x), 0.2);
	float a = clamp(0.5 - d / pxw, 0.0, 1.0);

	vec3 grund = bunt > 0.5 ? konst(mix(regenbogen(fract(t * 0.15)), vec3(1.0), 0.4)) : lin(farbe.rgb);
	// Falten: Licht nach der Steigung der Welle, helle Oberkante, dunkler zum unteren Rand
	float v = clamp((lokal.y - oben) / max(unten - oben, 1.0), 0.0, 1.0);
	float licht = 0.92 - clamp(steigung, -0.45, 0.45) * 0.75;
	licht *= mix(1.08, 0.82, v);
	licht += (1.0 - smoothstep(0.0, 3.5, -d)) * 0.25;            // heller Filzrand
	licht *= 0.94 + 0.12 * flaum(lokal * vec2(1.6, 0.7));         // Filzstruktur
	licht *= mix(0.72, 1.0, smoothstep(0.0, 7.0, x));             // Schatten am Mast
	vec3 c = grund * licht * mix(konst(vec3(0.62, 0.58, 0.85)), vec3(1.05, 1.0, 0.95), clamp(licht, 0.0, 1.0));

	// aufgenähter Stern
	vec2 sp = vec2(x - groesse.x * 0.45, lokal.y - welle - groesse.y * 0.45);
	sp = drehung(sin(t * 2.0) * 0.2) * sp;
	float st = stern_abstand(sp, groesse.y * 0.32, 5.0, 2.4) + 0.6;
	float sa = clamp(0.5 - st / pxw, 0.0, 1.0);
	float wulst = 1.0 - smoothstep(-2.5, 0.0, st);
	vec3 weiss = konst(vec3(1.0, 0.99, 0.96)) * (0.9 + 0.15 * (1.0 - wulst) * (sp.y < 0.0 ? 1.0 : 0.6)) * licht;
	c = mix(c * (1.0 - 0.25 * (1.0 - smoothstep(0.0, 2.0, st))), weiss, sa);

	vec4 erg = vec4(c * a, a);
	vec3 gerade = aus(erg.rgb / max(erg.a, 1e-4));
	COLOR = vec4(gerade * erg.a, erg.a) * modul.a;
}
