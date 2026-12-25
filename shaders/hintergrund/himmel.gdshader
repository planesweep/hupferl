shader_type canvas_item;
render_mode unshaded;
// Himmel: feiner Verlauf mit Dithering, Sonne oder Mond mit weichem Schein und Strahlen, Sterne,
// Nordlicht (Schnee), Regenbogen (Wolken), Meer am Horizont (Wiese) und Blitz.
// Alle Positionen in Spielpixeln (Bildschirm 1280 x 720 oder breiter).

#include "res://shaders/hintergrund/gemeinsam.gdshaderinc"

uniform vec2 groesse = vec2(1280.0, 720.0);
uniform vec3 farbe_oben = vec3(0.25, 0.6, 0.94);
uniform vec3 farbe_mitte = vec3(0.5, 0.75, 0.97);
uniform vec3 farbe_glanz = vec3(0.9, 0.95, 0.95);
uniform vec3 farbe_unten = vec3(0.77, 0.91, 1.0);

uniform vec2 sonne_pos = vec2(1110.0, 120.0);
uniform vec3 sonne_farbe = vec3(1.0, 0.93, 0.45);
uniform float sonne_r = 38.0;
uniform float mond = 0.0;          // 0 = Sonne, 1 = Mond
uniform float strahlen = 1.0;
uniform float schein = 1.0;

uniform float sterne = 0.0;
uniform float sterne_wunder = 0.0;  // bunte, wandernde Glitzersterne in der Wunder-Zeit
uniform float sterne_versatz = 0.0;

uniform float nordlicht = 0.0;
uniform float nordlicht_versatz = 0.0;

uniform float regenbogen = 0.0;
uniform vec2 regenbogen_pos = vec2(450.0, 540.0);
uniform float regenbogen_r = 330.0;

uniform float meer = 0.0;
uniform float meer_y = 430.0;
uniform vec3 meer_farbe = vec3(0.37, 0.78, 0.91);
uniform vec3 meer_dunst = vec3(0.8, 0.92, 0.98);
uniform float meer_versatz = 0.0;

uniform float wasser = 0.0;        // unter Wasser: Oberfläche oben, Lichtbahnen
uniform vec3 wasser_licht = vec3(0.8, 1.0, 0.95);
uniform float wasser_versatz = 0.0;

uniform vec2 blitz_pkt[16];
uniform int blitz_anzahl = 0;
uniform float blitz = 0.0;         // Helligkeit des Blitzstrahls
uniform float blitz_hell = 0.0;    // Aufhellen des ganzen Himmels

vec3 verlauf(float y) {
	// weiche Übergänge zwischen den Stützfarben (in sRGB gemischt wie gemalt, dann linear)
	vec3 c = mix(farbe_oben, farbe_mitte, smoothstep(0.0, 0.42, y));
	c = mix(c, farbe_glanz, smoothstep(0.34, 0.64, y));
	c = mix(c, farbe_unten, smoothstep(0.6, 1.0, y));
	return lin(c);
}

float strecke(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
	return length(pa - ba * h);
}

// Sterne in Zellen: je Zelle ein Stern, die hellen mit kleinem Glitzerkreuz
vec3 sternfeld(vec2 px, float zelle, float saat, float groesse_f) {
	vec2 p = px / zelle;
	vec2 id = floor(p);
	vec2 f = fract(p) - 0.5;
	vec2 r = zufall2(id + saat);
	vec2 o = (r - 0.5) * 0.6;
	vec2 q = (f - o) * zelle;
	float d2 = dot(q, q);
	float hell = pow(zufall(id + saat + 3.17), 5.0);
	float funkeln = 0.55 + 0.45 * sin(TIME * (1.3 + r.x * 2.5) + r.y * 6.2831);
	float kern = exp(-d2 / (0.5 + hell * 1.6) / groesse_f);
	vec2 aq = abs(q) / groesse_f;
	float kreuz = (exp(-aq.x * 0.9) * exp(-aq.y * aq.y * 2.0) + exp(-aq.y * 0.9) * exp(-aq.x * aq.x * 2.0)) * hell;
	vec3 farbe = mix(vec3(1.0, 0.95, 0.85), vec3(0.85, 0.9, 1.0), r.x);
	farbe = mix(farbe, vec3(1.0, 0.85, 0.95), step(0.8, r.y));
	return farbe * (kern * (0.25 + 1.2 * hell) + kreuz * 0.6) * funkeln * step(0.18, zufall(id + saat + 9.1));
}

