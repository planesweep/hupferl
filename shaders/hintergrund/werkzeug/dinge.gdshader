shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Erzeuger: einzelne weiche 3D-Dinge (Bäume, Blumen, Türme, Mühle ...) per Raymarching.
// Ausgabe als Lichtkanäle: R = direktes Licht mit Glanz, G = Umgebung/Mulden,
// B = Werkstoff (0 / 0.5 / 1, der mittlere berührt die beiden anderen), A = Deckung.

#include "res://shaders/hintergrund/werkzeug/sdf.gdshaderinc"

uniform int art = 0;
uniform float beulen = 0.0;      // Knet-/Filzbeulen (Stärke in Spielpixeln)
uniform float glanz = 0.35;
uniform float umwickeln = 0.3;   // weiches Licht (Filz, Watte)
uniform float fluegel_stand = 0.0;   // Flügelstellung -1 (unten) .. 1 (oben)

float zw(float k) { return hash1(saat * 13.1 + k); }   // feste Zufallszahl je Ding
// dreht einen entlang y liegenden Körper so, dass er zur Kamera (z) zeigt, etwas nach rechts
vec3 dreh3_z(vec3 p) { p.yz = dreh(-1.45) * p.yz; p.xz = dreh(0.35) * p.xz; return p; }
vec3 dreh3_xy(vec3 p, float a) { p.xy = dreh(a) * p.xy; return p; }

// ------------------------------------------------------------ Baum mit runder Krone und Äpfeln
float baum(vec3 p, out float m) {
	float hoehe = 30.0 + zw(1.0) * 10.0;
	float stamm = sd_kegel(p - vec3(0.0, hoehe * 0.5, 0.0), hoehe * 0.5, 5.0, 3.2);
	vec3 mitte = vec3(0.0, hoehe + 14.0, 0.0);
	float krone = sd_ellipsoid(p - mitte, vec3(20.0, 17.0, 17.0));
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		float a = fk / 6.0 * 6.2831 + zw(fk + 3.0);
		vec3 c = mitte + vec3(cos(a) * 13.0, sin(a) * 9.0 + 2.0, (zw(fk + 9.0) - 0.3) * 10.0);
		krone = smin(krone, sd_kugel(p - c, 10.0 + zw(fk + 5.0) * 4.0), 6.0);
	}
	krone += (fbm(p / 5.0, 2) - 0.5) * 2.2;
	float d = smin(stamm, krone, 4.0);
	m = stamm < krone ? 0.0 : 0.5;
	if (zw(20.0) < 0.6) {
		float apfel = 1e9;
		for (int k = 0; k < 5; k++) {
			float fk = float(k);
			float a = fk * 2.4 + zw(fk + 30.0);
			vec3 r = normalize(vec3(cos(a) * 1.1, sin(a) * 0.8, 0.9));
			apfel = min(apfel, sd_kugel(p - (mitte + r * vec3(20.0, 17.0, 17.0) * 0.98), 3.2));
		}
		if (apfel < d) {
			m = 1.0;
		}
		d = min(d, apfel);
	}
	return d;
}

// ------------------------------------------------------------ Kahler Baum (düstere Stimmung)
float ast(vec3 p, vec3 a, vec3 b, float r1, float r2) {
	vec3 pa = p - a;
	vec3 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(r1, r2, h);
}

float baum_kahl(vec3 p, out float m) {
	m = 0.0;
	float hoehe = 58.0 + zw(1.0) * 20.0;
	vec3 q = p;
	q.x += sin(q.y * 0.08 + zw(2.0) * 6.0) * 3.0;
	float d = ast(q, vec3(0.0, -2.0, 0.0), vec3(3.0, hoehe, 0.0), 5.5, 1.6);
	for (int k = 0; k < 5; k++) {
		float fk = float(k);
		float y = hoehe * (0.4 + fk * 0.12);
		float seite = mod(fk, 2.0) * 2.0 - 1.0;
		vec3 a = vec3(1.5 + fk * 0.3, y, 0.0);
		vec3 b = a + vec3(seite * (14.0 + zw(fk) * 10.0), 10.0 + zw(fk + 4.0) * 10.0, (zw(fk + 8.0) - 0.5) * 12.0);
		d = smin(d, ast(q, a, b, 2.4 - fk * 0.25, 0.9), 2.5);
		vec3 c = b + vec3(seite * 6.0, 6.0 + zw(fk + 11.0) * 4.0, 0.0);
		d = smin(d, ast(q, mix(a, b, 0.7), c, 1.2, 0.6), 1.5);
	}
	return d + (fbm(p / 3.0, 2) - 0.5) * 0.8;
}

// ------------------------------------------------------------ Blume (Stängel, Blüte, Mitte)
float blume(vec3 p, out float m) {
	float stiel = ast(p, vec3(0.0, -1.0, 0.0), vec3(0.6, 14.0, 0.0), 1.0, 0.8);
	vec3 blatt_pos = vec3(2.5, 5.0, 0.5);
	float blatt = sd_ellipsoid(p - blatt_pos, vec3(3.5, 1.4, 2.0));
	stiel = min(stiel, blatt);
	vec3 mitte = vec3(0.6, 16.5, 1.5);
	vec3 q = p - mitte;
	q.yz = dreh(-0.35) * q.yz;
	float bluete = 1e9;
	for (int k = 0; k < 5; k++) {
		float a = float(k) / 5.0 * 6.2831 + zw(1.0);
		vec3 r = q - vec3(cos(a), sin(a), 0.0) * 3.6;
		r.xy = dreh(-a) * r.xy;
		bluete = smin(bluete, sd_ellipsoid(r, vec3(3.0, 2.3, 1.2)), 1.0);
	}
	float kern = sd_kugel(q - vec3(0.0, 0.0, 1.0), 2.0);
	float d = min(min(stiel, bluete), kern);
	m = d == stiel ? 0.0 : (d == bluete ? 0.5 : 1.0);
	return d;
}

