// Funkeln, Regenbogen und Sternform für Belohnungen und Fahnen (Bereich welt).
// Farbkonstanten stehen in sRGB im Code und werden mit konst() in den linearen Arbeitsraum geholt.

vec3 konst(vec3 srgb) {
	return pow(max(srgb, vec3(0.0)), vec3(2.2));
}

// Regenbogenfarbe in sRGB, h = 0..1
vec3 regenbogen(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

// Vierstrahliger Funkelstern mit weichem Kern, q relativ zur Mitte, r = Strahllänge
float funkel(vec2 q, float r) {
	if (r < 0.05) {
		return 0.0;
	}
	q = abs(q);
	float strahl = exp(-q.x * q.x / 0.8 - q.y * q.y / (r * r * 0.3)) + exp(-q.y * q.y / 0.8 - q.x * q.x / (r * r * 0.3));
	float kern = exp(-dot(q, q) / (r * r * 0.05 + 0.6));
	return clamp(strahl * 0.85 + kern, 0.0, 1.0);
}

// Stern mit n Zacken in 2D, Außenradius r, m steuert die Tiefe der Täler (2 .. n)
float stern_abstand(vec2 p, float r, float n, float m) {
	float an = PI / n;
	float en = PI / m;
	vec2 acs = vec2(cos(an), sin(an));
	vec2 ecs = vec2(cos(en), sin(en));
	float bn = mod(atan(p.x, p.y), 2.0 * an) - an;
	p = length(p) * vec2(cos(bn), abs(sin(bn)));
	p -= r * acs;
	p += ecs * clamp(-dot(p, ecs), 0.0, r * acs.y / ecs.y);
	return length(p) * sign(p.x);
}

mat2 drehung(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}