vec3 wunder_sterne(vec2 px) {
	vec2 p = px + vec2(sterne_versatz * 0.3, -TIME * 26.0);
	vec2 zelle = vec2(150.0, 120.0);
	vec2 id = floor(p / zelle);
	vec2 f = p / zelle - id;
	vec2 r = zufall2(id + 41.0);
	vec2 o = vec2(0.2) + r * 0.6;
	vec2 q = (f - o) * zelle;
	float w = TIME * (1.0 + r.x) + r.y * 6.28;
	q = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * q;
	// fünfzackiger weicher Stern
	float a = atan(q.y, q.x);
	float rad = length(q);
	float zacke = 5.5 + 2.6 * cos(a * 5.0);
	float stern = 1.0 - smoothstep(zacke - 0.8, zacke + 0.8, rad);
	float glanz = exp(-rad * rad / 120.0) * 0.5;
	vec3 farbe = 0.6 + 0.4 * cos(6.2831 * (r.x + vec3(0.0, 0.33, 0.67)));
	return lin(farbe) * (stern * 1.2 + glanz) * (0.6 + 0.4 * sin(TIME * 4.0 + r.y * 9.0));
}

vec3 nordlicht_farbe(vec2 px) {
	vec3 summe = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		float x = px.x * 0.0035 + nordlicht_versatz * (0.6 + fk * 0.3) + fk * 3.7;
		float unterkante = groesse.y * (0.2 + fk * 0.07) + 70.0 * (fbm2(vec2(x * 0.8, TIME * 0.025 + fk)) - 0.5)
				+ 18.0 * sin(x * 2.3 + TIME * 0.15);
		float h = px.y - unterkante;
		float unten = smoothstep(10.0, -6.0, h);
		float oben = exp(h / (90.0 + fk * 30.0));
		float vorhang = unten * oben;
		// senkrechte Fäden, langsam wandernd
		float faeden = 0.45 + 0.55 * wert_rauschen(vec2(px.x * 0.09 + TIME * 0.3 + fk * 11.0, fk));
		faeden *= 0.6 + 0.4 * wert_rauschen(vec2(px.x * 0.02 - TIME * 0.1, 3.0 + fk));
		float t = clamp(-h / 160.0, 0.0, 1.0);
		vec3 farbe = mix(vec3(0.3, 1.0, 0.65), vec3(0.45, 0.6, 1.0), smoothstep(0.1, 0.6, t));
		farbe = mix(farbe, vec3(0.95, 0.45, 0.9), smoothstep(0.55, 1.0, t));
		summe += lin(farbe) * vorhang * faeden * (0.9 - fk * 0.35);
	}
	return summe;
}

vec3 regenbogen_farbe(vec2 px) {
	vec2 d = px - regenbogen_pos;
	float r = length(d);
	float breite = 78.0;
	float t = (r - (regenbogen_r - breite * 0.5)) / breite;
	float band = smoothstep(-0.08, 0.08, t) * smoothstep(1.08, 0.92, t);
	// Spektrum von violett (innen) bis rot (außen), pastellig
	vec3 farbe = 0.5 + 0.5 * cos(6.2831 * (vec3(0.0, 0.33, 0.67) - t * 0.78 + 0.62));
	farbe = mix(farbe, vec3(1.0), 0.18);
	float oben = smoothstep(0.0, -40.0, d.y);   // nur über dem Mittelpunkt, unten verblassend
	return lin(farbe) * band * oben;
}

vec3 meer_farbe_bei(vec2 px, vec3 himmel) {
	float tief = clamp((px.y - meer_y) / 140.0, 0.0, 1.0);
	vec3 c = mix(lin(meer_dunst), lin(meer_farbe), smoothstep(0.0, 1.0, tief));
	// helle Wellenlinien, die glitzern
	vec2 zelle = vec2(46.0, 7.0);
	vec2 p = vec2(px.x + meer_versatz + sin(px.y * 0.3) * 4.0, px.y - meer_y);
	vec2 id = floor(p / zelle);
	vec2 f = p / zelle - id;
	vec2 r = zufall2(id + 5.0);
	float strich = smoothstep(0.5, 0.0, abs(f.y - 0.5)) * smoothstep(0.5, 0.2, abs(f.x - r.x * 0.5 - 0.25) * (1.0 + r.y));
	float funkeln = pow(0.5 + 0.5 * sin(TIME * (1.5 + r.y * 2.0) + r.x * 6.28), 3.0);
	c += lin(vec3(1.0, 0.98, 0.9)) * strich * funkeln * 0.55 * (1.0 - tief * 0.5);
	return c;
}