// ------------------------------------------------------------ Felsturm aus Filz mit Moos-Kappe
float turm(vec3 p, out float m) {
	float hoehe = 95.0 + zw(1.0) * 105.0;
	float r = 26.0 + zw(2.0) * 18.0;
	float d = 1e9;
	float band = 1e9;
	float stufe = hoehe / 3.0;
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float rk = r * (1.0 - fk * 0.13);
		vec3 c = vec3((zw(fk + 4.0) - 0.5) * 6.0, stufe * (fk + 0.5), 0.0);
		float teil = sd_zylinder(p - c, stufe * 0.5 - 3.0, rk - 4.0) - 4.0;
		d = smin(d, teil, 5.0);
		band = min(band, abs(p.y - stufe * (fk + 1.0)) - 1.6);
	}
	d += (fbm(p / 7.0, 3) - 0.5) * 3.5;
	vec3 kc = vec3(0.0, hoehe + 1.0, 0.0);
	float moos = sd_ellipsoid(p - kc, vec3(r * 0.95, 9.0, r * 0.95));
	moos = smin(moos, sd_kugel(p - kc - vec3(-r * 0.3, 6.0, 4.0), 8.0), 4.0);
	moos = smin(moos, sd_kugel(p - kc - vec3(r * 0.35, 4.0, -3.0), 6.5), 4.0);
	moos += (fbm(p / 3.0, 2) - 0.5) * 2.0;
	float ges = smin(d, moos, 3.0);
	m = moos < d + 1.0 ? 1.0 : (band < 0.0 && p.y < hoehe - 4.0 ? 0.0 : 0.5);
	return ges;
}

// ------------------------------------------------------------ Windmühle (Rumpf, Dach, Tür) und Flügel
float muehle(vec3 p, out float m) {
	float rumpf = sd_kegel(p - vec3(0.0, 36.0, 0.0), 36.0, 21.0, 15.0) - 2.0;
	rumpf += (fbm(p / 4.0, 2) - 0.5) * 1.2;
	float dach = sd_ellipsoid(p - vec3(0.0, 74.0, 0.0), vec3(19.0, 15.0, 19.0));
	dach = smax(dach, 70.0 - p.y, 2.0);
	float tuer = sd_box(p - vec3(0.0, 8.0, 19.5), vec3(5.5, 9.0, 3.0), 2.5);
	float fenster = sd_kugel(p - vec3(0.0, 46.0, 14.5), 4.0);
	float holz = min(tuer, fenster);
	float naben = sd_zylinder((p - vec3(0.0, 62.0, 18.0)).xzy, 4.0, 3.5);
	holz = min(holz, naben);
	float d = min(min(rumpf, dach), holz);
	m = d == holz ? 0.0 : (d == rumpf ? 0.5 : 1.0);
	return d;
}

float fluegel(vec3 p, out float m) {
	float rahmen = 1e9;
	float tuch = 1e9;
	for (int k = 0; k < 4; k++) {
		float a = float(k) * 1.5708 + 0.3;
		vec3 q = p;
		q.xy = dreh(a) * q.xy;
		rahmen = min(rahmen, sd_box(q - vec3(0.0, 27.0, 0.0), vec3(1.6, 27.0, 1.4), 0.8));
		vec3 t = q - vec3(6.5, 33.0, -0.5);
		float segel = sd_box(t, vec3(5.0, 19.0, 0.6), 0.5);
		segel += sin(t.y * 0.5) * 0.3;
		tuch = min(tuch, segel);
		// Querstreben
		for (int j = 0; j < 4; j++) {
			rahmen = min(rahmen, sd_box(q - vec3(5.5, 17.0 + float(j) * 10.0, 0.5), vec3(6.0, 0.6, 0.6), 0.3));
		}
	}
	float nabe = sd_kugel(p, 4.5);
	float d = min(min(rahmen, tuch), nabe);
	m = d == rahmen ? 0.0 : (d == tuch ? 0.5 : 1.0);
	return d;
}

// Zwei Flügel, seitlich gesehen: Gelenk bei p = 0, Abstand z0 von der Mitte, Höhenwinkel w.
// Größe r: x = Breite, y = Länge, z = Dicke. zacken > 0 schneidet runde Bögen in die Hinterkante.
float fluegel_paar(vec3 p, float w, float z0, vec3 r, float zacken) {
	float d = 1e9;
	for (int s = -1; s <= 1; s += 2) {
		vec3 q = p - vec3(0.0, 0.0, float(s) * z0);
		vec2 dir = vec2(sin(w), cos(w) * float(s));      // (y, z)
		float u = dot(q.yz, dir);
		float v = q.y * dir.y - q.z * dir.x;
		vec3 l = vec3(q.x, u - r.y, v);
		float f = sd_ellipsoid(l, r);
		if (zacken > 0.0) {
			float z = sd_kugel(vec3(mod(l.x + 20.0, zacken * 1.55) - zacken * 0.775, l.y - r.y, l.z), zacken);
			f = smax(f, -z, 1.0);
		}
		d = min(d, f);
	}
	return d;
}

// ------------------------------------------------------------ Vogel (seitlich, Flügel in drei Stellungen)
float vogel(vec3 p, out float m) {
	float koerper = sd_ellipsoid(p - vec3(0.0, 0.0, 0.0), vec3(8.0, 5.6, 5.6));
	koerper = smin(koerper, sd_kugel(p - vec3(6.5, 3.2, 0.0), 4.4), 2.5);
	koerper = smin(koerper, sd_ellipsoid(p - vec3(-8.5, 1.8, 0.0), vec3(4.5, 1.6, 3.0)), 2.0);
	float schnabel = sd_ellipsoid(p - vec3(11.0, 2.6, 0.0), vec3(2.6, 1.3, 1.3));
	// beide Flügel schlagen gemeinsam: Höhenwinkel von unten (-) über "zur Kamera" (0) bis oben (+)
	float fl = fluegel_paar(p - vec3(-0.5, 3.0, 0.0), mix(-0.9, 1.25, fluegel_stand * 0.5 + 0.5), 2.5,
			vec3(6.5, 7.0, 1.7), 0.0);
	float d = min(min(koerper, fl), schnabel);
	m = d == fl ? 0.0 : (d == koerper ? 0.5 : 1.0);
	return d;
}

