shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Schummelcode "Disco": Das Bild wird etwas dunkler, bunte Scheinwerfer schwenken über das Bild, dazu wandern die Lichtpunkte der Discokugel.

uniform int strahlen = 5;
uniform bool linear_raum = false;

vec3 bunt(float h) {
	return 0.5 + 0.5 * cos(TAU * (h + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
	vec2 p = vec2(UV.x * 1.78, UV.y);
	vec3 licht = vec3(0.0);
	float schlag = 0.65 + 0.35 * cos(TIME * TAU * 2.0);
	for (int i = 0; i < strahlen; i++) {
		float k = float(i);
		vec2 lampe = vec2(1.78 * (k + 0.5) / float(strahlen), -0.12);
		float w = sin(TIME * (0.9 + 0.17 * k) + k * 2.1) * 0.62;
		vec2 weg = p - lampe;
		float laengs = dot(weg, vec2(sin(w), cos(w)));
		float quer = abs(dot(weg, vec2(cos(w), -sin(w))));
		float breite = 0.02 + 0.13 * laengs;
		float s = smoothstep(breite, breite * 0.25, quer) * smoothstep(0.0, 0.15, laengs) * (1.0 - 0.55 * laengs);
		licht += bunt(k * 0.21 + floor(TIME * 1.0) * 0.17) * s * 0.50;
	}
	// Lichtpunkte der Kugel, sie wandern im Kreis nach außen auseinander
	vec2 q = p - vec2(0.89, 0.10);
	float r = length(q);
	vec2 netz = vec2(atan(q.y, q.x) * 5.0 + TIME * 0.8, log(r + 0.02) * 4.2);
	vec2 zelle = floor(netz);
	float punkt = smoothstep(0.30, 0.12, length(fract(netz) - 0.5));
	licht += bunt(fract(sin(dot(zelle, vec2(12.9, 78.2))) * 43758.5)) * punkt * 0.42 * smoothstep(0.10, 0.30, r) * schlag;
	COLOR = vec4(linear_raum ? licht * licht * 1.5 : licht, linear_raum ? 0.42 : 0.24);
}
