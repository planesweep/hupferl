shader_type canvas_item;
// Endgegner-Bilder aus dem Studio: Treffer-Blitz und Abschneiden am Boden (Papa steckt in der Erde).

uniform float blitz : hint_range(0.0, 1.0) = 0.0;
uniform float boden_y = 1000000.0;     // Welt-Höhe, unter der nichts mehr zu sehen ist

varying vec2 ort;

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, vec3(1.7, 1.6, 1.4), blitz);
	c.a *= smoothstep(1.0, -1.0, ort.y - boden_y);
	COLOR = c;
}