// ------------------------------------------------------------ Fledermaus (von vorne)
float fledermaus(vec3 p, out float m) {
	float koerper = sd_ellipsoid(p - vec3(0.0, -1.0, 0.0), vec3(4.6, 6.0, 4.0));
	koerper = smin(koerper, sd_kugel(p - vec3(0.0, 5.0, 0.5), 4.2), 2.0);
	for (int s = -1; s <= 1; s += 2) {
		koerper = smin(koerper, sd_ellipsoid(p - vec3(float(s) * 2.6, 9.5, 0.0), vec3(1.4, 2.8, 1.0)), 1.0);
	}
	float a = fluegel_stand * 0.8;
	float fl = 1e9;
	for (int s = -1; s <= 1; s += 2) {
		vec3 q = p - vec3(float(s) * 3.5, 1.0, 0.0);
		q.xy = dreh(float(s) * a) * q.xy;
		q.x *= float(s);
		// Flughaut: drei Bögen mit Zacken am Rand
		float haut = sd_ellipsoid(q - vec3(8.0, 0.0, 0.0), vec3(9.0, 5.0, 0.9));
		haut = smin(haut, sd_ellipsoid(q - vec3(14.0, 1.5, 0.0), vec3(5.0, 4.0, 0.8)), 2.0);
		float zacken = sd_kugel(vec3(mod(q.x, 5.5) - 2.75, q.y + 6.0, q.z), 3.3);
		haut = smax(haut, -zacken, 1.0);
		fl = min(fl, haut);
	}
	float augen = 1e9;
	for (int s = -1; s <= 1; s += 2) {
		augen = min(augen, sd_kugel(p - vec3(float(s) * 1.6, 5.6, 3.8), 1.1));
	}
	float d = min(min(koerper, fl), augen);
	m = d == augen ? 1.0 : (d == koerper ? 0.5 : 0.0);
	return d;
}

// ------------------------------------------------------------ Schmetterling (von vorne)
float falter(vec3 p, out float m) {
	float koerper = ast(p, vec3(0.0, -5.0, 0.0), vec3(0.0, 4.0, 0.0), 1.2, 1.0);
	koerper = min(koerper, sd_kugel(p - vec3(0.0, 5.0, 0.5), 1.6));
	for (int s = -1; s <= 1; s += 2) {
		koerper = min(koerper, ast(p, vec3(float(s) * 0.6, 6.0, 0.6), vec3(float(s) * 2.5, 9.5, 0.6), 0.35, 0.35));
	}
	float b = cos(fluegel_stand * 0.8);   // wie weit die Flügel offen sind
	float fl = 1e9;
	float punkt = 1e9;
	for (int s = -1; s <= 1; s += 2) {
		vec3 q = p;
		q.x = q.x * float(s);
		q.xz = dreh(acos(clamp(b, -1.0, 1.0))) * q.xz;
		float oben = sd_ellipsoid(q - vec3(5.0, 2.8, 0.0), vec3(5.0, 4.4, 0.5));
		float unten = sd_ellipsoid(q - vec3(4.0, -3.2, 0.0), vec3(3.6, 3.2, 0.5));
		fl = min(fl, smin(oben, unten, 1.0));
		punkt = min(punkt, sd_ellipsoid(q - vec3(6.2, 3.6, 0.35), vec3(1.6, 1.4, 0.4)));
	}
	float d = min(min(koerper, fl), punkt);
	m = d == koerper ? 0.0 : (d == fl ? 0.5 : 1.0);
	return d;
}

// ------------------------------------------------------------ Drache in der Ferne (seitlich)
float drache(vec3 p, out float m) {
	float k = sd_ellipsoid(p - vec3(0.0, 0.0, 0.0), vec3(13.0, 6.5, 6.0));
	k = smin(k, ast(p, vec3(9.0, 2.0, 0.0), vec3(17.0, 9.0, 0.0), 3.6, 2.4), 2.5);
	k = smin(k, sd_ellipsoid(p - vec3(20.0, 10.0, 0.0), vec3(5.5, 3.6, 3.4)), 2.0);
	k = smin(k, ast(p, vec3(-10.0, 0.0, 0.0), vec3(-26.0, -4.0, 0.0), 3.4, 1.0), 3.0);
	k = smin(k, ast(p, vec3(-26.0, -4.0, 0.0), vec3(-31.0, 0.0, 0.0), 1.0, 0.7), 1.0);
	// Hörnchen und Rückenzacken (rund)
	k = smin(k, ast(p, vec3(19.0, 13.0, 0.0), vec3(16.0, 17.0, 0.0), 1.0, 0.5), 1.0);
	for (int i = 0; i < 4; i++) {
		k = smin(k, sd_kugel(p - vec3(-6.0 + float(i) * 4.5, 6.0, 0.0), 1.8), 1.5);
	}
	float fl = fluegel_paar(p - vec3(-1.0, 4.0, 0.0), mix(-0.8, 1.2, fluegel_stand * 0.5 + 0.5), 2.5,
			vec3(11.0, 12.0, 1.8), 4.2);
	float auge = sd_kugel(p - vec3(22.5, 11.5, 3.0), 1.1);
	float d = min(min(k, fl), auge);
	m = d == auge ? 1.0 : (d == k ? 0.5 : 0.0);
	return d;
}

// ------------------------------------------------------------ Burg der Endgegner
// Gleiche Grundform für alle Welten, je Welt andere Anbauten (variante):
// 0 Wiese (Efeu, Büsche), 1 Schnee (Schneehauben), 2 Wasser (Korallen, Algen), 3 Wolken (Wolkensockel),
// 4 Vulkan (Glutadern), 5 Drache (Fels mit Kristallen), 6 Finale (Torte mit Zuckerguss und Kirschen).
// Werkstoffe (vier Stufen): 0 Fenster, 1/3 Stein, 2/3 Anbau, 1 Dach. Fuß bei y = 0.
uniform int variante = 0;

float turm_x(int i) { return (float(i) - 1.0) * 66.0; }
float turm_h(int i) { return i == 1 ? 135.0 : 105.0; }

float burg_stein(vec3 p) {
	float mauer = sd_box(p - vec3(0.0, 34.0, 0.0), vec3(80.0, 34.0, 16.0), 4.0);
	float zinnen = sd_box(vec3(mod(p.x + 6.0, 16.0) - 8.0, p.y - 72.0, p.z), vec3(4.5, 5.0, 15.0), 2.0);
	zinnen = max(zinnen, abs(p.x) - 78.0);
	float stein = smin(mauer, zinnen, 1.5);
	for (int i = 0; i < 3; i++) {
		float th = turm_h(i);
		vec3 q = p - vec3(turm_x(i), 0.0, 6.0);
		stein = smin(stein, sd_zylinder(q - vec3(0.0, th * 0.5, 0.0), th * 0.5, 15.0) - 2.0, 3.0);
		// Kranz unter dem Dach
		stein = smin(stein, sd_zylinder(q - vec3(0.0, th - 4.0, 0.0), 4.0, 19.0) - 1.5, 2.0);
	}
	return stein;
}