void fragment() {
	vec2 px = UV * groesse;
	float y = UV.y;
	vec3 c = verlauf(y);

	// Sonne / Mond
	vec2 dv = px - sonne_pos;
	float d = length(dv);
	vec3 sf = lin(sonne_farbe);
	float halo = 0.5 * exp(-d / 60.0) + 0.28 * exp(-d / 190.0) + 0.14 * exp(-d / 520.0);
	c += sf * halo * schein * (1.0 - mond * 0.55);
	if (strahlen > 0.0 && d < 1500.0) {
		// Strahlen: zwei Lagen Rauschen über dem Winkel (am Kreis entlang, damit es keine Naht gibt)
		vec2 ring = dv / max(d, 1.0);
		float st = wert_rauschen(ring * 3.2 + vec2(TIME * 0.03, -TIME * 0.02)) * 0.65
				+ wert_rauschen(ring * 7.5 + vec2(-TIME * 0.05, 5.0)) * 0.35;
		st = smoothstep(0.38, 0.78, st);
		float weg = exp(-d / 430.0) * smoothstep(sonne_r * 0.9, sonne_r * 3.0, d);
		c += sf * st * weg * 0.45 * strahlen;
	}
	float aa = max(fwidth(d), 0.5);
	float scheibe = 1.0 - smoothstep(sonne_r - aa, sonne_r + aa, d);
	if (scheibe > 0.0) {
		vec2 n = dv / sonne_r;
		// Sonne: heller Kern, warmer Rand; Mond: Krater und ein Lichtschimmer oben links
		// weiche Scheibe: warmer Rand, heller Kern, Licht von oben links
		float r = length(n);
		vec3 sonne_kern = mix(sf * 1.05, lin(vec3(1.0, 0.99, 0.9)) * 1.25, smoothstep(1.0, 0.15, length(n + vec2(0.25, 0.3))));
		sonne_kern *= 1.0 - 0.12 * smoothstep(0.6, 1.0, r);
		float krater = smoothstep(0.55, 0.8, wert_rauschen(n * 4.0 + 3.0)) * 0.25
				+ smoothstep(0.6, 0.85, wert_rauschen(n * 9.0 + 7.0)) * 0.15;
		vec3 mond_c = sf * (1.05 - krater) * (0.85 + 0.25 * clamp(-n.x - n.y + 0.4, 0.0, 1.0));
		vec3 scheibe_c = mix(sonne_kern, mond_c, mond);
		c = mix(c, scheibe_c, scheibe);
	}

	// Sterne (Abend und Nacht) – unten am Horizont blasser
	if (sterne > 0.0) {
		vec2 sp = px + vec2(sterne_versatz, 0.0);
		vec3 s = sternfeld(sp, 46.0, 1.0, 1.0) + sternfeld(sp * 1.3 + 17.0, 34.0, 7.0, 0.7) * 0.7;
		c += lin(vec3(1.0)) * s * sterne * smoothstep(0.75, 0.15, y) * (1.0 - scheibe);
	}
	if (sterne_wunder > 0.0) {
		c += wunder_sterne(px) * sterne_wunder * smoothstep(0.8, 0.3, y);
	}
	if (nordlicht > 0.0) {
		c += nordlicht_farbe(px) * nordlicht;
	}
	if (regenbogen > 0.0) {
		// zum Fuß hin ausblenden, sonst blitzt er zwischen den Hügeln hervor
		float fuss = 1.0 - smoothstep(regenbogen_pos.y - regenbogen_r * 0.72, regenbogen_pos.y - regenbogen_r * 0.42, px.y);
		c = mix(c, c + regenbogen_farbe(px) * 0.9, regenbogen * fuss);
	}
	if (meer > 0.0) {
		float kante = smoothstep(meer_y - 0.75, meer_y + 0.75, px.y);
		c = mix(c, meer_farbe_bei(px, c), kante * meer);
	}

	if (wasser > 0.0) {
		// Wasseroberfläche: welliges helles Band ganz oben
		float wy = 26.0 + 5.0 * sin(px.x * 0.021 + TIME * 0.9) + 3.0 * sin(px.x * 0.053 - TIME * 1.3);
		float flaeche = smoothstep(wy + 26.0, wy - 4.0, px.y);
		float glitzer = smoothstep(0.92, 1.0, sin(px.x * 0.11 + sin(px.x * 0.031 + TIME) * 3.0 + TIME * 2.0));
		c = mix(c, lin(wasser_licht) * (1.05 + glitzer * 0.4), flaeche * 0.55 * wasser);
		// Lichtbahnen von oben, schräg und langsam wandernd
		float x0 = px.x + wasser_versatz + px.y * 0.32;
		float b = (0.5 + 0.5 * sin(x0 * 0.011 + TIME * 0.12)) * (0.5 + 0.5 * sin(x0 * 0.027 - TIME * 0.21 + 1.7));
		c += lin(wasser_licht) * b * b * exp(-px.y / 380.0) * 0.34 * wasser;
	}

	// Blitz: heller Kern, weicher Schein, ganzer Himmel kurz heller
	if (blitz > 0.0 || blitz_hell > 0.0) {
		float dm = 1e6;
		for (int i = 0; i < blitz_anzahl - 1; i++) {
			dm = min(dm, strecke(px, blitz_pkt[i], blitz_pkt[i + 1]));
		}
		float kern = 1.0 - smoothstep(1.0, 2.6, dm);
		vec3 bf = lin(vec3(0.85, 0.82, 1.0));
		c += bf * (exp(-dm / 22.0) * 0.8 + kern * 3.0) * blitz;
		c += bf * blitz_hell * 0.55;
	}
	COLOR = vec4(ausgabe_gezittert(c, FRAGCOORD.xy), 1.0);
}
