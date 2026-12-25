// Gemeinsame Bausteine für die Raymarching-Erzeuger (nur im Werkzeug, nicht im Spiel).
// Einheiten: 1 = ein Spielpixel. x nach rechts, y nach oben, z zum Betrachter.

uniform vec2 bild_groesse = vec2(512.0);   // ganzes Bild in Pixeln
uniform vec2 kachel_pos = vec2(0.0);        // diese Kachel beginnt hier (Pixel, oben links)
uniform vec2 kachel_groesse = vec2(512.0);
uniform vec4 welt = vec4(0.0, 0.0, 256.0, 256.0);  // x links, y unten, Breite, Höhe (Spielpixel)
uniform int unterproben = 3;                // je Achse, gegen Treppen
uniform float neigung = 0.0;                // Blick leicht von oben (Bogenmaß)
uniform float saat = 1.0;

// Licht: von oben, leicht von links vorne (STIL.md)
const vec3 LICHT = vec3(-0.42, 0.78, 0.46);

// ------------------------------------------------------------ Zufall und Rauschen

float hash1(float n) { return fract(sin(n * 12.9898 + saat * 7.13) * 43758.5453); }
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419) + saat * 0.017);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float rauschen(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i + vec3(0, 0, 0)), hash3(i + vec3(1, 0, 0)), f.x),
				   mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
			   mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x),
				   mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p, int oktaven) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < oktaven; i++) {
		s += a * rauschen(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s;
}

// Wiederholung in x mit Periode per (für nahtlose Streifen)
float rauschen_periodisch(vec3 x, float per) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	vec3 i1 = i + vec3(1.0, 0.0, 0.0);
	i.x = mod(i.x, per);
	i1.x = mod(i1.x, per);
	return mix(mix(mix(hash3(vec3(i.x, i.y, i.z)), hash3(vec3(i1.x, i.y, i.z)), f.x),
				   mix(hash3(vec3(i.x, i.y + 1.0, i.z)), hash3(vec3(i1.x, i.y + 1.0, i.z)), f.x), f.y),
			   mix(mix(hash3(vec3(i.x, i.y, i.z + 1.0)), hash3(vec3(i1.x, i.y, i.z + 1.0)), f.x),
				   mix(hash3(vec3(i.x, i.y + 1.0, i.z + 1.0)), hash3(vec3(i1.x, i.y + 1.0, i.z + 1.0)), f.x), f.y), f.z);
}

float fbm_periodisch(vec3 p, float per, int oktaven) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < oktaven; i++) {
		s += a * rauschen_periodisch(p, per);
		p = p * 2.0 + vec3(0.0, 9.2, 3.1);
		per *= 2.0;
		a *= 0.5;
	}
	return s;
}

// ------------------------------------------------------------ Formen

float smin(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}
float smax(float a, float b, float k) { return -smin(-a, -b, k); }

float sd_kugel(vec3 p, float r) { return length(p) - r; }

float sd_ellipsoid(vec3 p, vec3 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k0 * (k0 - 1.0) / max(k1, 1e-5);
}

float sd_kapsel(vec3 p, vec3 a, vec3 b, float r) {
	vec3 pa = p - a;
	vec3 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

// Kegelstumpf mit runden Kanten (iq)
float sd_kegel(vec3 p, float h, float r1, float r2) {
	vec2 q = vec2(length(p.xz), p.y);
	vec2 k1 = vec2(r2, h);
	vec2 k2 = vec2(r2 - r1, 2.0 * h);
	vec2 ca = vec2(q.x - min(q.x, (q.y < 0.0) ? r1 : r2), abs(q.y) - h);
	vec2 cb = q - k1 + k2 * clamp(dot(k1 - q, k2) / dot(k2, k2), 0.0, 1.0);
	float s = (cb.x < 0.0 && ca.y < 0.0) ? -1.0 : 1.0;
	return s * sqrt(min(dot(ca, ca), dot(cb, cb)));
}

float sd_zylinder(vec3 p, float h, float r) {
	vec2 d = abs(vec2(length(p.xz), p.y)) - vec2(r, h);
	return min(max(d.x, d.y), 0.0) + length(max(d, 0.0));
}

float sd_box(vec3 p, vec3 b, float r) {
	vec3 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

float sd_torus(vec3 p, vec2 t) {
	vec2 q = vec2(length(p.xz) - t.x, p.y);
	return length(q) - t.y;
}

// Oktaeder (für Kristalle, gestreckt über s)
float sd_oktaeder(vec3 p, float s) {
	p = abs(p);
	return (p.x + p.y + p.z - s) * 0.57735027;
}

mat2 dreh(float a) { float c = cos(a); float s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }

// ------------------------------------------------------------ Bildpunkt -> Welt

// Weltpunkt (y nach oben) zu einem Unterpunkt im ganzen Bild
vec2 welt_punkt(vec2 pix) {
	vec2 n = pix / bild_groesse;
	return vec2(welt.x + n.x * welt.z, welt.y + (1.0 - n.y) * welt.w);
}

// Strahl der Kamera (senkrecht, leicht von oben geneigt)
void strahl(vec2 w, float z0, out vec3 ro, out vec3 rd) {
	rd = normalize(vec3(0.0, -sin(neigung), -cos(neigung)));
	ro = vec3(w.x, w.y, 0.0) - rd * z0;
}

// Sanfte Farbauswahl: Schatten kühl-violett, Licht warm
vec3 farb_licht(vec3 albedo, float direkt, float umgebung, vec3 licht_farbe, vec3 himmel_farbe) {
	return albedo * (licht_farbe * direkt + himmel_farbe * umgebung);
}

vec3 srgb(vec3 lin) {
	lin = max(lin, vec3(0.0));
	return mix(lin * 12.92, 1.055 * pow(lin, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), lin));
}
vec3 linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