float burg_dach(vec3 p) {
	float dach = 1e9;
	for (int i = 0; i < 3; i++) {
		float th = turm_h(i);
		float tx = turm_x(i);
		vec3 r = p - vec3(tx, th + 2.0, 6.0);
		// rundliche Zipfelmütze statt spitzer Dreiecke
		float kegel = sd_kegel(r - vec3(0.0, 17.0, 0.0), 17.0, 21.0, 3.0) - 1.5;
		if (variante == 6) {
			// Kirsche obendrauf statt Fahne
			kegel = smin(kegel, sd_kugel(r - vec3(0.0, 40.0, 0.0), 5.5), 2.0);
		} else {
			kegel = smin(kegel, sd_kugel(r - vec3(0.0, 36.0, 0.0), 3.0), 2.0);
			kegel = min(kegel, ast(p, vec3(tx, th + 38.0, 6.0), vec3(tx, th + 52.0, 6.0), 0.8, 0.8));
			kegel = min(kegel, sd_box(p - vec3(tx + 7.0, th + 48.5, 6.0), vec3(6.5, 3.5, 0.6), 0.6));
		}
		dach = min(dach, kegel);
	}
	return dach;
}

float burg_fenster(vec3 p) {
	float f = 1e9;
	for (int i = 0; i < 3; i++) {
		float th = turm_h(i);
		vec3 q = p - vec3(turm_x(i), 0.0, 6.0);
		for (int k = 0; k < 2; k++) {
			f = min(f, sd_box(q - vec3(0.0, th * (0.45 + float(k) * 0.3), 15.5), vec3(3.0, 5.0, 3.0), 2.5));
		}
	}
	f = min(f, sd_box(p - vec3(0.0, 14.0, 16.0), vec3(12.0, 15.0, 3.0), 10.0));
	f = min(f, sd_box(p - vec3(-33.0, 42.0, 16.0), vec3(3.5, 5.0, 3.0), 2.5));
	f = min(f, sd_box(p - vec3(33.0, 42.0, 16.0), vec3(3.5, 5.0, 3.0), 2.5));
	return f;
}

// gestreckter Kristall
float kristall(vec3 p, float h, float r) {
	float s = r / h;
	return sd_oktaeder(vec3(p.x, p.y * s, p.z), r) * 0.9;
}

