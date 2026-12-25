// Gemeinsame Teile der Boden-Schattierer (Bereich welt).
// Die Belegung des Levels liegt als kleine Textur vor: ein Texel je Kachel, RAND Texel Rand ringsum.
//   R = Boden (1) oder Luft (0)
//   G = grober Abstand zur Luft in Kacheln / 6 (gefiltert gelesen: weicher Schatten nach innen)
//   B = Lichtschein von Lava in der Nähe (gefiltert gelesen)
//   A = im Boden: Kacheln bis zur Oberkante der Spalte * 16 / 255, in der Luft: 1 = Plattform "="
// Farben kommen als Uniforms mit source_color. Unter HDR 2D (Forward+) sind sie damit schon linear,
// im Compatibility-Renderer nicht: dort wird am Anfang nach linear und am Ende zurück gerechnet.

uniform sampler2D belegung : filter_linear, repeat_disable;
uniform vec2 belegung_groesse = vec2(64.0, 32.0);
uniform float rand_texel = 2.0;

uniform vec4 farbe_erde : source_color = vec4(0.6, 0.39, 0.2, 1.0);
uniform vec4 farbe_erde_dunkel : source_color = vec4(0.49, 0.3, 0.13, 1.0);
uniform vec4 farbe_kante : source_color = vec4(0.42, 0.25, 0.1, 1.0);
uniform vec4 farbe_oben : source_color = vec4(0.36, 0.79, 0.29, 1.0);
uniform vec4 farbe_oben_hell : source_color = vec4(0.58, 0.91, 0.45, 1.0);
uniform vec4 farbe_brett : source_color = vec4(0.79, 0.55, 0.29, 1.0);
uniform vec4 farbe_brett_dunkel : source_color = vec4(0.54, 0.33, 0.15, 1.0);

const float T = 48.0;
// Richtung zum Licht: oben, leicht links, vorne (Bildschirm: y zeigt nach unten)
const vec3 LICHT = vec3(-0.42, -0.72, 0.55);
const vec3 LICHT_FARBE = vec3(1.10, 1.04, 0.95);
const vec3 SCHATTEN_FARBE = vec3(0.46, 0.42, 0.66);

varying vec2 welt;

#include "res://shaders/welt/farbe.gdshaderinc"

// ---------------------------------------------------------------- Zufall und Rauschen

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

