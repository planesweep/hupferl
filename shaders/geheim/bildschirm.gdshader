// Papas Bildschirm zeigt das Spiel selbst: ein kleines Bild von allem, was gerade zu sehen ist
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float aus_zeit : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = pow(pow(abs(p.x), 3.6) + pow(abs(p.y), 3.6), 1.0 / 3.6);
	vec2 w = p * (1.0 + 0.10 * dot(p, p)) * 0.5 + 0.5;       // gewölbte Röhre
	vec3 c = textureLod(schirm, clamp(w, 0.0, 1.0), 2.0).rgb;
	c *= 0.95 + 0.10 * sin(UV.y * 120.0 + TIME * 3.0);
	c = c * 1.08 + vec3(0.01, 0.03, 0.05);
	c *= 1.0 - 0.45 * smoothstep(0.6, 1.0, r);
	c += vec3(0.16) * smoothstep(0.35, 0.0, length((p - vec2(-0.5, -0.55)) * vec2(0.8, 1.6)));
	c = mix(c, vec3(0.02, 0.03, 0.06), aus_zeit);
	COLOR = vec4(c, smoothstep(1.0, 0.97, r));
}