float burg(vec3 p, out float m) {
	float anbau = 1e9;
	float sockel = 1e9;
	float hub = 0.0;
	if (variante == 3) {
		// dicke Wolke, auf der die Burg steht
		hub = 26.0;
		for (int i = 0; i < 8; i++) {
			float fi = float(i);
			vec3 c = vec3(-98.0 + fi * 28.0, 12.0 + 9.0 * sin(fi * 2.3), 6.0 + 8.0 * cos(fi * 1.7));
			anbau = smin(anbau, sd_kugel(p - c, 22.0 + 6.0 * sin(fi * 1.3 + 1.0)), 6.0);
		}
		anbau = smax(anbau, -p.y - 2.0, 6.0);
		anbau += (fbm(p / 6.0, 2) - 0.5) * 2.5;
	} else if (variante == 5) {
		// Felsen unter der Burg
		hub = 34.0;
		sockel = sd_ellipsoid(p - vec3(0.0, 12.0, 2.0), vec3(114.0, 42.0, 36.0));
		sockel = smax(sockel, p.y - 36.0, 8.0);
		sockel += (fbm(p / 12.0, 3) - 0.5) * 6.0;
	}
	vec3 q = p - vec3(0.0, hub, 0.0);
	float stein_glatt = burg_stein(q);
	float stein = min(stein_glatt, sockel);
	float dach = burg_dach(q);
	float fenster = burg_fenster(q);

	if (variante == 0) {
		// Efeu wächst von unten die Mauern hinauf, Büsche am Fuß
		float n = fbm(q / 9.0 + 3.0, 3);
		float hoehe = 45.0 + 45.0 * fbm(vec3(q.x / 25.0, 1.0, 2.0), 2);
		float feld = (0.56 - n) * 10.0 + max(q.y - hoehe, 0.0) * 0.4;
		anbau = max(stein_glatt - 1.8, feld) + (fbm(q / 1.8, 2) - 0.5) * 0.9;
		for (int i = 0; i < 7; i++) {
			float fi = float(i);
			vec3 c = vec3(-92.0 + fi * 30.0 + 6.0 * sin(fi * 4.0), 3.0, 18.0 + 3.0 * cos(fi * 2.0));
			anbau = min(anbau, sd_kugel(q - c, 9.0 + 2.5 * sin(fi * 2.0)) + (fbm(q / 2.0, 2) - 0.5) * 1.5);
		}
	} else if (variante == 1) {
		// Schneehauben auf allem, was nach oben zeigt, und auf den Dachspitzen
		float n = fbm(q / 7.0, 2);
		anbau = burg_stein(q - vec3(0.0, 6.5, 0.0)) + 1.7 - n * 0.8;
		for (int i = 0; i < 3; i++) {
			float th = turm_h(i);
			vec3 r = q - vec3(turm_x(i), th + 2.0, 6.0);
			float kegel = sd_kegel(r - vec3(0.0, 17.0, 0.0), 17.0, 21.0, 3.0) - 2.0;
			float kante = th + 24.0 + 4.0 * sin(q.x * 0.45 + q.z * 0.3) - q.y;
			anbau = min(anbau, max(kegel, kante));
		}
		// Eiszapfen unter den Zinnen
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			float x = -44.0 + fi * 16.0 + (fi > 2.0 ? 20.0 : 0.0);
			float l = 7.0 + 5.0 * fract(fi * 0.618);
			anbau = min(anbau, sd_kegel(q - vec3(x, 66.0 - l * 0.5, 17.0), l * 0.5, 0.3, 2.0));
		}
	} else if (variante == 2) {
		// Korallen am Fuß, Algen hängen von Zinnen und Türmen (Dach-Werkstoff, wie bewachsene Dächer)
		for (int i = 0; i < 7; i++) {
			float fi = float(i);
			vec3 c = vec3(-92.0 + fi * 30.0 + 6.0 * sin(fi * 5.0), -2.0, 19.0 + 3.0 * cos(fi * 3.0));
			float hk = 16.0 + 10.0 * fract(fi * 0.71);
			float k = ast(q, c, c + vec3(0.0, hk, 0.0), 3.2, 2.0);
			k = smin(k, ast(q, c + vec3(0.0, hk * 0.45, 0.0), c + vec3(-8.0, hk * 0.95, 1.0), 2.2, 1.6), 1.5);
			k = smin(k, ast(q, c + vec3(0.0, hk * 0.35, 0.0), c + vec3(8.0, hk * 0.8, -1.0), 2.2, 1.6), 1.5);
			k = smin(k, sd_kugel(q - c - vec3(0.0, hk, 0.0), 3.2), 1.5);
			k = smin(k, sd_kugel(q - c - vec3(-8.0, hk * 0.95, 1.0), 2.6), 1.2);
			k = smin(k, sd_kugel(q - c - vec3(8.0, hk * 0.8, -1.0), 2.6), 1.2);
			anbau = min(anbau, k);
		}
		float xs[4] = float[4](-41.0, -26.0, 25.0, 39.0);
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float y1 = 30.0 + 14.0 * fract(fi * 0.37);
			vec3 a = q - vec3(xs[i] + 2.5 * sin(q.y * 0.22 + fi * 2.0), 0.0, 17.8);
			float alge = max(length(a.xz) - 1.8, max(q.y - 76.0, y1 - q.y));
			dach = min(dach, alge);
		}
		for (int i = 0; i < 3; i++) {
			float th = turm_h(i);
			float fi = float(i);
			vec3 a = q - vec3(turm_x(i) + 6.0 + 2.0 * sin(q.y * 0.25 + fi), 0.0, 6.0 + 16.4);
			float alge = max(length(a.xz) - 1.8, max(q.y - th + 4.0, th - 40.0 - 10.0 * fi - q.y));
			dach = min(dach, alge);
		}
	} else if (variante == 4) {
		// glühende Adern im dunklen Stein, unten dichter
		float n = fbm(q / 12.0, 3);
		float ader = abs(n - 0.5) * 22.0 - 0.9 + max(q.y - 50.0, 0.0) * 0.05;
		anbau = max(stein_glatt - 0.7, ader);
	} else if (variante == 5) {
		// violette Kristalle auf dem Felsen und an den Türmen
		// Gruppen aus drei Kristallen an der Vorderkante des Felsens
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			vec3 c = vec3(-95.0 + fi * 38.0 + 6.0 * sin(fi * 3.1), 30.0 + 4.0 * sin(fi * 1.9), 26.0 + 4.0 * cos(fi * 2.7));
			for (int j = 0; j < 3; j++) {
				float fj = float(j) - 1.0;
				vec3 k = p - c - vec3(fj * 6.0, 0.0, -abs(fj) * 3.0);
				k.xy = dreh(-fj * 0.45 + sin(fi * 2.1) * 0.15) * k.xy;
				k.yz = dreh(-0.25) * k.yz;
				anbau = min(anbau, kristall(k, (j == 1 ? 26.0 : 16.0) + 6.0 * fract(fi * 0.618), j == 1 ? 8.0 : 6.0));
			}
		}
		for (int i = 0; i < 3; i++) {
			vec3 k = q - vec3(turm_x(i) + 13.0, turm_h(i) * 0.62, 18.0);
			k.xy = dreh(-0.55) * k.xy;
			anbau = min(anbau, kristall(k, 15.0, 5.5));
		}
	} else if (variante == 6) {
		// Zuckerguss läuft über die Mauerkrone und unter den Turmdächern herab
		float tropf = pow(max(sin(q.x * 0.33 + 1.0), 0.0), 3.0) * 9.0 + pow(max(sin(q.x * 0.17 + 2.0), 0.0), 4.0) * 7.0;
		float tuerme = 1e9;
		for (int i = 0; i < 3; i++) {
			tuerme = min(tuerme, length(q.xz - vec2(turm_x(i), 6.0)) - 22.5);
		}
		float guss = max(stein_glatt - 2.0, 63.0 - tropf - q.y);
		guss = max(guss, -tuerme);
		for (int i = 0; i < 3; i++) {
			float th = turm_h(i);
			float w = atan(q.z - 6.0, q.x - turm_x(i));
			float tr = pow(max(sin(w * 7.0 + float(i)), 0.0), 3.0) * 10.0;
			guss = min(guss, max(stein_glatt - 2.0, max(th - 12.0 - tr - q.y, q.y - th - 1.0)));
		}
		anbau = guss;
	}

	stein += (fbm(p / 4.0, 2) - 0.5) * (variante == 6 ? 0.8 : 1.5);
	float d = min(min(stein, dach), min(fenster, anbau));
	m = d == fenster ? 0.0 : (d == stein ? 1.0 / 3.0 : (d == anbau ? 2.0 / 3.0 : 1.0));
	return d;
}

// ------------------------------------------------------------ Tanne mit Schnee auf den Ästen
// Werkstoffe: 0 Stamm, 0.5 Nadeln, 1 Schnee
float tanne(vec3 p, out float m) {
	float hoehe = 62.0 + zw(1.0) * 22.0;
	float breite = 22.0 + zw(2.0) * 6.0;
	float stamm = sd_kegel(p - vec3(0.0, 7.0, 0.0), 7.0, 4.5, 3.5);
	float nadeln = 1e9;
	float schnee = 1e9;
	int stufen = 4;
	for (int i = 0; i < stufen; i++) {
		float fi = float(i);
		float t = fi / float(stufen);
		float unten = 9.0 + t * (hoehe - 22.0);
		float h = 24.0 - fi * 2.5;
		float r = breite * (1.0 - t * 0.62);
		vec3 q = p - vec3(0.0, unten + h * 0.5, 0.0);
		// Ränder hängen in weichen Bögen
		float w = atan(q.z, q.x);
		float bogen = (0.5 + 0.5 * cos(w * 7.0 + fi * 1.3)) * 2.5;
		vec3 qq = q + vec3(0.0, bogen * smoothstep(-h * 0.2, -h * 0.5, q.y), 0.0);
		float k = sd_kegel(qq, h * 0.5, r, r * 0.18) - 1.5;
		nadeln = smin(nadeln, k, 2.0);
		// Schneehaube: obere Hälfte jeder Stufe, Kante wellig
		float kante = q.y - (-h * 0.05 + 2.5 * sin(w * 5.0 + fi * 2.0));
		schnee = min(schnee, max(k - 1.6, -kante));
	}
	nadeln += (fbm(p / 3.0, 2) - 0.5) * 1.4;
	schnee = smin(schnee, sd_kugel(p - vec3(0.0, hoehe + 2.0, 0.0), 3.6), 2.0);
	float d = min(min(stamm, nadeln), schnee);
	m = d == stamm ? 0.0 : (d == nadeln ? 0.5 : 1.0);
	return d;
}

