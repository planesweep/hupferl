// Pflanzen und Deko: die Bilder wiegen sich leicht im Wind (oben mehr als unten). Bereich welt.
// Schmale, hohe Bilder (Blumen, Seetang) bewegen sich stärker als breite (Büsche).
shader_type canvas_item;

#include "res://shaders/welt/farbe.gdshaderinc"

uniform float wind_staerke = 1.0;
uniform float leuchten = 0.0;   // > 0: helle Stellen glühen über 1.0 (Kristalle, Leuchtpilze)

void vertex() {
	float hoehe = 1.0 - UV.y;
	vec2 groesse = 1.0 / TEXTURE_PIXEL_SIZE;
	float x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
	float w = sin(TIME * 1.25 + x * 0.019) * 0.55 + sin(TIME * 2.15 + x * 0.051) * 0.3 + sin(TIME * 0.63 + x * 0.007) * 0.35;
	VERTEX.x += w * hoehe * hoehe * 2.4 * clamp(groesse.y / groesse.x, 0.5, 2.5) * wind_staerke;
}

void fragment() {
	vec4 c = COLOR;   // enthält schon Textur × Modulate
	vec3 f = lin(c.rgb);
	float hell = max(max(f.r, f.g), f.b);
	f = stimmung_farbe(f) * (1.0 + leuchten * smoothstep(0.45, 1.0, hell) * 1.6);
	COLOR = vec4(aus(f), c.a);
}
