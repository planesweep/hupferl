// Farbumrechnung und Stimmung für alle Schattierer der Spielwelt (Bereich welt).
// Unter HDR 2D (Forward+) kommen Texturen, Modulate und source_color-Uniforms schon linear an,
// im Compatibility-Renderer (Fire TV) in sRGB: dort rechnet lin() nach linear und aus() zurück.

uniform float stimmung : hint_range(0.0, 1.0) = 0.0;

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 aus(vec3 c) { return pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(1.0 / 2.2)); }
#else
vec3 lin(vec3 c) { return c; }
vec3 aus(vec3 c) { return c; }
#endif

// Düstere Stimmung: dunkler und kühler, aber bunt statt grau (STIL.md)
vec3 stimmung_farbe(vec3 c) {
	vec3 dunkel = c * vec3(0.62, 0.55, 0.78);
	float l = dot(dunkel, vec3(0.3, 0.55, 0.15));
	dunkel = mix(vec3(l), dunkel, 1.18);
	return mix(c, max(dunkel, vec3(0.0)), stimmung * 0.85);
}