// ------------------------------------------------------------ Schneemann mit Mütze, Schal und Möhrennase
// Werkstoffe: 0 Möhre und Schal, 0.5 Schnee, 1 Kohle und Mütze
float schneemann(vec3 p, out float m) {
	float schnee = sd_kugel(p - vec3(0.0, 15.0, 0.0), 16.0);
	schnee = smin(schnee, sd_kugel(p - vec3(0.0, 36.0, 0.0), 11.5), 3.0);
	schnee = smin(schnee, sd_kugel(p - vec3(0.0, 52.0, 0.0), 8.5), 2.5);
	schnee = smax(schnee, -p.y, 2.0);
	schnee += (fbm(p / 4.0, 2) - 0.5) * 0.8;
	float moehre = sd_kegel(dreh3_z(p - vec3(4.0, 52.0, 7.5)), 4.0, 1.8, 0.4);
	float schal = sd_torus(p - vec3(0.0, 45.0, 0.0), vec2(8.6, 2.6));
	schal = min(schal, sd_box(p - vec3(5.0, 38.0, 9.0), vec3(2.5, 6.0, 1.2), 1.0));
	float orange = min(moehre, schal);
	float kohle = 1e9;
	for (int s = -1; s <= 1; s += 2) {
		kohle = min(kohle, sd_kugel(p - vec3(float(s) * 3.2, 54.5, 7.2), 1.3));
	}
	for (int i = 0; i < 3; i++) {
		float y = 26.0 + float(i) * 6.0;
		kohle = min(kohle, sd_kugel(p - vec3(0.0, y + 4.0, sqrt(max(11.5 * 11.5 - pow(y + 4.0 - 36.0, 2.0), 0.0)) - 0.2), 1.5));
	}
	float muetze = sd_zylinder(p - vec3(0.0, 64.0, 0.0), 5.0, 6.5) - 0.8;
	muetze = min(muetze, sd_zylinder(p - vec3(0.0, 59.5, 0.0), 0.8, 10.0) - 0.6);
	kohle = min(kohle, muetze);
	float d = min(min(schnee, orange), kohle);
	m = d == orange ? 0.0 : (d == schnee ? 0.5 : 1.0);
	return d;
}

// ============================================================ Wasser

// ------------------------------------------------------------ Fisch (seitlich), Schwanz schlägt mit fluegel_stand
// Werkstoffe: 0 Flossen, 0.5 Körper, 1 Auge
float fisch(vec3 p, out float m) {
	float k = sd_ellipsoid(p, vec3(11.0, 7.5, 4.0));
	k = smin(k, sd_ellipsoid(p - vec3(4.0, 0.5, 0.0), vec3(7.0, 6.5, 4.2)), 3.0);
	vec3 q = p - vec3(-10.0, 0.0, 0.0);
	q.xy = dreh(fluegel_stand * 0.28) * q.xy;
	q.xz = dreh(fluegel_stand * 0.4) * q.xz;
	float schwanz = sd_ellipsoid(dreh3_xy(q - vec3(-4.0, 2.8, 0.0), 0.5), vec3(5.0, 2.6, 0.9));
	schwanz = smin(schwanz, sd_ellipsoid(dreh3_xy(q - vec3(-4.0, -2.8, 0.0), -0.5), vec3(5.0, 2.6, 0.9)), 1.5);
	float flosse = sd_ellipsoid(dreh3_xy(p - vec3(-1.0, 6.5, 0.0), 0.35), vec3(5.5, 2.6, 0.8));
	flosse = min(flosse, sd_ellipsoid(dreh3_xy(p - vec3(1.0, -3.0, 3.6), -0.6), vec3(3.5, 1.6, 0.7)));
	float fl = min(schwanz, flosse);
	float auge = sd_kugel(p - vec3(7.0, 1.8, 3.2), 1.5);
	float d = min(min(k, fl), auge);
	m = d == auge ? 1.0 : (d == k ? 0.5 : 0.0);
	return d;
}

// ------------------------------------------------------------ Wal (seitlich), Blickfang der Wasserwelt
// Werkstoffe: 0 Auge, 0.5 Rücken, 1 Bauch mit Furchen
float wal(vec3 p, out float m) {
	float k = sd_ellipsoid(p - vec3(-6.0, 0.0, 0.0), vec3(52.0, 21.0, 19.0));
	k = smin(k, sd_ellipsoid(p - vec3(26.0, 1.0, 0.0), vec3(32.0, 23.0, 20.0)), 12.0);
	k = smin(k, ast(p, vec3(-40.0, 1.0, 0.0), vec3(-80.0, 9.0, 0.0), 13.0, 4.0), 10.0);
	vec3 f = p - vec3(-84.0, 11.0, 0.0);
	f.xy = dreh(0.55 * (0.6 + 0.4 * fluegel_stand)) * f.xy;
	float fluke = sd_ellipsoid(f - vec3(-6.0, 0.0, 0.0), vec3(9.0, 3.0, 20.0));
	k = smin(k, fluke, 4.0);
	vec3 b = p - vec3(18.0, -17.0, 15.0);
	b.xy = dreh(-0.7) * b.xy;
	k = smin(k, sd_ellipsoid(b - vec3(-6.0, 0.0, 0.0), vec3(15.0, 3.5, 6.0)), 3.0);
	float auge = sd_kugel(p - vec3(38.0, 2.0, 17.0), 2.4);
	float d = min(k, auge);
	if (d == auge) {
		m = 0.0;
	} else {
		float bauch = -6.0 + 3.0 * sin(p.x * 0.05);
		float furche = 0.5 + 0.5 * sin(p.y * 1.3);
		m = p.y < bauch && p.x > -45.0 ? mix(0.75, 1.0, furche) : 0.5;
	}
	return d;
}

