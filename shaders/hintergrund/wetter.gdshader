shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Wetter und Schwebendes (scripts/wetter.gd): ein MultiMesh je Schicht, jede Bewegung hier im Vertex-Teil.
// Jedes Teilchen läuft in einem Feld, das größer ist als das Bild, und tritt außerhalb des Bildes wieder ein.
// Alle Geschwindigkeiten sind ganzzahlige Vielfache der Phasen (0..1): so springt nichts, wenn eine Phase umläuft.
// INSTANCE_CUSTOM: Startplatz x, y (0..1), Rang (0 = immer da, 1 = nur bei voller Menge), Zufall.

#include "res://shaders/hintergrund/gemeinsam.gdshaderinc"

const int FLOCKE = 0;
const int GLUT = 1;
const int ASCHE = 2;
const int BLASE = 3;
const int FUNKE = 4;
const int KONFETTI = 5;
const int STREUSEL = 6;
const int SCHIRMCHEN = 7;
const int STERN = 8;
const int FEDER = 9;

uniform int form = 0;
uniform vec2 feld = vec2(1400.0, 840.0);
uniform vec2 versatz = vec2(0.0);      // Kamera, schon mit der Tiefe verrechnet
uniform float rand = 60.0;
uniform vec2 phase = vec2(0.0);        // Weg in Feldbreiten/-höhen, Einheit der Vielfachen
uniform vec2 richtung = vec2(1.0);     // Vorzeichen der Bewegung
uniform float takt = 0.0;              // läuft in 60 s einmal um: Taumeln, Drehen, Glimmen
uniform vec2 groesse = vec2(2.0, 4.0); // Halbmesser von/bis
uniform float taumeln = 20.0;          // Ausschlag in Pixeln
uniform float drehen = 1.0;            // 0 = steht fest und schaukelt nur
uniform float menge = 1.0;
uniform float deck = 0.8;
uniform float unscharf = 0.0;          // 0 = scharf, 1 = ganz weich
uniform float licht = 1.0;
uniform float bunt = 0.0;
uniform float blende = 1.0;
uniform vec3 farben[4];
uniform int farben_zahl = 1;

varying flat vec3 v_farbe;
varying flat vec4 v_zufall;   // Deckung, Kippen, Zufall, weiche Kante in Einheiten des Halbmessers
varying flat vec2 v_oben;     // Licht von oben links, in das gedrehte Teilchen umgerechnet
varying vec2 v_p;

