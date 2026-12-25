// Strahlverfolgung. Vorher muss "float karte(vec3 p)" definiert sein (Abstandsfeld, Einheit Spielpixel).

uniform int schritte = 160;
uniform float sicherheit = 0.8;   // < 1, wenn Rauschen die Form verbiegt

float marsch(vec3 ro, vec3 rd, float tmax) {
	float t = 0.0;
	for (int i = 0; i < schritte; i++) {
		float d = karte(ro + rd * t);
		if (d < 0.02 + t * 0.0002) {
			return t;
		}
		t += d * sicherheit;
		if (t > tmax) {
			break;
		}
	}
	return -1.0;
}

vec3 normale(vec3 p, float e) {
	vec2 k = vec2(1.0, -1.0);
	return normalize(k.xyy * karte(p + k.xyy * e) + k.yyx * karte(p + k.yyx * e)
			+ k.yxy * karte(p + k.yxy * e) + k.xxx * karte(p + k.xxx * e));
}

// weicher Schatten (iq, verbesserte Fassung)
float schatten(vec3 ro, vec3 rd, float tmin, float tmax, float k) {
	float res = 1.0;
	float t = tmin;
	float ph = 1e10;
	for (int i = 0; i < 64; i++) {
		float h = karte(ro + rd * t);
		float y = h * h / (2.0 * ph);
		float d = sqrt(max(h * h - y * y, 0.0));
		res = min(res, k * d / max(0.0, t - y));
		ph = h;
		t += clamp(h, 0.5, 40.0);
		if (res < 0.002 || t > tmax) {
			break;
		}
	}
	res = clamp(res, 0.0, 1.0);
	return res * res * (3.0 - 2.0 * res);
}

// Umgebungsverdeckung: wie tief steckt der Punkt in einer Mulde?
float verdeckung(vec3 p, vec3 n, float skala) {
	float occ = 0.0;
	float w = 1.0;
	for (int i = 1; i <= 6; i++) {
		float h = skala * float(i) / 6.0;
		float d = karte(p + n * h);
		occ += (h - d) * w;
		w *= 0.7;
	}
	return clamp(1.0 - 1.6 * occ / skala, 0.0, 1.0);
}