// ------------------------------------------------------------ Koralle mit Ästen
// Werkstoffe: 0 Fuß, 0.5 Äste (getönt), 1 helle Spitzen
float koralle(vec3 p, out float m) {
	float fuss = sd_ellipsoid(p - vec3(0.0, 1.0, 0.0), vec3(9.0, 4.5, 7.0));
	float aeste = 1e9;
	float spitzen = 1e9;
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		float a = (fi / 6.0 - 0.42) * 2.2 + (zw(fi) - 0.5) * 0.4;
		float h = 22.0 + zw(fi + 7.0) * 18.0;
		vec3 s0 = vec3(sin(a) * 3.0, 3.0, cos(fi * 2.3) * 3.0);
		vec3 s1 = s0 + vec3(sin(a) * h * 0.55, h * 0.6, cos(fi * 1.7) * 4.0);
		vec3 s2 = s1 + vec3(sin(a * 1.4) * h * 0.25, h * 0.45, 0.0);
		aeste = smin(aeste, ast(p, s0, s1, 3.2, 2.4), 2.5);
		aeste = smin(aeste, ast(p, s1, s2, 2.4, 1.9), 1.5);
		vec3 s3 = s1 + vec3(-sin(a) * 6.0 + 4.0 * (zw(fi + 3.0) - 0.5), h * 0.3, 2.0);
		aeste = smin(aeste, ast(p, s1, s3, 1.9, 1.6), 1.5);
		spitzen = min(spitzen, sd_kugel(p - s2, 2.6));
		spitzen = min(spitzen, sd_kugel(p - s3, 2.2));
	}
	aeste += (fbm(p / 2.0, 2) - 0.5) * 0.6;
	float d = min(min(fuss, aeste), spitzen);
	m = d == fuss ? 0.0 : (d == aeste ? 0.5 : 1.0);
	return d;
}

// ------------------------------------------------------------ Hirnkoralle (Kugel mit Windungen)
float hirnkoralle(vec3 p, out float m) {
	vec3 q = p - vec3(0.0, 10.0, 0.0);
	float d = sd_ellipsoid(q, vec3(17.0, 12.0, 14.0));
	d = smax(d, -p.y, 2.0);
	float n = fbm(q / 5.0, 2);
	float rille = smoothstep(0.08, 0.0, abs(fract(n * 4.0) - 0.5) - 0.32);
	d += rille * 1.1;
	m = 0.5 + 0.5 * (1.0 - rille);
	return d * 0.8;
}

// ------------------------------------------------------------ Fächerkoralle (Spitzenmuster, welliger Rand)
float faecher(vec3 p, out float m) {
	float stiel = ast(p, vec3(0.0, 0.0, 0.0), vec3(-2.0, 12.0, 0.0), 2.6, 1.6);
	stiel = min(stiel, ast(p, vec3(0.0, 2.0, 0.0), vec3(5.0, 11.0, 0.0), 2.0, 1.4));
	vec3 q = p - vec3(0.0, 25.0, 0.0);
	float w = atan(q.y, q.x);
	float welle = 1.5 * sin(w * 9.0 + zw(1.0) * 6.0);
	float flaeche = max(sd_ellipsoid(q, vec3(23.0 + welle, 18.0 + welle, 30.0)), abs(q.z + sin(q.x * 0.12) * 1.5) - 1.2);
	flaeche = smax(flaeche, -(p.y - 9.0), 3.0);
	// Spitzenmuster: unregelmäßige Löcher, zum Rand hin kleiner
	float n = fbm(vec3(q.xy / 3.2, 4.0), 2);
	float rand = clamp(length(q.xy / vec2(23.0, 18.0)), 0.0, 1.0);
	float loch = (n - 0.56 + rand * 0.18) * 7.0;
	flaeche = smax(flaeche, loch, 0.6);
	// Adern vom Stiel aus
	float adern = 1e9;
	for (int i = 0; i < 5; i++) {
		float a = 0.35 + float(i) * 0.6;
		vec3 e = vec3(cos(a) * 21.0, sin(a) * 16.0, 0.0);
		adern = min(adern, ast(q, vec3(0.0, -14.0, 0.0), e, 1.2, 0.6));
	}
	flaeche = min(flaeche, max(adern, sd_ellipsoid(q, vec3(23.0, 18.0, 30.0))));
	float d = smin(stiel, flaeche, 1.5);
	m = stiel < flaeche ? 0.0 : 0.5;
	return d * 0.9;
}

// ------------------------------------------------------------ Seetang (lange Blätter mit Schwimmblasen)
float seetang(vec3 p, out float m) {
	float hoehe = 90.0 + zw(1.0) * 30.0;
	vec3 q = p;
	q.x -= sin(q.y * 0.045 + zw(2.0) * 6.0) * 6.0 * smoothstep(0.0, hoehe, q.y);
	float stiel = max(length(q.xz) - 1.4, max(-q.y, q.y - hoehe));
	float blatt = 1e9;
	float blasen = 1e9;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float y = 12.0 + fi * (hoehe - 20.0) / 7.0;
		float seite = mod(fi, 2.0) < 1.0 ? 1.0 : -1.0;
		vec3 b = q - vec3(seite * 5.5, y + 4.0, 0.0);
		b.xy = dreh(seite * -0.65) * b.xy;
		blatt = min(blatt, sd_ellipsoid(b, vec3(3.4, 11.0, 0.9)));
		blasen = min(blasen, sd_kugel(q - vec3(seite * 1.6, y - 1.0, 0.8), 1.8));
	}
	blatt = smin(blatt, stiel, 1.5);
	float d = min(blatt, blasen);
	m = d == blasen ? 1.0 : 0.5;
	return d * 0.85;
}

// ============================================================ Wolken

