// Papas Werkstatt: weiche Tapete mit kleinen Sternen, Holzpaneel, Fenster in die Nacht. dunkel = 1: Licht aus
shader_type canvas_item;
render_mode unshaded;

#include "res://shaders/geheim/raum.gdshaderinc"

uniform float dunkel : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fenster;           // xy = Mitte (Weltpunkt), zw = halbe Größe
uniform vec2 lampe;             // Weltpunkt des Lichts

varying vec2 welt;

void vertex() {
	welt = ursprung + UV * groesse;
}

float stern(vec2 p, float r) {
	float w = atan(p.x, -p.y);
	float z = abs(fract(w / TAU * 5.0 + 0.5) - 0.5) * 2.0;
	return smoothstep(1.0, -1.0, length(p) - r * mix(1.0, 0.52, z));
}

float kasten(vec2 p, vec2 h, float r) {
	vec2 q = abs(p) - h + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = welt - ecke;
	float paneel = raum.y - 168.0;
	// Tapete: gewebter Stoff mit Sternchen, versetzt gedruckt
	float stoff = 0.94 + 0.07 * rau(p * vec2(0.55, 0.14)) + 0.05 * rau(p * vec2(0.12, 0.6));
	float bahn = smoothstep(0.0, 6.0, abs(fract(p.x / 96.0) - 0.5) * 96.0);
	vec3 c = lin(vec3(0.98, 0.80, 0.62)) * stoff * mix(0.86, 1.0, bahn);
	vec2 k = p / vec2(96.0, 84.0);
	k.x += 0.5 * mod(floor(k.y), 2.0);
	float muster = stern((fract(k) - 0.5) * vec2(96.0, 84.0), 11.0);
	c = mix(c, lin(vec3(1.0, 0.93, 0.74)), muster * 0.8);
	// Holz unten: Bretter mit Fase und Maserung
	if (p.y > paneel) {
		float x = p.x / 88.0;
		float b = abs(fract(x) - 0.5) * 2.0;
		float maser = rau(vec2(p.x * 0.35 + z1(vec2(floor(x), 2.0)) * 90.0, p.y * 0.022)) * 0.6 + rau(vec2(p.x * 1.1, p.y * 0.05)) * 0.4;
		vec3 holz = mix(lin(vec3(0.62, 0.36, 0.20)), lin(vec3(0.84, 0.56, 0.32)), maser) * (0.86 + 0.22 * z1(vec2(floor(x), 7.0)));
		holz *= mix(1.0, 0.42, smoothstep(0.90, 1.0, b));
		holz *= 1.0 + 0.35 * smoothstep(0.90, 0.78, b) * smoothstep(0.66, 0.80, b) * step(fract(x), 0.5);
		c = holz;
	}
	float leiste = p.y - paneel;
	float rund = 1.0 - pow(abs(leiste) / 11.0, 2.0);
	if (abs(leiste) < 11.0) c = lin(vec3(0.90, 0.64, 0.38)) * (0.55 + 0.55 * rund - 0.25 * leiste / 11.0);
	c *= mix(1.0, 0.66, smoothstep(30.0, 11.0, leiste) * step(11.0, leiste));
	// Fenster: draußen ist Nacht, Papa arbeitet wieder viel zu lange
	vec2 f = welt - fenster.xy;
	float d = kasten(f, fenster.zw, 14.0);
	c *= mix(0.62, 1.0, smoothstep(0.0, 26.0, kasten(f - vec2(4.0, 9.0), fenster.zw + 12.0, 18.0)));
	if (d < 14.0) {
		float w = 1.0 - pow(abs(d - 5.0) / 9.0, 2.0);
		c = lin(vec3(0.97, 0.95, 0.92)) * (0.60 + 0.42 * w - 0.14 * clamp(f.y / fenster.w, -1.0, 1.0));
	}
	if (d < -3.0) {
		vec3 nacht = mix(lin(vec3(0.10, 0.09, 0.32)), lin(vec3(0.38, 0.25, 0.58)), clamp(f.y / fenster.w * 0.5 + 0.5, 0.0, 1.0));
		vec2 kk = floor(f / 15.0);
		nacht += vec3(1.0, 0.95, 0.75) * step(0.86, z1(kk)) * smoothstep(0.14, 0.03, length(fract(f / 15.0) - 0.5)) * (0.6 + 0.4 * sin(TIME * 2.0 + z1(kk) * 30.0));
		vec2 mo = f - vec2(fenster.z * 0.42, -fenster.w * 0.40);
		float mond = smoothstep(20.0, 18.0, length(mo)) * smoothstep(15.0, 18.0, length(mo - vec2(9.0, -5.0)));
		nacht = mix(nacht, vec3(1.5, 1.35, 0.8), mond);
		nacht += vec3(0.30, 0.26, 0.42) * 0.5 / (1.0 + dot(mo, mo) / 900.0);
		c = nacht;
		float kreuz = min(abs(f.x), abs(f.y));
		if (kreuz < 5.0) c = lin(vec3(0.95, 0.93, 0.90)) * (0.7 + 0.35 * (1.0 - kreuz / 5.0));
	}
	// Lampenlicht
	vec2 l = welt - lampe;
	c *= 0.62 + 0.75 / (1.0 + dot(l, l) / 160000.0);
	c *= mix(vec3(1.0), vec3(0.055, 0.05, 0.13), dunkel);
	if (d < -3.0) c += lin(vec3(0.30, 0.26, 0.55)) * 0.25 * dunkel;
	COLOR = vec4(aus(c), 1.0);
}
