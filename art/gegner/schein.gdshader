shader_type canvas_item;
render_mode blend_add, unshaded;
// Warnendes Leuchten um die Qualle: weicher Schein, ein Ring läuft langsam nach außen.

uniform vec4 farbe : source_color = vec4(1.0, 0.25, 0.70, 1.0);

void fragment() {
	float r = length((UV - 0.5) * 2.0);
	float puls = 0.75 + 0.25 * sin(TIME * 3.0);
	float a = pow(max(0.0, 1.0 - r), 2.0) * 0.75 * puls;
	float z = fract(TIME * 0.45);
	a += (1.0 - smoothstep(0.0, 0.07, abs(r - 0.25 - 0.65 * z))) * (1.0 - z) * 0.16;
	COLOR = vec4(farbe.rgb * 1.6, a * (1.0 - smoothstep(0.8, 1.0, r)));
}