// ------------------------------------------------------------ Schwebende Insel mit Bäumchen
// Werkstoffe: 0 Fels und Stämme, 0.5 Wiese, 1 Baumkronen
float insel(vec3 p, out float m) {
	float wiese = sd_ellipsoid(p - vec3(0.0, 1.5, 0.0), vec3(47.0, 6.5, 27.0));
	// Fels darunter: nach unten spitz zulaufend, unten rund
	vec3 q = p - vec3(0.0, -2.0, 0.0);
	float k = 1.0 + 1.5 * clamp(-q.y / 46.0, 0.0, 1.0);
	float fels = sd_ellipsoid(vec3(q.x * k, q.y, q.z * k), vec3(45.0, 46.0, 26.0)) / (k * 1.25);
	fels = smax(fels, q.y - 1.0, 4.0);
	fels += (fbm(p / 8.0, 2) - 0.5) * 3.0 + 0.7 * sin(p.y * 0.6 + fbm(p / 18.0, 2) * 4.0);
	float boden = smin(fels, wiese, 4.0);
	float kronen = 1e9;
	float staemme = 1e9;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec3 b = vec3(-24.0 + fi * 22.0 + (zw(fi) - 0.5) * 8.0, 5.0, -8.0 + zw(fi + 3.0) * 12.0);
		float r = 7.5 + zw(fi + 5.0) * 4.5;
		staemme = min(staemme, ast(p, b, b + vec3(0.0, r + 3.0, 0.0), 2.0, 1.4));
		float kr = sd_kugel(p - b - vec3(0.0, r + 5.0, 0.0), r);
		kr = smin(kr, sd_kugel(p - b - vec3(r * 0.55, r + 2.5, 2.0), r * 0.7), 2.5);
		kronen = min(kronen, kr);
	}
	kronen += (fbm(p / 3.0, 2) - 0.5) * 1.0;
	float d = min(min(boden, staemme), kronen);
	if (d == kronen) {
		m = 1.0;
	} else if (d == staemme) {
		m = 0.0;
	} else {
		m = wiese < fels + 1.5 ? 0.5 : 0.0;
	}
	return d * 0.85;
}

// ------------------------------------------------------------ Heißluftballon
// Werkstoffe: 0 Korb und Seile, 0.5 Hülle (getönt), 1 helle Streifen
float ballon(vec3 p, out float m) {
	vec3 q = p - vec3(0.0, 46.0, 0.0);
	float k = 1.0 + 0.85 * clamp(-q.y / 25.0, 0.0, 1.0);
	float huelle = sd_ellipsoid(vec3(q.x * k, q.y, q.z * k), vec3(22.0, 26.0, 22.0)) / (k * 1.1);
	float korb = sd_box(p - vec3(0.0, 5.0, 0.0), vec3(6.0, 4.5, 6.0), 1.5);
	float rand = sd_torus(p - vec3(0.0, 9.5, 0.0), vec2(6.5, 1.2));
	float seile = 1e9;
	for (int i = 0; i < 4; i++) {
		float a = 0.785 + float(i) * 1.5708;
		vec3 u = vec3(cos(a), 0.0, sin(a));
		seile = min(seile, sd_kapsel(p, u * 5.5 + vec3(0.0, 9.0, 0.0), u * 8.0 + vec3(0.0, 23.0, 0.0), 0.7));
	}
	float unten = min(min(korb, rand), seile);
	float d = min(huelle, unten);
	if (d == huelle) {
		float w = atan(q.z, q.x);
		float streifen = step(0.0, sin(w * 5.0));
		float band = step(abs(q.y + 8.0), 3.0);
		m = max(streifen, band) > 0.5 ? 1.0 : 0.5;
	} else {
		m = 0.0;
	}
	return d;
}

float szene(vec3 p, out float m) {
	m = 0.5;
	if (art == 0) {
		return baum(p, m);
	} else if (art == 1) {
		return baum_kahl(p, m);
	} else if (art == 2) {
		return blume(p, m);
	} else if (art == 3) {
		return turm(p, m);
	} else if (art == 4) {
		return muehle(p, m);
	} else if (art == 5) {
		return fluegel(p, m);
	} else if (art == 6) {
		return vogel(p, m);
	} else if (art == 7) {
		return fledermaus(p, m);
	} else if (art == 8) {
		return falter(p, m);
	} else if (art == 9) {
		return drache(p, m);
	} else if (art == 10) {
		return burg(p, m);
	} else if (art == 11) {
		return tanne(p, m);
	} else if (art == 12) {
		return schneemann(p, m);
	} else if (art == 13) {
		return fisch(p, m);
	} else if (art == 14) {
		return wal(p, m);
	} else if (art == 15) {
		return koralle(p, m);
	} else if (art == 16) {
		return hirnkoralle(p, m);
	} else if (art == 17) {
		return faecher(p, m);
	} else if (art == 18) {
		return seetang(p, m);
	} else if (art == 19) {
		return insel(p, m);
	} else if (art == 20) {
		return ballon(p, m);
	}
	return sd_kugel(p, 10.0);
}

float karte(vec3 p) {
	float m;
	return szene(p, m) + (beulen > 0.0 ? (fbm(p / 6.0, 2) - 0.5) * beulen : 0.0);
}

#include "res://shaders/hintergrund/werkzeug/raymarch.gdshaderinc"

void fragment() {
	vec2 pix0 = kachel_pos + UV * kachel_groesse - 0.5;
	vec3 summe = vec3(0.0);
	float deck = 0.0;
	int n = unterproben;
	vec3 l = normalize(LICHT);
	float groesse = max(welt.z, welt.w);
	for (int j = 0; j < n; j++) {
		for (int i = 0; i < n; i++) {
			vec2 pix = pix0 + (vec2(float(i), float(j)) + 0.5) / float(n);
			vec2 w = welt_punkt(pix);
			vec3 ro;
			vec3 rd;
			strahl(w, groesse * 2.0, ro, rd);
			float t = marsch(ro, rd, groesse * 4.0);
			if (t > 0.0) {
				vec3 p = ro + rd * t;
				vec3 nr = normale(p, 0.25);
				float mat;
				szene(p, mat);
				float nv = clamp(dot(nr, -rd), 0.0, 1.0);
				float dif = clamp((dot(nr, l) + umwickeln) / (1.0 + umwickeln), 0.0, 1.0);
				float sch = schatten(p + nr * 1.8, l, 1.8, groesse * 2.0, 5.0);
				float ao = verdeckung(p, nr, groesse * 0.12);
				float sheen = pow(1.0 - nv, 3.0) * smoothstep(-0.1, 0.7, nr.y) * mix(0.4, 1.0, sch);
				float r = clamp(dif * sch * 0.85 + sheen * glanz, 0.0, 1.0);
				float g = ao * (0.45 + 0.55 * clamp(nr.y * 0.5 + 0.5, 0.0, 1.0));
				summe += vec3(r, g, mat);
				deck += 1.0;
			}
		}
	}
	float a = deck / float(n * n);
	COLOR = vec4(deck > 0.0 ? summe / deck : vec3(0.0), a);
}
