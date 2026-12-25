// ?-Block: gelegentlich läuft ein heller Glanz schräg über den Lack (alle ?-Blöcke teilen ein Material). Bereich welt.
shader_type canvas_item;

varying float phase;

void vertex() {
	phase = fract((MODEL_MATRIX[3].x + MODEL_MATRIX[3].y * 0.37) * 0.0071);
}

void fragment() {
	vec4 c = COLOR;   // enthält schon Textur × Modulate
	// alle 3,5 Sekunden ein Glanzstreifen, je Block versetzt
	float t = fract(TIME / 3.5 + phase) * 3.0 - 0.6;
	float d = (UV.x + (1.0 - UV.y)) * 0.5 - t;
	float streifen = exp(-d * d * 260.0) * 0.55 + exp(-(d + 0.06) * (d + 0.06) * 900.0) * 0.25;
	c.rgb += vec3(1.0, 0.97, 0.85) * streifen * c.a;
	COLOR = c;
}
