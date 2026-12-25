shader_type canvas_item;
render_mode unshaded, blend_add;
// Lichtbahnen unter Wasser, die vor der fernen Landschaft liegen (gleiche Lage wie im Himmels-Shader).

#include "res://shaders/hintergrund/gemeinsam.gdshaderinc"

uniform vec2 groesse = vec2(1280.0, 720.0);
uniform float versatz = 0.0;
uniform vec3 farbe = vec3(0.8, 1.0, 0.95);
uniform float staerke = 0.16;

void fragment() {
	vec2 px = UV * groesse;
	float x0 = px.x + versatz + px.y * 0.32;
	float b = (0.5 + 0.5 * sin(x0 * 0.011 + TIME * 0.12)) * (0.5 + 0.5 * sin(x0 * 0.027 - TIME * 0.21 + 1.7));
	b = b * b * exp(-px.y / 420.0);
	COLOR = vec4(ausgabe(lin(farbe) * b * staerke), 1.0);
}
