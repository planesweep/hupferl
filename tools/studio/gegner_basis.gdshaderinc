// Gemeinsames für alle Gegner: Körperraum, Plattdrücken, Augen, Maul, Zähne.
// Jede Art liegt in gegner_<gruppe>.gdshaderinc und liefert:
//   vec3 koerper(vec3 p)                    -> Formen ohne Augen (p im ungedrückten Raum)
//   vec4 teilfarbe(vec3 p, vec3 n, float m) -> Farbe (linear), Glanz
//   AUGE_POS, AUGE_R, LID, IRIS_D, IRIS_H, IRIS_GR, PUPILLE
//
// Gelenke j[] (siehe gegner_rig.gd):
//   0 Rumpf (w = Streckung)   1 Rumpf-Drehung
//   2 Lid zu, Maul auf, Blick x, Blick y
//   3 Wut (-1..1), besiegt, Glut 0..1, Phase
//   4 Kopf   5 Kopf-Drehung (nur Arten mit eigenem Kopf: #define KOPF)
//   6/7 Füße   8/9 Hände   10.. je nach Art
#include "res://tools/studio/sdf.gdshaderinc"

const float M_FELL = 1.0;
const float M_BAUCH = 2.0;
const float M_HORN = 3.0;
const float M_FUSS = 4.0;
const float M_AUGE = 6.0;
const float M_MUND = 7.0;
const float M_ZUNGE = 8.0;
const float M_ZAHN = 9.0;
const float M_BRAUE = 10.0;
const float M_NASE = 11.0;
const float M_FLUEGEL = 12.0;
const float M_FLAMME = 13.0;
const float M_A = 14.0;
const float M_B = 15.0;
const float M_C = 16.0;
const float M_D = 17.0;
const float M_E = 18.0;

const vec3 PLATT = vec3(1.22, 0.42, 1.12);

bool ist_platt() {
	return j[3].y > 0.5;
}

vec3 zum_betrachter() {
	float cp = cos(cam_pitch);
	return vec3(-sin(cam_yaw) * cp, sin(cam_pitch), cos(cam_yaw) * cp);
}

// Körperraum mit Streckung (Volumen bleibt etwa gleich)
vec3 im_koerper(vec3 p) {
	vec3 k = transpose(dreh(j[1].xyz)) * (p - j[0].xyz);
	float q = j[0].w;
	return vec3(k.x * sqrt(q), k.y / q, k.z * sqrt(q));
}

vec3 im_kopf(vec3 p) {
	return transpose(dreh(j[5].xyz)) * (p - j[4].xyz);
}

// Punkt relativ zum Auge. Die Augen bleiben auch am plattgedrückten Gegner rund.
vec3 am_auge(vec3 p, vec3 e, float seite) {
	vec3 c = vec3(e.x * seite, e.y, e.z);
#ifdef AUGE_SCHUB
	c.xz *= AUGE_SCHUB;
#endif
#ifdef KOPF
	mat3 r = dreh(j[5].xyz);
	vec3 w = j[4].xyz + r * c;
#else
	float q = j[0].w;
	mat3 r = dreh(j[1].xyz);
	vec3 w = j[0].xyz + r * vec3(c.x / sqrt(q), c.y * q, c.z / sqrt(q));
#endif
	if (ist_platt()) {
		w = w * PLATT + vec3(0.0, 0.05, 0.03);
	}
	return transpose(r) * (p - w);
}

float augen_abstand(vec3 p, vec3 e, vec3 gr) {
	return min(ell(am_auge(p, e, 1.0), gr), ell(am_auge(p, e, -1.0), gr));
}

// Oberfläche eines Ellipsoids bei (x, y): z nach vorne
float vorn(vec3 r, float x, float y) {
	return r.z * sqrt(max(0.0, 1.0 - x * x / (r.x * r.x) - y * y / (r.y * r.y)));
}

// Augenbraue auf halber Seite s (x = |x|); wut: innen tiefer, außen höher
float braue(vec3 s, vec3 e, vec3 gr, float lang, float dick, float wut) {
	vec3 innen = e + vec3(-lang * 0.75, gr.y * 0.95 - 0.075 * wut + 0.02, gr.z * 0.70);
	vec3 aussen = e + vec3(lang * 0.95, gr.y * 0.95 + 0.055 * wut + 0.02, gr.z * 0.35);
	return kapsel(s, innen, aussen, dick, dick * 0.72);
}

// Grinsendes Maul: Mulde mit hochgezogenen Mundwinkeln. m = Punkt relativ zur Mundmitte an der Haut.
float maul(vec3 m, float w, float h, float bogen, float tiefe) {
	float x = m.x / w;
	float x2 = min(x * x, 1.4);
	float mitte = bogen * x2;
	float d = max(m.y - mitte - 0.012, mitte - h * (1.0 - x2) - m.y);
	d = max(d * 0.80, abs(m.x) - w);
	return smax(d, abs(m.z) - tiefe, 0.02);
}

float zahn(vec3 p, vec3 a, float lang, float dick) {
	return kapsel(p, a, a + vec3(0.0, -lang, 0.01), dick, dick * 0.35);
}

// Maul in einen Körper schneiden
vec3 schneiden(vec3 r, float loch) {
	r.z *= smoothstep(0.0, 0.05, loch);
	if (-loch > r.x - 0.006) {
		r = vec3(max(r.x, -loch), M_MUND, 0.0);
	}
	return r;
}

float stern2(vec2 p, float r) {
	// fünfzackiger Stern mit runden Spitzen
	float a = atan(p.x, p.y);
	float seg = 6.2831853 / 5.0;
	a = abs(mod(a + seg * 0.5, seg) - seg * 0.5);
	vec2 q = length(p) * vec2(cos(a), sin(a));
	vec2 spitze = vec2(r, 0.0);
	vec2 tal = r * 0.50 * vec2(cos(seg * 0.5), sin(seg * 0.5));
	vec2 k = tal - spitze;
	return dot(q - spitze, normalize(vec2(-k.y, k.x))) * -1.0;
}

