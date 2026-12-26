// Retro-Brille: dicke Klötzchen, 16 Farben mit Karo-Mischung, feine Bildschirmzeilen. Liest das fertige Bild.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 fenster = vec2(1280.0, 720.0);
uniform float klotz = 5.0;               // so groß ist ein Klötzchen (Spielpixel)
uniform float an : hint_range(0.0, 1.0) = 1.0;
uniform bool linear_raum = true;

const vec3 PALETTE[16] = {
	vec3(0.04, 0.04, 0.09), vec3(0.17, 0.12, 0.33), vec3(0.45, 0.14, 0.35), vec3(0.05, 0.45, 0.32),
	vec3(0.62, 0.32, 0.20), vec3(0.36, 0.33, 0.36), vec3(0.74, 0.75, 0.80), vec3(1.00, 0.96, 0.90),
	vec3(0.96, 0.12, 0.32), vec3(1.00, 0.60, 0.08), vec3(1.00, 0.90, 0.25), vec3(0.12, 0.82, 0.30),
	vec3(0.20, 0.62, 1.00), vec3(0.48, 0.42, 0.70), vec3(1.00, 0.48, 0.70), vec3(1.00, 0.78, 0.62) };

vec3 zu_srgb(vec3 c) { return linear_raum ? pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(1.0 / 2.2)) : c; }
vec3 von_srgb(vec3 c) { return linear_raum ? pow(c, vec3(2.2)) : c; }

void fragment() {
	// beim Einschalten werden die Klötzchen erst riesig und dann fein
	float g = klotz * mix(9.0, 1.0, smoothstep(0.0, 1.0, an));
	vec2 zelle = floor(UV * fenster / g);
	vec2 uv = (zelle + 0.5) * g / fenster;
	vec2 h = 0.25 * g / fenster;
	vec3 c = (textureLod(schirm, uv + h, 0.0).rgb + textureLod(schirm, uv - h, 0.0).rgb
			+ textureLod(schirm, uv + vec2(h.x, -h.y), 0.0).rgb + textureLod(schirm, uv + vec2(-h.x, h.y), 0.0).rgb) * 0.25;
	c = zu_srgb(c);
	float karo = mod(zelle.x + zelle.y, 2.0) - 0.5;
	c = clamp((c - 0.5) * 1.12 + 0.5 + karo * 0.075, 0.0, 1.0);
	vec3 best = PALETTE[0];
	float nah = 9.0;
	for (int i = 0; i < 16; i++) {
		vec3 d = (c - PALETTE[i]) * vec3(0.9, 1.2, 0.75);
		float e = dot(d, d);
		if (e < nah) { nah = e; best = PALETTE[i]; }
	}
	float zeile = 0.92 + 0.08 * smoothstep(0.0, 0.5, abs(fract(UV.y * fenster.y / klotz) - 0.5));
	COLOR = vec4(von_srgb(best * zeile), 1.0);
}
