// Dunkelheit mit weichen Lichtkreisen (scripts/dunkelheit.gd). Bereich welt.
shader_type canvas_item;

uniform vec3 lichter[14];
uniform int anzahl = 0;
uniform vec2 groesse = vec2(1280.0, 720.0);
uniform float staerke = 0.9;

void fragment() {
	vec2 p = UV * groesse;
	float hell = 0.0;
	for (int i = 0; i < anzahl; i++) {
		float d = length(p - lichter[i].xy) / max(lichter[i].z, 1.0);
		float h = 1.0 - smoothstep(0.42, 1.0, d);
		hell = 1.0 - (1.0 - hell) * (1.0 - h);
	}
	COLOR = vec4(0.012, 0.006, 0.045, staerke * (1.0 - hell));
}
