// Setzt Körper und Augen zusammen und bindet Fell und Licht der Spielfiguren ein. Wird als Letztes eingebunden.
#ifndef FELL_WEG
#define FELL_WEG 0.09
#endif

vec3 map(vec3 p) {
	vec3 r;
	if (ist_platt()) {
		r = koerper(p / PLATT);
		r.x *= PLATT.y;
		r.z *= PLATT.y;
	} else {
		r = koerper(p);
	}
#ifndef OHNE_AUGEN
	float au = augen_abstand(p, AUGE_POS, AUGE_R);
	r.z *= smoothstep(-0.01, FELL_WEG, au);
	r = uu(r, vec3(au, M_AUGE, 0.0));
#endif
	return r;
}

vec4 farbe(vec3 p, vec3 n, float m) {
#ifndef OHNE_AUGEN
	if (m == M_AUGE) {
		return auge_malen(p, AUGE_POS, AUGE_R, hex(LID), hex(IRIS_D), hex(IRIS_H), IRIS_GR, PUPILLE);
	}
#endif
	if (m == M_MUND) {
		return vec4(hex(0x5a1024), 0.1);
	}
	if (m == M_ZUNGE) {
		return vec4(hex(0xff7f96), 0.35);
	}
	if (m == M_ZAHN) {
		return vec4(hex(0xfffaf0), 0.5);
	}
	if (ist_platt()) {
		p /= PLATT;
	}
	return teilfarbe(p, n, m);
}

vec3 kaemmen(vec3 p, float m) {
#ifdef EIGENER_KAMM
	return kamm(p, m);
#else
	return vec3(0.0, -1.0, 0.0);
#endif
}

#ifndef EIGENE_MASKE
float maske(float m) {
#ifdef GLUTAUGE
	if (m == M_AUGE && !ist_platt()) {
		return 1.0;
	}
#endif
	return m == M_FLAMME ? 1.0 : 0.0;
}
#endif

#include "res://tools/studio/licht.gdshaderinc"