vec4 hash42(vec2 p) {
	vec4 p4 = fract(vec4(p.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	p4 += dot(p4, p4.wzxy + 33.33);
	return fract((p4.xxyz + p4.yzzw) * p4.zywx);
}

float rausch(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm3(vec2 p) {
	float s = rausch(p) * 0.55;
	s += rausch(p * 2.03 + 17.1) * 0.3;
	s += rausch(p * 4.11 + 31.7) * 0.15;
	return s;
}

// Wind: langsam, klein, über die Breite versetzt
float wind(float x) {
	return sin(TIME * 1.25 + x * 0.019) * 0.55 + sin(TIME * 2.15 + x * 0.051) * 0.3 + sin(TIME * 0.63 + x * 0.007) * 0.35;
}

// ---------------------------------------------------------------- Belegung

vec4 zelle(ivec2 c) {
	ivec2 t = clamp(c + ivec2(int(rand_texel)), ivec2(0), ivec2(belegung_groesse) - 1);
	return texelFetch(belegung, t, 0);
}

float fest(ivec2 c) {
	return step(0.5, zelle(c).r);
}

bool brett_zelle(ivec2 c) {
	vec4 z = zelle(c);
	return z.r < 0.5 && z.a > 0.5;
}

vec4 grob(vec2 p) {
	return texture(belegung, (p + rand_texel) / belegung_groesse);
}

// Abgerundetes Viertel {w.x > 0, w.y > 0} mit Ecke im Ursprung: Abstand und Richtung nach außen
float viertel(vec2 w, float r, out vec2 g) {
	vec2 a = r - w;
	if (a.x > 0.0 && a.y > 0.0) {
		float l = length(a);
		g = -a / max(l, 1e-5);
		return l - r;
	}
	g = a.x > a.y ? vec2(-1.0, 0.0) : vec2(0.0, -1.0);
	return max(a.x, a.y) - r;
}

// Vorzeichenbehafteter Abstand zur Bodenkante in Kacheln (negativ = im Boden) und Richtung nach außen.
// Es zählen nur die vier Kacheln um die nächste Kachelecke: genau bis eine halbe Kachel Abstand.
// ra = Radius der Außenecken, ri = Radius der Innenecken (in Kacheln)
vec3 kante(vec2 p, float ra, float ri) {
	vec2 c = floor(p);
	vec2 f = p - c;
	vec2 s = vec2(f.x < 0.5 ? -1.0 : 1.0, f.y < 0.5 ? -1.0 : 1.0);
	ivec2 ic = ivec2(c);
	ivec2 is = ivec2(s);
	int n = int(fest(ic)) + 2 * int(fest(ic + ivec2(is.x, 0))) + 4 * int(fest(ic + ivec2(0, is.y))) + 8 * int(fest(ic + is));
	// gespiegelt: die eigene Kachel liegt bei q < 0, Nachbar waagrecht bei q.x > 0, senkrecht bei q.y > 0
	vec2 q = (p - (c + 0.5 + 0.5 * s)) * s;
	const vec2 EC = vec2(-1.0, -1.0);
	const vec2 EH = vec2(1.0, -1.0);
	const vec2 EV = vec2(-1.0, 1.0);
	const vec2 ED = vec2(1.0, 1.0);
	float d = 0.5;
	vec2 g = vec2(0.0, -1.0);
	vec2 g2;
	float d2;
	if (n == 0) {
		d = 0.5;
	} else if (n == 15) {
		d = -0.5;
		g = vec2(0.0);
	} else if (n == 1) {
		d = viertel(q * EC, ra, g); g *= EC;
	} else if (n == 2) {
		d = viertel(q * EH, ra, g); g *= EH;
	} else if (n == 4) {
		d = viertel(q * EV, ra, g); g *= EV;
	} else if (n == 8) {
		d = viertel(q * ED, ra, g); g *= ED;
	} else if (n == 3) {
		d = q.y; g = vec2(0.0, 1.0);
	} else if (n == 12) {
		d = -q.y; g = vec2(0.0, -1.0);
	} else if (n == 5) {
		d = q.x; g = vec2(1.0, 0.0);
	} else if (n == 10) {
		d = -q.x; g = vec2(-1.0, 0.0);
	} else if (n == 9) {
		d = viertel(q * EC, ra, g); g *= EC;
		d2 = viertel(q * ED, ra, g2); g2 *= ED;
		if (d2 < d) { d = d2; g = g2; }
	} else if (n == 6) {
		d = viertel(q * EH, ra, g); g *= EH;
		d2 = viertel(q * EV, ra, g2); g2 *= EV;
		if (d2 < d) { d = d2; g = g2; }
	} else if (n == 14) {
		d = -viertel(q * EC, ri, g); g *= -EC;
	} else if (n == 13) {
		d = -viertel(q * EH, ri, g); g *= -EH;
	} else if (n == 11) {
		d = -viertel(q * EV, ri, g); g *= -EV;
	} else {
		d = -viertel(q * ED, ri, g); g *= -ED;
	}
	return vec3(d, g * s);
}

// Oberkante der Spalte c.x nahe der Zeile c.y: x = Höhe in Pixeln, y = links Luft, z = rechts Luft,
// w = 1, wenn es eine gibt (die eigene Kachel ist Boden, oder die Kachel darunter ist Boden)
vec4 oberkante(ivec2 c) {
	vec4 z = zelle(c);
	if (z.r > 0.5) {
		int a = int(z.a * 255.0 + 0.5);
		int k = a >> 4;
		if (k > 0) {
			return vec4(float(c.y - k) * T, 0.0, 0.0, 1.0);
		}
		return vec4(float(c.y) * T, float(a & 1), float((a >> 1) & 1), 1.0);
	}
	vec4 u = zelle(c + ivec2(0, 1));
	if (u.r > 0.5) {
		int a = int(u.a * 255.0 + 0.5);
		return vec4(float(c.y + 1) * T, float(a & 1), float((a >> 1) & 1), 1.0);
	}
	return vec4(0.0);
}

// ---------------------------------------------------------------- Licht

// Halbes Lambert mit warmem Licht und kühl-violettem Schatten
vec3 beleuchte(vec3 albedo, vec3 n, float ao) {
	float l = dot(n, normalize(LICHT));
	float w = clamp(l * 0.5 + 0.5, 0.0, 1.0);
	return albedo * mix(SCHATTEN_FARBE, LICHT_FARBE, w) * mix(SCHATTEN_FARBE * 1.2, vec3(1.0), ao);
}

// Weiche Glanzstelle von oben links
float glanz(vec3 n, float haerte) {
	vec3 h = normalize(normalize(LICHT) + vec3(0.0, 0.0, 1.0));
	return pow(max(dot(n, h), 0.0), haerte);
}

// Normale einer gerundeten Kante (Kissen): u = 1 an der Kante, 0 innen
vec3 kissen(vec2 g, float u) {
	u = clamp(u, 0.0, 0.94);
	return vec3(g * u, sqrt(1.0 - u * u));
}

// Über-Mischen mit vormultipliziertem Alpha
vec4 ueber(vec4 oben, vec4 unten) {
	return oben + unten * (1.0 - oben.a);
}

// ---------------------------------------------------------------- Plattform "="

// Abstand zu einem Brett in der Zelle (lokal in Pixeln, 0..48), links/rechts = Brett geht weiter
float brett_abstand(vec2 l, bool links, bool rechts, float dicke, float r) {
	float x_lo = links ? -200.0 : 1.0;
	float x_hi = rechts ? 248.0 : 47.0;
	vec2 mitte = vec2((x_lo + x_hi) * 0.5, dicke * 0.5);
	vec2 halb = vec2((x_hi - x_lo) * 0.5, dicke * 0.5);
	vec2 q = abs(l - mitte) - (halb - r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
