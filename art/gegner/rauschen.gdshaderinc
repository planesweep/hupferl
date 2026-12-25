// Weiches Rauschen für Flammen, Rauch und Blasen
float zufall(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float rausch(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1.0, 0.0)), f.x), mix(zufall(i + vec2(0.0, 1.0)), zufall(i + vec2(1.0, 1.0)), f.x), f.y);
}

float wolkig(vec2 p) {
	return rausch(p) * 0.6 + rausch(p * 2.1 + 5.3) * 0.28 + rausch(p * 4.3 + 1.7) * 0.12;
}