vec4 auge_malen(vec3 p, vec3 e, vec3 gr, vec3 lid, vec3 iris_d, vec3 iris_h, float igr, float pu) {
	vec3 a = am_auge(p, e, 1.0);
	vec3 b = am_auge(p, e, -1.0);
	float seite = length(a) < length(b) ? 1.0 : -1.0;
	vec2 u = (seite > 0.0 ? a.xy : b.xy) / gr.xy;
	float asp = gr.x / gr.y;
	if (ist_platt()) {
		vec2 s = vec2(u.x * asp, u.y);
		s = mat2(vec2(0.97, 0.24 * seite), vec2(-0.24 * seite, 0.97)) * s;
		float d = stern2(s, 0.92);
		vec3 c = mix(hex(0x2a1650), hex(0x4a2a80), smoothstep(-0.6, 0.8, u.y));
		c = mix(c, hex(0xff9a1c), smoothstep(0.06, 0.0, d - 0.04));
		c = mix(c, hex(0xffe860), smoothstep(0.05, -0.03, d + 0.05));
		return vec4(c, 0.35);
	}
	float zu = j[2].x;
	float wut = j[3].x;
	float aussen = u.x * seite;
	float oben = mix(1.25, -0.45, zu) - 0.16 * u.x * u.x;
	oben -= max(wut, 0.0) * (0.42 - 0.34 * aussen);
	float unten = mix(-1.25, -0.50, zu) + max(wut, 0.0) * 0.16;
	float strich = smoothstep(0.17, 0.05, abs(u.y - oben));
	if (u.y > oben || u.y < unten) {
		return vec4(mix(lid * (0.84 + 0.24 * fbm(p * 26.0)), hex(0x1a1018), strich * 0.85), 0.0);
	}
#ifdef GLUTAUGE
	vec2 gu = (u - j[2].zw) * vec2(asp, 1.0);
	float gt = length(gu * vec2(2.2, 1.0));
	vec3 gc = mix(hex(0x3a0a10), mix(hex(0xff5a14), hex(0xffd84a), smoothstep(1.2, 0.2, length(gu)) * (0.55 + 0.45 * j[3].z)), smoothstep(0.42, 0.55, gt));
	gc *= mix(0.55, 1.0, smoothstep(0.0, 0.30, oben - u.y));
	return vec4(gc, 2.0);
#endif
	vec3 c = mix(hex(0xe6e0f4), hex(0xffffff), smoothstep(0.9, 0.1, u.y));
	vec2 iu = u - j[2].zw - vec2(0.0, -0.06);
	iu.x *= asp;
	float ri = length(iu);
	vec3 iris = mix(iris_d, iris_h, smoothstep(0.35, -0.5, iu.y));
	c = mix(c, iris * 0.32, smoothstep(igr + 0.05, igr, ri));
	c = mix(c, iris, smoothstep(igr - 0.05, igr - 0.13, ri));
	c = mix(c, hex(0x0c0812), smoothstep(pu + 0.05, pu, ri));
	float g1 = length((iu - vec2(-0.19 * licht_x, 0.22)) * vec2(1.0, 0.85));
	float g2 = length(iu - vec2(0.20 * licht_x, -0.24));
	c = mix(c, vec3(1.0), smoothstep(0.19, 0.14, g1));
	c = mix(c, vec3(1.0), smoothstep(0.10, 0.06, g2) * 0.75);
	c *= mix(0.60, 1.0, smoothstep(0.0, 0.40, oben - u.y));
	return vec4(c, 0.55);
}

// Flamme von innen nach außen: 0 = Kern (fast weiß), 1 = Rand (rot)
vec3 glutfarbe(float t) {
	vec3 c = mix(hex(0xfff6c0), hex(0xffd23b), smoothstep(0.0, 0.35, t));
	c = mix(c, hex(0xff8a1c), smoothstep(0.30, 0.65, t));
	return mix(c, hex(0xe8301a), smoothstep(0.65, 1.0, t));
}

// Selbstleuchtende Flamme: zum Betrachter hin heiß, am Rand rot, mit züngelnden Streifen
vec4 flammenfarbe(vec3 p, vec3 n, float kalt) {
	float t = 1.0 - clamp(dot(n, zum_betrachter()), 0.0, 1.0);
	float zunge = rausch(p * 9.0 + vec3(0.0, -2.0 * j[3].w, 0.0)) - 0.5;
	return vec4(glutfarbe(clamp(0.10 + pow(t, 0.7) * 0.80 + 0.45 * zunge + kalt, 0.0, 1.0)), 2.0);
}

// Züngelnde Flamme von a aus in Richtung ri: unten bauchig, oben spitz
float flamme(vec3 p, vec3 a, vec3 ri, float lang, float dick, float phase) {
	vec3 q = p - a;
	float h = clamp(dot(q, ri) / lang, 0.0, 1.0);
	vec3 quer = abs(ri.y) > 0.7 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec3 wank = (vec3(1.0, 0.0, 0.0) * sin(phase + h * 4.0) + quer * cos(phase * 2.0 + h * 5.0)) * 0.13 * lang * h;
	float r = dick * (0.55 + 2.6 * h) * pow(1.0 - h, 1.35) * 1.25;
	r *= 1.0 + 0.30 * (rausch(q * (0.9 / dick) - ri * phase * 1.2) - 0.5) * smoothstep(0.0, 0.3, h);
	return (length(q - ri * h * lang - wank) - r) * 0.55;
}
