shader_type canvas_item;
// Figur aus dem Studio: das Halstuch bekommt die Spielerfarbe, dazu Schimmer (Glitzermuschel) und Treffer-Blitz.

uniform sampler2D tuch : filter_linear_mipmap, hint_default_black;
uniform vec4 tuchfarbe : source_color = vec4(1.0);
uniform float schimmer : hint_range(0.0, 1.0) = 0.0;
uniform float blitz : hint_range(0.0, 1.0) = 0.0;

vec3 regenbogen(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float m = texture(tuch, UV).r;
	c.rgb = mix(c.rgb, c.rgb * tuchfarbe.rgb * 1.55, m);
	if (schimmer > 0.0) {
		float hell = dot(c.rgb, vec3(0.3, 0.6, 0.1));
		vec3 r = regenbogen(fract(UV.x * 6.0 + UV.y * 9.0 - TIME * 1.4));
		c.rgb = mix(c.rgb, r * (0.35 + 1.5 * hell) + 0.12, schimmer * 0.62);
	}
	c.rgb = mix(c.rgb, vec3(1.6), blitz);
	COLOR = c;
}