vec3 regenbogen(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void vertex() {
	vec4 z = INSTANCE_CUSTOM;
	vec4 y = fract(z.wxyz * vec4(7.13, 11.7, 5.31, 9.77) + z.yzwx * 3.1);   // weitere Zufallszahlen
	vec2 k = 2.0 + floor(y.xy * 2.999);
	vec2 ort = mod((z.xy + richtung * k * phase) * feld + versatz, feld) - rand;
	float dreh = floor(3.0 + y.z * 5.0);
	float w1 = TAU * (takt * dreh + z.w);
	float w2 = TAU * (takt * (dreh + 2.0) + y.w);
	ort += vec2(sin(w1) + 0.4 * sin(w2), 0.35 * cos(w2)) * taumeln;

	float r = mix(groesse.x, groesse.y, pow(y.w, 1.3));
	// neue Teilchen wachsen, statt aufzutauchen
	float da = smoothstep(0.0, 0.12, menge - z.z * 0.88);
	r *= 0.4 + 0.6 * da;

	float winkel = TAU * (z.w + takt * dreh * 2.0 * (y.x > 0.5 ? 1.0 : -1.0));
	if (drehen < 0.5) {
		winkel = 0.35 * sin(w1) + 0.2;
	}
	float c = cos(winkel);
	float s = sin(winkel);
	v_p = VERTEX * 1.0;
	v_oben = vec2(-0.55 * c - 0.83 * s, 0.55 * s - 0.83 * c);
	VERTEX = ort + mat2(vec2(c, s), vec2(-s, c)) * VERTEX * r * step(0.001, da);

	float kipp = sin(TAU * (takt * dreh * 4.0 + y.y));
	vec3 f = farben[int(min(floor(y.z * float(farben_zahl)), float(farben_zahl - 1)))];
	f = mix(f, mix(regenbogen(fract(z.w + takt * 4.0)), vec3(1.0), 0.6), bunt * 0.85);
	v_farbe = lin(f) * mix(licht, 1.0, bunt);
	// Glimmen: langsam und nie ganz aus
	float glimm = 1.0;
	if (form == GLUT || form == FUNKE || form == STERN) {
		glimm = 0.72 + 0.28 * sin(TAU * (takt * (8.0 + dreh * 2.0) + y.x));
	}
	v_zufall = vec4(da * deck * blende * glimm, kipp, z.w, 1.0 / max(r, 0.5));
}

float strecke(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

void fragment() {
	vec2 p = v_p;
	float l = length(p);
	float px = max(fwidth(p.x) + fwidth(p.y), v_zufall.w * 0.4) * 0.6;
	float weich = max(px, unscharf);
	float a = 0.0;
	float glanz = 0.0;     // Anteil, der nur leuchtet statt zu decken
	vec3 c = v_farbe;
	float hell = 0.5 + 0.5 * clamp(dot(p, v_oben), -1.0, 1.0);

	if (form == FLOCKE) {
		// weicher Bausch mit leicht welligem Rand
		float w = atan(p.y, p.x);
		float r = 0.76 + 0.02 * sin(w * 3.0 + v_zufall.z * 40.0) + 0.02 * sin(w * 2.0 - v_zufall.z * 90.0);
		a = 1.0 - smoothstep(r - max(weich, 0.3), r + 0.18, l);
		c *= mix(vec3(0.6, 0.72, 0.98), vec3(1.06), hell);
	} else if (form == GLUT) {
		float kern = 1.0 - smoothstep(0.12, 0.34, l);
		float hof = max(0.0, 1.0 - l);
		hof *= hof * 0.38;
		a = max(kern, hof);
		glanz = 0.75;
		c = mix(c, c + vec3(0.35, 0.22, 0.06), kern);
	} else if (form == ASCHE) {
		vec2 q = p * vec2(1.0, 1.0 / (0.35 + 0.65 * abs(v_zufall.y)));
		float w = atan(q.y, q.x);
		float r = 0.7 + 0.13 * sin(w * 2.0 + v_zufall.z * 30.0) + 0.09 * sin(w * 5.0 + v_zufall.z * 70.0);
		a = 1.0 - smoothstep(r - weich - 0.1, r + weich, length(q));
		c *= 0.6 + 0.7 * hell;
	} else if (form == BLASE) {
		float innen = 1.0 - smoothstep(0.9 - weich, 0.9 + weich * 0.5, l);
		float saum = smoothstep(0.45, 0.9, l) * innen;
		float g1 = 1.0 - smoothstep(0.1, 0.24, length(p - v_oben * 0.5));
		float g2 = (1.0 - smoothstep(0.04, 0.16, abs(l - 0.68))) * smoothstep(0.75, 1.0, dot(p, -v_oben) / max(l, 0.01));
		a = innen * 0.1 + saum * saum * 0.62;
		float g = max(g1 * 0.95, g2 * 0.45) * innen;
		c = mix(c, vec3(1.0), g);
		a = max(a, g);
		glanz = 0.25;
	} else if (form == FUNKE) {
		// Leuchtpunkt mit feinem, weichem Vierstern
		vec2 q = abs(p);
		float kern = 1.0 - smoothstep(0.08, 0.26, l);
		float strahl = max(0.0, 1.0 - l) * exp(-min(q.x, q.y) * 16.0) * 0.5;
		float hof = max(0.0, 1.0 - l);
		a = max(max(kern, strahl), hof * hof * 0.3);
		glanz = 0.7;
		c = mix(c, c + vec3(0.3), kern);
	} else if (form == KONFETTI) {
		// Papierstück, das sich im Fallen überschlägt
		float kipp = v_zufall.y;
		vec2 b = vec2(0.62, 0.42 * max(abs(kipp), 0.12));
		vec2 q = abs(p) - b + 0.07;
		float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 0.07;
		a = 1.0 - smoothstep(-weich, weich, d);
		c *= kipp > 0.0 ? 0.8 + 0.3 * kipp : 0.74;
	} else if (form == STREUSEL) {
		float d = strecke(p, vec2(-0.55, 0.0), vec2(0.55, 0.0)) - 0.27;
		a = 1.0 - smoothstep(-weich, weich, d);
		c *= 0.62 + 0.5 * hell;
		vec2 g = vec2(clamp(p.x, -0.4, 0.4), 0.0) + v_oben * 0.12;
		c += 0.35 * (1.0 - smoothstep(0.02, 0.13, length(p - g)));
	} else if (form == SCHIRMCHEN) {
		// Pusteblume: Härchen als Fächer auf dünnem Stiel, unten der Samen
		vec2 fuss = vec2(0.0, 0.12);
		vec2 q = p - fuss;
		float w = atan(q.x, -q.y);
		float lq = length(q);
		float fach = 1.0 - smoothstep(1.05, 1.2, abs(w));
		float haar = 0.5 + 0.5 * cos(w * 17.0);
		haar = mix(haar * haar, 0.4, clamp(px * 6.0, 0.0, 1.0));
		float bausch = fach * haar * smoothstep(0.0, 0.25, lq) * (1.0 - smoothstep(0.7, 0.98, lq));
		float saum = fach * smoothstep(0.55, 0.85, lq) * (1.0 - smoothstep(0.85, 1.05, lq)) * 0.4;
		float stiel = 1.0 - smoothstep(0.0, weich + 0.03, strecke(p, fuss, vec2(0.0, 0.72)) - 0.015);
		float samen = 1.0 - smoothstep(-weich, weich, length((p - vec2(0.0, 0.8)) * vec2(1.7, 1.0)) - 0.14);
		a = max(max(bausch * 0.8, saum), max(stiel * 0.6, samen));
		c = mix(c, lin(vec3(0.58, 0.42, 0.28)), max(samen, stiel * 0.5));
	} else if (form == STERN) {
		// runder, dicker Stern
		float w = atan(p.x, -p.y);
		float r = 0.62 + 0.16 * cos(w * 5.0);
		a = 1.0 - smoothstep(r - max(weich, 0.08), r + weich, l);
		float hof = max(0.0, 1.0 - l);
		a = max(a, hof * 0.25);
		glanz = 0.35;
		c *= 0.8 + 0.35 * hell;
	} else {
		// Feder: gebogenes Blatt mit Kiel und Kerben
		vec2 q = p;
		q.y -= 0.22 * (q.x * q.x - 0.4);
		q.y /= 0.45 + 0.55 * abs(v_zufall.y);
		float t = clamp((q.x + 0.85) / 1.7, 0.0, 1.0);
		float breit = 0.36 * sqrt(max(t * (1.0 - t * t), 0.0)) * 1.55;
		breit -= 0.05 * smoothstep(0.55, 1.0, sin((q.x + abs(q.y) * 0.9) * 17.0)) * step(0.12, t);
		a = (1.0 - smoothstep(-weich, weich, abs(q.y) - breit)) * step(abs(q.x), 0.86);
		float kiel = 1.0 - smoothstep(0.0, weich + 0.03, strecke(q, vec2(-0.98, 0.0), vec2(0.6, 0.0)) - 0.012);
		c *= mix(vec3(0.86, 0.84, 1.0), vec3(1.08), smoothstep(-0.3, 0.3, dot(p, v_oben)));
		c = mix(c, c * 0.72, kiel * a);
		a = max(a, kiel * 0.8);
	}
	// nichts darf die Kante des Vierecks berühren
	a *= (1.0 - smoothstep(0.92, 1.0, max(abs(p.x), abs(p.y)))) * v_zufall.x;
	COLOR = vec4(ausgabe(c) * a, a * (1.0 - glanz));
}
