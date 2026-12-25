// Erzeuger für Einzelstücke der Spielwelt (Bereich welt): rechnet weiche 3D-Formen per Raymarching
// und gibt sie in sRGB mit geradem Alpha aus. Nur für das Werkzeug erzeuger.gd, nicht im Spiel.
// Einheiten sind Spielpixel, y zeigt nach oben, z zum Betrachter. Licht von oben links vorne.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform int form = 1;
uniform int variante = 0;
uniform vec4 farbe1 = vec4(1.0);      // sRGB, ohne Umrechnung übergeben
uniform vec4 farbe2 = vec4(1.0);
uniform vec4 farbe3 = vec4(1.0);
uniform vec4 bereich = vec4(-36.0, -6.0, 72.0, 56.0);   // x0, y0 (unten), Breite, Höhe in Spielpixeln
uniform float boden_schatten = 0.0;                      // weicher Schatten auf dem Boden (y = 0)
uniform vec4 schein = vec4(0.0);                         // Lichthof: Mitte x, y, Radius, Stärke (Kristalle, Leuchtpilze)
uniform float toenung = 0.0;                             // 1 = Ausgabe als R Licht, G Glanz, B Rand (zum Einfärben im Spiel)
uniform float zeit = 0.0;                                // Zeit / Drehung für Bildfolgen (0..1)

const vec3 LICHT = vec3(-0.42, 0.72, 0.55);
const vec3 LICHT_FARBE = vec3(1.12, 1.05, 0.96);
const vec3 SCHATTEN_FARBE = vec3(0.42, 0.40, 0.64);

vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 srgb(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}

// ---------------------------------------------------------------- Rauschen

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float rausch3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	return rausch3(p) * 0.5 + rausch3(p * 2.1 + 7.0) * 0.3 + rausch3(p * 4.3 + 13.0) * 0.2;
}

// ---------------------------------------------------------------- Grundformen

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float smax(float a, float b, float k) {
	return -smin(-a, -b, k);
}

float kugel(vec3 p, float r) { return length(p) - r; }

float ellipsoid(vec3 p, vec3 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k0 * (k0 - 1.0) / max(k1, 1e-5);
}

float kapsel(vec3 p, vec3 a, vec3 b, float r) {
	vec3 pa = p - a;
	vec3 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

// Kapsel mit zwei Radien (verjüngt)
float kegelkapsel(vec3 p, vec3 a, vec3 b, float ra, float rb) {
	vec3 pa = p - a;
	vec3 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}

float rundkiste(vec3 p, vec3 b, float r) {
	vec3 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

float torus(vec3 p, float R, float r) {
	return length(vec2(length(p.xz) - R, p.y)) - r;
}

mat2 dreh(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

// 2D: Bogen symmetrisch zur +y-Achse, sc = sin/cos des halben Öffnungswinkels
float bogen2(vec2 p, vec2 sc, float ra, float rb) {
	p.x = abs(p.x);
	return ((sc.y * p.x > sc.x * p.y) ? length(p - sc * ra) : abs(length(p) - ra)) - rb;
}

float strecke2(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

// 2D: Stern mit n Zacken, Außenradius r, Verhältnis innen/außen m
float stern2(vec2 p, float r, float n, float m) {
	float an = PI / n;
	float en = PI / m;
	vec2 acs = vec2(cos(an), sin(an));
	vec2 ecs = vec2(cos(en), sin(en));
	float bn = mod(atan(p.x, p.y), 2.0 * an) - an;
	p = length(p) * vec2(cos(bn), abs(sin(bn)));
	p -= r * acs;
	p += ecs * clamp(-dot(p, ecs), 0.0, r * acs.y / ecs.y);
	return length(p) * sign(p.x);
}

// 2D: Herz (Höhe ca. 1.0, Spitze bei y = 0)
float herz2(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return sqrt(dot(p - vec2(0.25, 0.75), p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

// Fragezeichen in 2D (etwa 32 hoch, Mitte bei y = 1.5)
float fragezeichen2(vec2 p) {
	vec2 q = p - vec2(0.0, 7.5);
	q = dreh(0.5236) * q;
	float b = bogen2(q, vec2(0.9397, -0.342), 7.6, 3.5);
	vec2 ende = vec2(7.6 * cos(-0.8727), 7.5 + 7.6 * sin(-0.8727));
	float s = strecke2(p, ende, vec2(0.2, -3.2), 3.5);
	float punkt = length(p - vec2(0.2, -11.8)) - 3.8;
	return min(min(b, s), punkt);
}

// ---------------------------------------------------------------- Stoffe

// Stoff-Nummern
const float M_BLATT = 1.0;
const float M_BEERE = 2.0;
const float M_STIEL = 3.0;
const float M_BLUETE = 4.0;
const float M_MITTE = 5.0;
const float M_LACK = 6.0;
const float M_LACK_WEISS = 7.0;
const float M_NIETE = 8.0;
const float M_ZIEGEL = 9.0;
const float M_FUGE = 10.0;
const float M_HOLZ_MATT = 11.0;
const float M_SCHNEE = 12.0;
const float M_WATTE = 13.0;
const float M_DORN = 14.0;
const float M_LAUB = 15.0;
const float M_PILZHUT = 16.0;
const float M_PUNKT = 17.0;
const float M_STAMM = 18.0;
const float M_KORALLE = 19.0;
const float M_KORALLE_SPITZE = 20.0;
const float M_TANG = 21.0;
const float M_KRISTALL = 22.0;
const float M_LEUCHTHUT = 23.0;
const float M_ZUCKER = 24.0;
const float M_STAEBCHEN = 25.0;
const float M_PAPIER = 26.0;
const float M_DORNBUSCH = 27.0;
const float M_GOLD = 28.0;
const float M_SILBER = 29.0;
const float M_BEERE_ROT = 30.0;
const float M_KERN = 31.0;
const float M_BEERE_BLAU = 32.0;
const float M_HOLZ = 33.0;
const float M_HERZ = 34.0;
const float M_FEDER = 35.0;
const float M_CHILI = 36.0;
const float M_PERLE = 37.0;
const float M_STERN = 38.0;
const float M_SCHIEFER = 39.0;
const float M_KAPPE = 40.0;
const float M_MAST = 41.0;
const float M_BRETT = 42.0;
const float M_STEIN = 43.0;
const float M_GLUT = 44.0;
const float M_SCHOKO = 45.0;
const float M_GUSS = 46.0;
const float M_FILZ = 47.0;

// ---------------------------------------------------------------- Formen

// Busch aus weichen Filzbäuschen. variante 0 = Laub mit Beeren, 1 = Laub mit Schneehaube und Eisbeeren,
// 2 = Wattebusch (Wolken). Die Bäusche bleiben einzeln erkennbar (kleines smin).
const int BAEUSCHE = 11;
const vec4 BAUSCH[11] = vec4[11](
	vec4(-18.0, 11.0, -4.0, 12.0), vec4(18.0, 11.5, -4.0, 12.0), vec4(0.0, 21.0, -6.0, 16.0),
	vec4(-9.5, 12.0, 6.0, 11.0), vec4(9.0, 13.5, 5.0, 11.5), vec4(-3.0, 28.5, 0.0, 10.0),
	vec4(11.5, 26.0, -2.0, 9.5), vec4(-15.0, 22.5, -2.0, 9.0), vec4(22.5, 6.5, 3.0, 7.0),
	vec4(-23.0, 6.5, 3.0, 7.0), vec4(1.0, 7.0, 10.0, 7.5));

float busch_koerper(vec3 p) {
	float d = 1e9;
	float k = variante == 2 ? 1.8 : 2.0;
	for (int i = 0; i < BAEUSCHE; i++) {
		vec4 b = BAUSCH[i];
		d = smin(d, kugel(p - b.xyz, b.w), k);
	}
	// sanfte Beulen, keine feinen Körner
	d += (rausch3(p / 3.6) - 0.5) * 0.9;
	return max(d, -p.y);
}

vec2 f_busch(vec3 p) {
	float d = busch_koerper(p);
	vec2 erg = vec2(d, variante == 2 ? M_WATTE : M_BLATT);
	if (variante == 1) {
		// Schneehaube: dicke Schicht auf dem oberen Teil, Rand wellig
		float grenze = 15.0 + (rausch3(vec3(p.x / 7.0, 0.0, p.z / 7.0)) - 0.5) * 8.0 + abs(p.x) * 0.12;
		float s = smax(d - 1.6, grenze - p.y, 2.5);
		if (s < erg.x) {
			erg = vec2(s, M_SCHNEE);
		}
	}
	if (variante != 2) {
		// Beeren sitzen auf der Oberfläche einzelner Bäusche
		const int NB = 5;
		const int WELCHE[5] = int[5](3, 4, 5, 9, 10);
		const vec3 RICHTUNG[5] = vec3[5](vec3(-0.45, 0.25, 0.85), vec3(0.6, 0.1, 0.8), vec3(0.25, 0.4, 0.88), vec3(-0.2, 0.3, 0.93), vec3(0.5, 0.2, 0.84));
		for (int i = 0; i < NB; i++) {
			vec4 b = BAUSCH[WELCHE[i]];
			vec3 c = b.xyz + normalize(RICHTUNG[i]) * (b.w + 1.2);
			float r = variante == 1 ? 2.4 : 2.7;
			float bd = kugel(p - c, r);
			if (bd < erg.x) {
				erg = vec2(bd, M_BEERE);
			}
		}
	}
	return erg;
}

vec2 f_blume(vec3 p) {
	// Stiel leicht gebogen
	vec3 q = p;
	q.x -= sin(q.y * 0.09) * 1.5;
	float st = kegelkapsel(q, vec3(0.0, 0.0, 0.0), vec3(0.0, 22.0, 0.0), 1.9, 1.5);
	vec2 erg = vec2(st, M_STIEL);
	// zwei Blätter
	vec3 b1 = p - vec3(5.5, 8.0, 1.0);
	b1.xy = dreh(0.55) * b1.xy;
	float bl = ellipsoid(b1, vec3(6.5, 2.4, 2.0));
	vec3 b2 = p - vec3(-4.5, 13.0, 0.5);
	b2.xy = dreh(-0.6) * b2.xy;
	bl = min(bl, ellipsoid(b2, vec3(5.0, 2.0, 1.8)));
	if (bl < erg.x) {
		erg = vec2(bl, M_LAUB);
	}
	// Blütenkopf, leicht zum Betrachter gekippt
	vec3 k = p - vec3(1.0, 25.0, 2.0);
	k.yz = dreh(-0.35) * k.yz;
	float bluete = 1e9;
	for (int i = 0; i < 5; i++) {
		float a = float(i) * 2.0 * PI / 5.0 + 0.3;
		vec3 kp = k;
		kp.xy = dreh(-a) * kp.xy;
		kp -= vec3(0.0, 5.6, 0.0);
		kp.z += kp.y * kp.y * 0.05 - 0.3;
		bluete = smin(bluete, ellipsoid(kp, vec3(3.9, 5.0, 1.5)), 1.2);
	}
	if (bluete < erg.x) {
		erg = vec2(bluete, M_BLUETE);
	}
	float mitte = kugel(k - vec3(0.0, 0.0, 0.8), 3.3) + (rausch3(p * 1.6) - 0.5) * 0.35;
	if (mitte < erg.x) {
		erg = vec2(mitte, M_MITTE);
	}
	return erg;
}

// ?-Block (variante 0) und benutzter Block (variante 1)
vec2 f_block(vec3 p) {
	float d = rundkiste(p, vec3(23.6, 23.6, 18.0), 6.5);
	// Lack leicht gewölbt: Vorderseite bauchig
	d -= (1.0 - smoothstep(0.0, 24.0, length(p.xy))) * 0.8 * step(0.0, p.z);
	vec2 erg = vec2(d, variante == 0 ? M_LACK : M_HOLZ_MATT);
	// Nieten in den Ecken
	for (int i = 0; i < 4; i++) {
		vec2 e = vec2(i % 2 == 0 ? -16.0 : 16.0, i < 2 ? -16.0 : 16.0);
		float n = kugel(p - vec3(e, 17.6), 3.0);
		if (n < erg.x) {
			erg = vec2(n, M_NIETE);
		}
	}
	if (variante == 0) {
		// Fragezeichen erhaben aus der Vorderseite, Kante gerundet
		float g = fragezeichen2(p.xy - vec2(0.0, -0.5));
		const float ZF = 20.6;
		const float R = 1.3;
		vec2 w = vec2(g + R, p.z - ZF + R);
		float glyph = length(max(w, 0.0)) + min(max(w.x, w.y), 0.0) - R;
		glyph = max(glyph, 12.0 - p.z);
		if (glyph < erg.x) {
			erg = vec2(glyph, M_LACK_WEISS);
		}
	}
	return erg;
}

// Ziegelblock: drei Reihen weicher Ziegel mit vertiefter Fuge
vec2 f_ziegel(vec3 p) {
	float fuge = rundkiste(p - vec3(0.0, 0.0, -2.0), vec3(23.8, 23.8, 16.0), 4.0);
	vec2 erg = vec2(fuge, M_FUGE);
	float reihe = clamp(floor((p.y + 24.0) / 16.0), 0.0, 2.0);
	float yc = -24.0 + reihe * 16.0 + 8.0;
	float versatz = mod(reihe, 2.0) == 1.0 ? 0.0 : 12.0;
	float xr = p.x + 24.0 - versatz;
	float i = floor(xr / 24.0);
	float best = 1e9;
	for (int k = -1; k <= 1; k++) {
		float xi = i + float(k);
		float x_lo = max(xi * 24.0 + versatz - 24.0, -24.0);
		float x_hi = min(xi * 24.0 + versatz, 24.0);
		if (x_hi - x_lo < 2.0) {
			continue;
		}
		vec3 c = vec3((x_lo + x_hi) * 0.5, yc, 15.0);
		vec3 h = vec3((x_hi - x_lo) * 0.5 - 0.9, 7.1, 4.5);
		float zb = rundkiste(p - c, h, 3.2);
		zb -= (rausch3(p / 2.5 + xi * 3.1 + reihe * 7.0) - 0.5) * 0.7;
		best = min(best, zb);
	}
	if (best < erg.x) {
		erg = vec2(best, M_ZIEGEL);
	}
	if (variante == 1) {
		// Schneehaube auf dem Block
		float s = rundkiste(p - vec3(0.0, 22.0, 13.0), vec3(24.5, 4.0, 8.0), 3.8);
		s += (rausch3(p / 3.0) - 0.5) * 1.2;
		s = smin(s, kugel(p - vec3(-14.0, 18.5, 18.5), 3.6), 2.0);
		s = smin(s, kugel(p - vec3(9.0, 17.5, 18.0), 4.2), 2.0);
		if (s < erg.x) {
			erg = vec2(s, M_SCHNEE);
		}
	}
	return erg;
}


// ---------------------------------------------------------------- weitere Pflanzen

// Dornbusch (düstere Welten): dunkle Pflaumenbäusche, weiche runde Dornen, rote Beeren
vec2 f_dornbusch(vec3 p) {
	vec3 q = p / 0.86;
	float d = 1e9;
	for (int i = 0; i < BAEUSCHE; i++) {
		vec4 b = BAUSCH[i];
		d = smin(d, kugel(q - b.xyz, b.w), 2.2);
	}
	d = d * 0.86 + (rausch3(p / 3.4) - 0.5) * 0.8;
	d = max(d, -p.y);
	vec2 erg = vec2(d, M_DORNBUSCH);
	float dorn = 1e9;
	for (int i = 0; i < 9; i++) {
		float a = 3.14159 * (0.06 + 0.88 * (float(i) + 0.5) / 9.0);
		vec3 r = normalize(vec3(-cos(a) * 1.25, sin(a), 0.35 + 0.25 * sin(float(i) * 2.3)));
		vec3 basis = vec3(0.0, 9.0, 0.0) + r * vec3(23.0, 19.0, 12.0);
		vec3 spitze = basis + r * 7.0;
		dorn = min(dorn, kegelkapsel(p, basis, spitze, 2.6, 0.95));
	}
	dorn = smin(dorn, d + 0.5, 1.5);
	if (dorn < erg.x) {
		erg = vec2(dorn, M_DORN);
	}
	const vec3 BEEREN[3] = vec3[3](vec3(-6.0, 19.0, 13.5), vec3(8.0, 13.0, 14.5), vec3(-14.0, 9.0, 11.0));
	for (int i = 0; i < 3; i++) {
		float bd = kugel(p - BEEREN[i], 2.5);
		if (bd < erg.x) {
			erg = vec2(bd, M_BEERE);
		}
	}
	return erg;
}

// Pilz mit rotem Hut und weißen Tupfen. variante 1 = Leuchtpilz (Hut durchscheinend, leuchtet)
vec2 f_pilz(vec3 p) {
	bool leucht = variante == 1;
	float s = leucht ? 0.95 : 1.0;
	vec3 q = p / s;
	// Stiel, unten etwas dicker
	float st = kegelkapsel(q, vec3(0.0, 1.5, 0.0), vec3(0.4, 15.0, 0.0), 5.0, 3.9);
	st = smin(st, ellipsoid(q - vec3(0.0, 2.0, 0.0), vec3(5.8, 3.0, 5.8)), 2.0);
	vec2 erg = vec2(st * s, M_STAMM);
	// Hut: Halbellipsoid mit weich eingerollter Unterkante
	vec3 h = q - vec3(0.4, 14.0, 0.0);
	float hut = ellipsoid(h, vec3(14.5, 12.5, 13.0));
	hut = smax(hut, -h.y - 0.5 + length(h.xz) * 0.05, 2.5);
	hut *= s;
	if (hut < erg.x) {
		erg = vec2(hut, leucht ? M_LEUCHTHUT : M_PILZHUT);
	}
	// Tupfen: flache Scheiben auf dem Hut
	const vec3 TUPFEN[5] = vec3[5](vec3(-0.45, 0.62, 0.64), vec3(0.32, 0.8, 0.5), vec3(0.72, 0.38, 0.58), vec3(-0.05, 0.4, 0.92), vec3(-0.8, 0.3, 0.45));
	const float GROESSE[5] = float[5](2.8, 2.3, 2.0, 2.4, 1.8);
	for (int i = 0; i < 5; i++) {
		vec3 dir = normalize(TUPFEN[i]);
		vec3 c = vec3(0.4, 14.0, 0.0) + dir * vec3(14.5, 12.5, 13.0);
		float t = max(kugel(q - c, GROESSE[i] * (leucht ? 0.8 : 1.0)), hut / s - 0.55) * s;
		if (t < erg.x) {
			erg = vec2(t, M_PUNKT);
		}
	}
	return erg;
}

// Dornspross (sehr düstere Welten): gebogener Stängel mit runden Dornspitzen
vec2 f_dornspross(vec3 p) {
	vec3 q = p;
	q.x += sin(q.y * 0.08) * 2.0;
	float d = kegelkapsel(q, vec3(0.0, 0.0, 0.0), vec3(-3.0, 28.0, 0.0), 2.6, 1.6);
	d = smin(d, kegelkapsel(q, vec3(-1.5, 12.0, 0.0), vec3(-12.0, 21.0, 2.0), 1.9, 1.2), 1.5);
	d = smin(d, kegelkapsel(q, vec3(-2.0, 18.0, 0.0), vec3(8.0, 26.0, 1.0), 1.9, 1.2), 1.5);
	vec2 erg = vec2(d, M_DORNBUSCH);
	const vec3 SP[3] = vec3[3](vec3(-3.0, 28.0, 0.0), vec3(-12.0, 21.0, 2.0), vec3(8.0, 26.0, 1.0));
	const vec3 RI[3] = vec3[3](vec3(-0.1, 1.0, 0.0), vec3(-0.8, 0.6, 0.0), vec3(0.6, 0.8, 0.0));
	for (int i = 0; i < 3; i++) {
		float t = kegelkapsel(q, SP[i], SP[i] + normalize(RI[i]) * 6.0, 2.6, 0.9);
		if (t < erg.x) {
			erg = vec2(t, M_DORN);
		}
	}
	// kleine Seitendornen
	for (int i = 0; i < 4; i++) {
		float y = 5.0 + float(i) * 5.5;
		float sx = (i % 2 == 0) ? 1.0 : -1.0;
		vec3 b = vec3(-y * 0.107 + sx * 1.8, y, 0.0);
		float t = kegelkapsel(q, b, b + vec3(sx * 4.0, 2.2, 0.0), 1.3, 0.35);
		if (t < erg.x) {
			erg = vec2(t, M_DORN);
		}
	}
	return erg;
}

// Koralle: verzweigte Arme mit runden Knubbeln, poröse Oberfläche
vec2 f_koralle(vec3 p) {
	float d = kegelkapsel(p, vec3(0.0, 0.0, 0.0), vec3(0.0, 26.0, 0.0), 4.2, 3.0);
	d = smin(d, kegelkapsel(p, vec3(0.0, 9.0, 0.0), vec3(-13.0, 24.0, 1.0), 3.4, 2.6), 2.5);
	d = smin(d, kegelkapsel(p, vec3(-13.0, 24.0, 1.0), vec3(-15.5, 33.0, 0.0), 2.6, 2.3), 1.5);
	d = smin(d, kegelkapsel(p, vec3(0.0, 13.0, 0.0), vec3(12.5, 30.0, -1.0), 3.4, 2.5), 2.5);
	d = smin(d, kegelkapsel(p, vec3(7.0, 21.0, 0.0), vec3(16.0, 20.0, 2.0), 2.4, 2.0), 1.5);
	d += (rausch3(p * 0.5) - 0.5) * 0.45;
	vec2 erg = vec2(d, M_KORALLE);
	const vec3 KN[4] = vec3[4](vec3(0.0, 27.0, 0.0), vec3(-15.5, 34.0, 0.0), vec3(12.5, 31.0, -1.0), vec3(16.5, 20.0, 2.0));
	for (int i = 0; i < 4; i++) {
		float k = kugel(p - KN[i], i == 3 ? 3.2 : 4.3);
		float km = smin(k, erg.x, 1.5);
		if (k < erg.x + 0.8) {
			erg = vec2(km, M_KORALLE_SPITZE);
		} else {
			erg.x = km;
		}
	}
	return erg;
}

// Seetang: zwei breite, flache, gewellte Blätter mit runden Enden und Mittelrippe
vec2 f_seetang(vec3 p) {
	float d = 1e9;
	for (int k = 0; k < 2; k++) {
		float ox = -5.0 + float(k) * 9.5;
		float hoehe = k == 0 ? 47.0 : 39.0;
		vec3 q = p - vec3(ox, 0.0, float(k) * 3.0 - 1.5);
		float y = clamp(q.y, 0.0, hoehe);
		float mitte = sin(y * 0.13 + float(k) * 2.1) * 4.0 * smoothstep(0.0, 14.0, y);
		float u = y / hoehe;
		float breite = (1.6 + 4.2 * sin(min(u * 1.15, 1.0) * 3.14159) * (1.0 - u * 0.25)) * smoothstep(-0.05, 0.12, u);
		breite = max(breite, 1.6);
		float dx = abs(q.x - mitte) - breite;
		float dz = abs(q.z) - 0.9 * (1.0 - smoothstep(0.0, breite + 0.01, abs(q.x - mitte)) * 0.4);
		float dy = max(-q.y, q.y - hoehe);
		vec3 w = vec3(dx, dy, dz);
		float blatt = min(max(w.x, max(w.y, w.z)), 0.0) + length(max(w, 0.0)) - 0.9;
		d = min(d, blatt * 0.7);
	}
	return vec2(d, M_TANG);
}

// Sechseckiges Prisma entlang y mit Pyramidenspitze, Kanten leicht gerundet
float kristall(vec3 p, float r, float hoehe, float spitze) {
	vec2 q = abs(p.xz);
	float hex = max(q.x * 0.866025 + q.y * 0.5, q.y);
	float seite = hex - r;
	float boden = -p.y;
	float dach = (p.y - hoehe) * (r / spitze) + hex - r;
	dach /= length(vec2(r / spitze, 1.0));
	return max(max(seite, boden), dach) - 0.35;
}

// Kristallgruppe (Drachenwelt): fünf Säulen, deutlich gekippt, einzeln erkennbar
vec2 f_kristalle(vec3 p) {
	float d = 1e9;
	// x, Kippung, Höhe, Radius
	const vec4 K[5] = vec4[5](vec4(-17.0, 0.62, 21.0, 4.0), vec4(-7.5, 0.22, 32.0, 5.0), vec4(3.0, -0.08, 40.0, 5.6), vec4(13.0, -0.45, 27.0, 4.4), vec4(21.0, -0.85, 15.0, 3.4));
	for (int i = 0; i < 5; i++) {
		vec3 q = p - vec3(K[i].x, -1.5, float(i % 2) * 4.0 - 2.0);
		q.xy = dreh(K[i].y) * q.xy;
		q.xz = dreh(0.3 + float(i) * 0.9) * q.xz;
		d = min(d, kristall(q, K[i].w, K[i].z - K[i].w * 1.6, K[i].w * 1.6));
	}
	d = max(d, -p.y);
	return vec2(d, M_KRISTALL);
}

// Lutscher (Finale): Stab mit Scheibe und Spirale
vec2 f_lolli(vec3 p) {
	float st = kapsel(p, vec3(0.0, 0.0, -1.0), vec3(0.0, 30.0, -1.0), 2.0);
	vec2 erg = vec2(st, M_STAEBCHEN);
	vec3 q = p - vec3(0.0, 38.0, 0.0);
	vec2 w = vec2(length(q.xy) - 11.0, abs(q.z) - 0.5);
	float scheibe = min(max(w.x, w.y), 0.0) + length(max(w, 0.0)) - 3.2;
	scheibe -= (1.0 - smoothstep(0.0, 13.0, length(q.xy))) * 0.8;
	if (scheibe < erg.x) {
		erg = vec2(scheibe, M_ZUCKER);
	}
	return erg;
}

// Bonbon (Finale): Bonbon in Glanzpapier mit zwei gefalteten Enden
vec2 f_bonbon(vec3 p) {
	vec3 q = p - vec3(0.0, 8.0, 0.0);
	float d = ellipsoid(q, vec3(10.5, 7.5, 7.0));
	vec2 erg = vec2(d, M_ZUCKER);
	float ende = 1e9;
	for (int i = 0; i < 2; i++) {
		float sx = i == 0 ? -1.0 : 1.0;
		vec3 e = q - vec3(sx * 9.0, 0.0, 0.0);
		float x = e.x * sx;
		float t = clamp(x / 9.0, 0.0, 1.0);
		// Fächer: wird nach außen breiter, mit Falten
		float halb = mix(1.6, 7.5, t) + sin(atan(e.y, e.z) * 5.0) * 0.6 * t;
		float fl = max(length(e.yz) - halb, abs(x - 4.5) - 4.5);
		fl = max(fl, length(e.yz) - halb);
		ende = min(ende, fl);
	}
	ende = smin(ende, d + 0.8, 2.0);
	if (ende < erg.x) {
		erg = vec2(ende, M_PAPIER);
	}
	return erg;
}


// ---------------------------------------------------------------- Münze, Gegenstände, Stern

// Goldmünze mit erhabenem Rand und Prägestern; zeit 0..1 dreht sie um eine halbe Umdrehung
vec2 f_muenze(vec3 p) {
	vec3 q = p;
	q.xz = dreh(zeit * 3.14159265) * q.xz;
	float r = length(q.xy);
	vec2 w = vec2(r - 14.2, abs(q.z) - 0.9);
	float d = min(max(w.x, w.y), 0.0) + length(max(w, 0.0)) - 1.7;
	// Prägung nur auf den Flächen
	float flaeche = smoothstep(0.6, 2.2, abs(q.z));
	float rand_ring = smoothstep(11.6, 12.6, r) * (1.0 - smoothstep(14.4, 15.4, r));
	float stern = 1.0 - smoothstep(-0.7, 0.7, stern2(q.xy * vec2(1.0, -1.0) + vec2(0.0, 0.4), 8.4, 5.0, 2.4) + 0.6);
	float rille = exp(-pow((r - 11.0) / 0.55, 2.0));
	d -= flaeche * (0.75 * rand_ring + 0.8 * stern - 0.35 * rille);
	// Riffelung am Rand
	float seite = 1.0 - smoothstep(0.8, 2.0, abs(q.z));
	d += seite * smoothstep(14.0, 15.6, r) * 0.18 * sin(atan(q.y, q.x) * 36.0);
	return vec2(d, M_GOLD);
}

// Riesenbeere: dicke rote Beere mit hellen Kernen und zwei Blättern
vec2 f_beere_gross(vec3 p) {
	vec3 q = p - vec3(0.0, -2.0, 0.0);
	float d = ellipsoid(q, vec3(16.0, 15.0, 14.0));
	d = smin(d, ellipsoid(q - vec3(0.0, -5.0, 0.0), vec3(12.5, 13.0, 11.0)), 4.0);
	vec2 erg = vec2(d, M_BEERE_ROT);
	// Kerne als kleine Mulden mit Korn darin
	vec3 n = normalize(q / vec3(16.0, 15.0, 14.0));
	float best = 1e9;
	for (int i = 0; i < 14; i++) {
		float fi = float(i);
		float th = fi * 2.39996;
		float yy = 0.85 - (fi + 0.5) / 14.0 * 1.55;
		float rr = sqrt(max(1.0 - yy * yy, 0.0));
		vec3 dir = normalize(vec3(cos(th) * rr, yy, abs(sin(th)) * rr + 0.35));
		vec3 c = dir * vec3(16.0, 15.0, 14.0) * 0.97 + vec3(0.0, -2.0, 0.0);
		best = min(best, ellipsoid(p - c, vec3(1.0, 1.4, 1.0)));
	}
	if (best < erg.x) {
		erg = vec2(best, M_KERN);
	}
	vec3 b1 = p - vec3(-5.5, 13.5, 1.0);
	b1.xy = dreh(-0.6) * b1.xy;
	float bl = ellipsoid(b1, vec3(7.0, 2.6, 4.0));
	vec3 b2 = p - vec3(5.0, 13.0, 0.0);
	b2.xy = dreh(0.7) * b2.xy;
	bl = min(bl, ellipsoid(b2, vec3(6.5, 2.4, 3.6)));
	bl = min(bl, kegelkapsel(p, vec3(0.0, 11.0, 0.0), vec3(1.5, 18.0, 0.0), 1.6, 1.1));
	if (bl < erg.x) {
		erg = vec2(bl, M_LAUB);
	}
	return erg;
}

// Mini-Beeren: drei blaue Beeren mit Krönchen und Stiel
vec2 f_beeren_mini(vec3 p) {
	const vec3 B[3] = vec3[3](vec3(-7.0, -3.0, 0.0), vec3(7.0, -3.0, 1.0), vec3(0.0, 6.0, -2.0));
	float d = 1e9;
	for (int i = 0; i < 3; i++) {
		vec3 q = p - B[i];
		float k = kugel(q, 7.5);
		// Krönchen: kleine Mulde mit Zacken vorne oben
		vec3 kr = q - vec3(-1.5, 2.5, 6.5);
		k = smax(k, -(length(kr) - 1.7), 1.0);
		d = min(d, k);
	}
	vec2 erg = vec2(d, M_BEERE_BLAU);
	float st = kegelkapsel(p, vec3(0.0, 12.5, -2.0), vec3(3.0, 19.0, -1.0), 1.3, 0.9);
	st = min(st, kegelkapsel(p, vec3(0.0, 12.5, -2.0), vec3(-5.0, 3.0, 0.0), 0.9, 0.7));
	st = min(st, kegelkapsel(p, vec3(0.0, 12.5, -2.0), vec3(6.0, 3.0, 0.0), 0.9, 0.7));
	vec3 bl = p - vec3(6.0, 17.5, 0.0);
	bl.xy = dreh(0.5) * bl.xy;
	st = min(st, ellipsoid(bl, vec3(4.5, 1.8, 2.6)));
	if (st < erg.x) {
		erg = vec2(st, M_LAUB);
	}
	return erg;
}

// Blasenstab: Holzstiel mit goldenem Ring (der Seifenfilm kommt aus fragment)
vec2 f_blasenstab(vec3 p) {
	float st = kegelkapsel(p, vec3(-11.0, -17.0, 0.0), vec3(2.5, 1.0, 0.0), 2.6, 2.1);
	st = smin(st, kugel(p - vec3(-11.3, -17.4, 0.0), 3.4), 1.5);
	vec2 erg = vec2(st, M_HOLZ);
	vec3 q = p - vec3(8.0, 8.0, 0.0);
	q.xy = dreh(0.6) * q.xy;
	float ring = length(vec2(length(q.xy) - 9.5, q.z)) - 2.1;
	if (ring < erg.x) {
		erg = vec2(ring, M_GOLD);
	}
	return erg;
}

// Herz: prall gefülltes Plüschherz aus zwei Kugeln und zwei weichen Kegeln
vec2 f_herz(vec3 p) {
	vec3 q = p * vec3(1.0, 1.0, 1.45);
	float d = smin(kugel(q - vec3(-7.0, 5.0, 0.0), 10.0), kugel(q - vec3(7.0, 5.0, 0.0), 10.0), 3.0);
	d = smin(d, kegelkapsel(q, vec3(-7.5, 3.0, 0.0), vec3(0.0, -13.0, 0.0), 9.2, 2.2), 3.0);
	d = smin(d, kegelkapsel(q, vec3(7.5, 3.0, 0.0), vec3(0.0, -13.0, 0.0), 9.2, 2.2), 3.0);
	return vec2(d / 1.45, M_HERZ);
}

// Feder: weiße Fahne mit Einkerbungen und goldenem Kiel (senkrecht, das Spiel dreht sie)
vec2 f_feder(vec3 p) {
	vec3 q = p;
	q.x -= sin(q.y * 0.06) * 2.0;
	float u = clamp((q.y + 18.0) / 38.0, 0.0, 1.0);
	float breite = 7.5 * sin(pow(u, 0.75) * 3.14159) + 0.5;
	// Einkerbungen am Rand
	float kerbe = smoothstep(0.75, 1.0, sin(q.y * 0.9 + sign(q.x) * 1.3)) * 1.4 * smoothstep(0.2, 0.5, u);
	float dx = abs(q.x) - breite + kerbe;
	float dz = abs(q.z + q.x * q.x * 0.03) - 1.1;
	float dy = abs(q.y - 1.0) - 19.0;
	vec3 w = vec3(dx, dy, dz);
	float fahne = (min(max(w.x, max(w.y, w.z)), 0.0) + length(max(w, 0.0)) - 0.8) * 0.7;
	vec2 erg = vec2(fahne, M_FEDER);
	float kiel = kegelkapsel(q, vec3(0.0, -24.0, 0.6), vec3(0.0, 19.0, 0.9), 1.5, 0.6);
	if (kiel < erg.x) {
		erg = vec2(kiel, M_GOLD);
	}
	return erg;
}

// Feuer-Chili: glänzende rote Schote, gebogen, mit grünem Stiel (Flammen macht das Spiel)
vec2 f_chili(vec3 p) {
	float d = kegelkapsel(p, vec3(-9.0, 4.0, 0.0), vec3(-1.0, 1.0, 0.0), 6.4, 6.2);
	d = smin(d, kegelkapsel(p, vec3(-1.0, 1.0, 0.0), vec3(7.0, -6.0, 0.0), 6.2, 4.4), 2.0);
	d = smin(d, kegelkapsel(p, vec3(7.0, -6.0, 0.0), vec3(11.0, -14.0, 0.0), 4.4, 1.2), 2.0);
	vec2 erg = vec2(d, M_CHILI);
	float st = ellipsoid(p - vec3(-13.5, 5.0, 0.0), vec3(3.0, 5.5, 5.5));
	st = smin(st, kegelkapsel(p, vec3(-14.0, 5.0, 0.0), vec3(-18.0, 13.0, 0.0), 1.6, 1.3), 1.5);
	if (st < erg.x) {
		erg = vec2(st, M_LAUB);
	}
	return erg;
}

// Glitzermuschel: Perlmutt-Fächer mit Rippen und zwei Öhrchen
vec2 f_muschel(vec3 p) {
	p /= 1.15;
	vec3 q = p - vec3(0.0, -10.0, 0.0);
	float r = length(q.xy);
	float a = atan(q.x, q.y);
	float rippe = cos(a * 9.0);
	float rand = 19.5 + 0.7 * rippe;
	float d2 = max(r - rand, (abs(a) - 1.2) * r);
	float t = clamp(r / rand, 0.0, 1.0);
	float hz = 8.0 * sqrt(max(1.0 - t * t, 0.0)) * sqrt(max(1.0 - pow(a / 1.25, 2.0), 0.0)) + 1.2 + 0.7 * rippe * t;
	float d = smax(d2, abs(q.z - 0.0) - hz, 2.0);
	// Öhrchen am Gelenk
	vec3 o = q - vec3(0.0, 1.5, 0.5);
	float ohr = rundkiste(o, vec3(7.0, 2.6, 1.8), 1.6);
	d = smin(d, ohr, 1.5);
	return vec2(d * 0.85 * 1.15, M_PERLE);
}

// Zauberstern: praller Plüschstern ohne Grate (wird im Spiel eingefärbt)
vec2 f_stern(vec3 p) {
	float w = atan(p.x, p.y);
	float zack = pow(0.5 + 0.5 * cos(w * 5.0), 0.9);
	float R = mix(14.5, 28.0, zack);
	float r = length(p.xy);
	float t = clamp(r / R, 0.0, 1.0);
	float hz = 9.5 * sqrt(max(1.0 - t * t, 0.0)) + 0.4;
	float d2 = (r - R) * 0.75;
	float d = smax(d2, abs(p.z) - hz, 3.0);
	return vec2(d * 0.7, M_STERN);
}

// ---------------------------------------------------------------- Sprungfeder und Fahnenmast

vec2 f_feder_sockel(vec3 p) {
	float d = rundkiste(p - vec3(0.0, 3.5, 0.0), vec3(19.0, 3.5, 10.0), 3.0);
	vec2 erg = vec2(d, M_SCHIEFER);
	for (int i = 0; i < 2; i++) {
		float n = kugel(p - vec3(i == 0 ? -13.0 : 13.0, 4.0, 9.6), 1.6);
		if (n < erg.x) {
			erg = vec2(n, M_SILBER);
		}
	}
	return erg;
}

// Spirale: Windungen als geneigte Ringe, 0..14 hoch (das Spiel staucht sie)
vec2 f_feder_spirale(vec3 p) {
	float d = 1e9;
	for (int i = 0; i < 4; i++) {
		vec3 q = p - vec3(0.0, 1.8 + float(i) * 3.5, 0.0);
		q.xy = dreh(0.12) * q.xy;
		d = min(d, torus(q, 10.0, 1.8));
	}
	return vec2(d, M_SILBER);
}

vec2 f_feder_kappe(vec3 p) {
	float d = rundkiste(p - vec3(0.0, 4.5, 0.0), vec3(22.0, 4.5, 11.0), 4.2);
	return vec2(d, M_KAPPE);
}

// Fahnenmast-Teile: variante 0 = Fuß, 1 = Stück Stange (wird gestreckt), 2 = goldene Kugel
vec2 f_mast(vec3 p) {
	if (variante == 0) {
		float d = rundkiste(p - vec3(0.0, 5.0, 0.0), vec3(14.0, 5.0, 9.0), 3.0);
		d = smin(d, kegelkapsel(p, vec3(0.0, 9.0, 0.0), vec3(0.0, 14.0, 0.0), 5.5, 4.0), 2.0);
		return vec2(d, M_SCHIEFER);
	} else if (variante == 1) {
		float d = length(p.xz) - 3.2;
		return vec2(max(d, abs(p.y - 8.0) - 20.0), M_MAST);
	}
	return vec2(kugel(p, 8.0), M_GOLD);
}

// ---------------------------------------------------------------- bewegliche Plattform

// Liftbrett 144 breit, Oberkante bei y = 0. variante: 0 Holz, 1 Holz mit Schnee, 2 Wolke,
// 3 Basalt mit Glutrand, 4 Treibholz (Wasser), 5 Kristallstein (Drache), 6 Schokolade mit Guss
vec2 f_lift(vec3 p) {
	if (variante == 2) {
		float d = ellipsoid(p - vec3(0.0, -10.0, 0.0), vec3(74.0, 11.0, 14.0));
		for (int i = 0; i < 7; i++) {
			float x = -60.0 + float(i) * 20.0;
			float r = 10.5 + 2.0 * sin(float(i) * 1.7);
			d = smin(d, kugel(p - vec3(x, -7.0 - 2.0 * cos(float(i) * 2.3), 2.0), r), 4.0);
		}
		d = smin(d, kugel(p - vec3(-70.0, -12.0, 0.0), 8.0), 4.0);
		d = smin(d, kugel(p - vec3(70.0, -12.0, 0.0), 8.0), 4.0);
		d += (rausch3(p / 3.0) - 0.5) * 0.8;
		// Oberseite flach genug zum Draufstehen
		d = smax(d, p.y - 1.5, 3.0);
		return vec2(d, M_WATTE);
	}
	float dicke = 22.0;
	vec3 q = p - vec3(0.0, -dicke * 0.5, 0.0);
	float d = rundkiste(q, vec3(72.0, dicke * 0.5, 13.0), 6.0);
	float stoff_nr = M_BRETT;
	if (variante == 3) {
		stoff_nr = M_STEIN;
		d += (rausch3(p / 5.0) - 0.5) * 1.2;
	} else if (variante == 5) {
		stoff_nr = M_STEIN;
	} else if (variante == 6) {
		stoff_nr = M_SCHOKO;
		// Tafelstücke
		float fx = abs(fract((p.x + 72.0) / 36.0) - 0.5) * 36.0;
		d += (1.0 - smoothstep(0.0, 2.2, fx)) * 1.6 * step(0.0, p.z);
	} else {
		// zwei Bretter mit Fuge
		d += exp(-pow((p.y + 11.0) / 0.9, 2.0)) * 1.2 * step(0.0, p.z);
	}
	vec2 erg = vec2(d, stoff_nr);
	// Beschläge aus Gold an den Enden zeigen: diese Plattform fährt
	if (variante != 6) {
		for (int i = 0; i < 2; i++) {
			float sx = i == 0 ? -1.0 : 1.0;
			float b = rundkiste(p - vec3(sx * 60.0, -dicke * 0.5, 0.0), vec3(4.0, dicke * 0.5 + 0.8, 13.8), 2.5);
			if (b < erg.x) {
				erg = vec2(b, M_GOLD);
			}
			float n = kugel(p - vec3(sx * 60.0, -dicke * 0.5, 14.6), 1.8);
			if (n < erg.x) {
				erg = vec2(n, M_SILBER);
			}
		}
	}
	if (variante == 1) {
		float sch = rundkiste(p - vec3(0.0, 1.5, 2.0), vec3(71.0, 3.2, 12.0), 3.2);
		sch += (rausch3(p / 4.0) - 0.5) * 1.4;
		sch = smin(sch, kugel(p - vec3(-30.0, -2.5, 14.0), 3.6), 2.0);
		sch = smin(sch, kugel(p - vec3(24.0, -3.0, 14.0), 4.2), 2.0);
		if (sch < erg.x) {
			erg = vec2(sch, M_SCHNEE);
		}
	} else if (variante == 3) {
		float glut = rundkiste(p - vec3(0.0, -1.2, 0.0), vec3(70.0, 1.6, 13.5), 1.5);
		if (glut < erg.x + 0.3) {
			erg = vec2(min(glut, erg.x), M_GLUT);
		}
	} else if (variante == 5) {
		for (int i = 0; i < 3; i++) {
			vec3 k = p - vec3(-36.0 + float(i) * 36.0, -11.0, 13.0);
			float kr = kristall(k.xzy * vec3(1.0, 1.0, 1.0), 3.0, 1.5, 2.0);
			if (kr < erg.x) {
				erg = vec2(kr, M_KRISTALL);
			}
		}
	} else if (variante == 6) {
		float guss = rundkiste(p - vec3(0.0, -1.5, 0.5), vec3(72.5, 3.0, 13.6), 3.0);
		for (int i = 0; i < 5; i++) {
			float x = -56.0 + float(i) * 28.0 + sin(float(i) * 3.1) * 4.0;
			float l = 4.0 + 3.0 * fract(sin(float(i) * 12.9) * 43.7);
			guss = smin(guss, kapsel(p, vec3(x, -3.0, 13.8), vec3(x, -3.0 - l, 13.8), 2.2), 2.0);
		}
		if (guss < erg.x) {
			erg = vec2(guss, M_GUSS);
		}
	}
	return erg;
}

// Dreieck in 2D, genauer Abstand (für weiche Rundung)
float dreieck2(vec2 p, vec2 p0, vec2 p1, vec2 p2) {
	vec2 e0 = p1 - p0, e1 = p2 - p1, e2 = p0 - p2;
	vec2 v0 = p - p0, v1 = p - p1, v2 = p - p2;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float sg = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(pq0, pq0), sg * (v0.x * e0.y - v0.y * e0.x)),
			vec2(dot(pq1, pq1), sg * (v1.x * e1.y - v1.y * e1.x))),
			vec2(dot(pq2, pq2), sg * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}

// Pfeil: dicker, rund gepolsterter Filzpfeil nach rechts
vec2 f_pfeil(vec3 p) {
	float d2 = dreieck2(p.xy, vec2(3.0, 0.0), vec2(-2.5, 3.6), vec2(-2.5, -3.6)) - 2.6;
	float hz = 1.2 + sqrt(clamp(-d2, 0.0, 3.0)) * 0.9;
	float d = smax(d2, abs(p.z) - hz, 1.2);
	return vec2(d * 0.85, M_FILZ);
}

vec2 szene(vec3 p) {
	if (form == 1) {
		return f_busch(p);
	} else if (form == 3) {
		return f_blume(p);
	} else if (form == 2) {
		return f_dornbusch(p);
	} else if (form == 4) {
		return f_pilz(p);
	} else if (form == 5) {
		return f_dornspross(p);
	} else if (form == 6) {
		return f_koralle(p);
	} else if (form == 7) {
		return f_seetang(p);
	} else if (form == 8) {
		return f_kristalle(p);
	} else if (form == 10) {
		return f_lolli(p);
	} else if (form == 11) {
		return f_bonbon(p);
	} else if (form == 30) {
		return f_muenze(p);
	} else if (form == 31) {
		return f_beere_gross(p);
	} else if (form == 32) {
		return f_beeren_mini(p);
	} else if (form == 33) {
		return f_blasenstab(p);
	} else if (form == 34) {
		return f_herz(p);
	} else if (form == 35) {
		return f_feder(p);
	} else if (form == 36) {
		return f_chili(p);
	} else if (form == 37) {
		return f_muschel(p);
	} else if (form == 38) {
		return f_stern(p);
	} else if (form == 40) {
		return f_feder_sockel(p);
	} else if (form == 41) {
		return f_feder_spirale(p);
	} else if (form == 42) {
		return f_feder_kappe(p);
	} else if (form == 43) {
		return f_mast(p);
	} else if (form == 44) {
		return f_lift(p);
	} else if (form == 45) {
		return f_pfeil(p);
	} else if (form == 20) {
		return f_block(p);
	} else if (form == 21) {
		return f_ziegel(p);
	}
	return vec2(kugel(p, 10.0), M_BLATT);
}

// ---------------------------------------------------------------- Licht

vec3 normale(vec3 p) {
	const float e = 0.02;
	const vec2 k = vec2(1.0, -1.0);
	return normalize(k.xyy * szene(p + k.xyy * e).x + k.yyx * szene(p + k.yyx * e).x
			+ k.yxy * szene(p + k.yxy * e).x + k.xxx * szene(p + k.xxx * e).x);
}

float weicher_schatten(vec3 ro, vec3 rd) {
	float res = 1.0;
	float t = 0.4;
	for (int i = 0; i < 48; i++) {
		float h = szene(ro + rd * t).x;
		res = min(res, 6.0 * h / t);
		t += clamp(h, 0.25, 5.0);
		if (res < 0.01 || t > 90.0) {
			break;
		}
	}
	return clamp(res, 0.0, 1.0);
}

float umgebung(vec3 p, vec3 n) {
	float o = 0.0;
	float s = 1.0;
	for (int i = 1; i <= 5; i++) {
		float h = 1.2 * float(i);
		float d = szene(p + n * h).x;
		o += (h - d) * s;
		s *= 0.65;
	}
	return clamp(1.0 - o * 0.09, 0.0, 1.0);
}

struct Stoff {
	vec3 farbe;
	float glanz;      // Stärke der Glanzstelle
	float haerte;     // Schärfe der Glanzstelle
	float flaum;      // Filz: weiche Ränder, feine Fasern
	float licht;      // Selbstleuchten (Anteil der Farbe)
};

Stoff stoff(float m, vec3 p, inout vec3 n) {
	Stoff s;
	s.glanz = 0.15;
	s.haerte = 20.0;
	s.flaum = 0.0;
	s.licht = 0.0;
	s.farbe = vec3(0.5);
	if (m == M_BLATT) {
		vec3 a = lin(farbe1.rgb);
		vec3 b = lin(farbe2.rgb);
		s.farbe = mix(a, b, smoothstep(0.2, 1.0, n.y * 0.45 + 0.45 + (fbm(p / 6.0) - 0.5) * 0.5));
		s.farbe *= 0.93 + 0.12 * rausch3(p / 1.8);
		s.farbe *= mix(0.78, 1.0, smoothstep(0.0, 12.0, p.y));
		s.flaum = 1.0;
		s.glanz = 0.06;
	} else if (m == M_WATTE) {
		s.farbe = mix(lin(farbe1.rgb), lin(farbe2.rgb), smoothstep(0.0, 1.0, n.y * 0.5 + 0.5));
		s.farbe *= 0.92 + 0.12 * rausch3(p / 1.3);
		s.flaum = 1.0;
		s.glanz = 0.04;
	} else if (m == M_BEERE) {
		s.farbe = lin(farbe3.rgb);
		s.glanz = 0.9;
		s.haerte = 60.0;
	} else if (m == M_LAUB) {
		s.farbe = mix(lin(vec3(0.2, 0.55, 0.2)), lin(vec3(0.45, 0.8, 0.3)), clamp(n.y * 0.5 + 0.5, 0.0, 1.0)) * (0.9 + 0.2 * rausch3(p / 1.2));
		s.flaum = 0.8;
		s.glanz = 0.08;
	} else if (m == M_STIEL) {
		s.farbe = lin(vec3(0.24, 0.6, 0.23)) * (0.9 + 0.2 * rausch3(p / 1.5));
		s.flaum = 0.6;
	} else if (m == M_BLUETE) {
		s.farbe = lin(farbe1.rgb);
		s.farbe *= 0.9 + 0.15 * rausch3(p / 0.9);
		s.flaum = 1.0;
		s.glanz = 0.08;
	} else if (m == M_MITTE) {
		s.farbe = lin(farbe2.rgb) * (0.85 + 0.3 * rausch3(p * 2.0));
		s.glanz = 0.2;
		s.flaum = 0.4;
	} else if (m == M_LACK) {
		vec3 a = lin(farbe1.rgb);
		float mas = rausch3(vec3(p.x / 18.0, p.y / 1.6, p.z / 18.0));
		s.farbe = a * (0.9 + 0.16 * mas);
		s.glanz = 0.9;
		s.haerte = 70.0;
	} else if (m == M_LACK_WEISS) {
		s.farbe = lin(farbe2.rgb);
		s.glanz = 0.8;
		s.haerte = 60.0;
	} else if (m == M_NIETE) {
		s.farbe = lin(variante == 0 ? vec3(0.78, 0.48, 0.08) : vec3(0.36, 0.25, 0.16));
		s.glanz = 0.9;
		s.haerte = 50.0;
	} else if (m == M_HOLZ_MATT) {
		vec3 a = lin(farbe1.rgb);
		float mas = rausch3(vec3(p.x / 16.0, p.y / 1.3, p.z / 16.0));
		s.farbe = a * (0.85 + 0.22 * mas);
		s.glanz = 0.25;
		s.haerte = 18.0;
		s.flaum = 0.3;
	} else if (m == M_ZIEGEL) {
		vec3 a = lin(farbe1.rgb);
		s.farbe = a * (0.86 + 0.24 * rausch3(p / 1.2)) * (0.92 + 0.16 * rausch3(p / 9.0));
		s.glanz = 0.12;
		s.haerte = 14.0;
		s.flaum = 0.5;
	} else if (m == M_FUGE) {
		s.farbe = lin(farbe2.rgb) * (0.9 + 0.2 * rausch3(p / 0.8));
		s.glanz = 0.0;
		s.flaum = 0.3;
	} else if (m == M_DORNBUSCH) {
		s.farbe = mix(lin(farbe1.rgb), lin(farbe2.rgb), smoothstep(0.2, 1.0, n.y * 0.45 + 0.45 + (fbm(p / 6.0) - 0.5) * 0.5));
		s.farbe *= 0.93 + 0.12 * rausch3(p / 1.8);
		s.flaum = 0.9;
		s.glanz = 0.08;
	} else if (m == M_DORN) {
		s.farbe = lin(farbe1.rgb) * 0.8;
		s.glanz = 0.6;
		s.haerte = 40.0;
		s.flaum = 0.2;
	} else if (m == M_PILZHUT) {
		s.farbe = lin(farbe1.rgb) * (0.92 + 0.12 * rausch3(p / 1.5));
		s.farbe *= mix(0.75, 1.0, smoothstep(10.0, 18.0, p.y));
		s.glanz = 0.45;
		s.haerte = 35.0;
		s.flaum = 0.5;
	} else if (m == M_LEUCHTHUT) {
		s.farbe = lin(farbe1.rgb);
		s.glanz = 0.7;
		s.haerte = 50.0;
		s.licht = 0.55;
		s.flaum = 0.2;
	} else if (m == M_PUNKT) {
		s.farbe = vec3(0.97, 0.95, 0.92);
		s.glanz = 0.2;
		s.flaum = 0.7;
		s.licht = variante == 1 ? 0.3 : 0.0;
	} else if (m == M_STAMM) {
		s.farbe = lin(farbe2.rgb) * (0.92 + 0.1 * rausch3(vec3(p.x * 2.0, p.y / 3.0, p.z * 2.0)));
		s.farbe *= mix(0.8, 1.0, smoothstep(0.0, 6.0, p.y));
		s.flaum = 0.8;
		s.glanz = 0.06;
	} else if (m == M_KORALLE || m == M_KORALLE_SPITZE) {
		s.farbe = m == M_KORALLE ? lin(farbe1.rgb) : lin(farbe2.rgb);
		float pore = smoothstep(0.66, 0.78, rausch3(p * 0.8));
		s.farbe *= (1.0 - pore * 0.22) * (0.94 + 0.1 * rausch3(p / 2.5));
		s.flaum = 0.45;
		s.glanz = 0.12;
	} else if (m == M_TANG) {
		s.farbe = mix(lin(farbe1.rgb), lin(farbe2.rgb), smoothstep(0.0, 40.0, p.y)) * (0.9 + 0.15 * rausch3(p / 2.0));
		s.glanz = 0.55;
		s.haerte = 30.0;
	} else if (m == M_KRISTALL) {
		s.farbe = lin(farbe1.rgb) * 0.75;
		s.glanz = 1.3;
		s.haerte = 90.0;
		s.licht = 0.45 + 0.25 * smoothstep(0.0, 30.0, p.y);
		s.flaum = 0.0;
	} else if (m == M_ZUCKER) {
		vec3 a = lin(farbe1.rgb);
		float streifen;
		if (form == 10) {
			vec2 q = p.xy - vec2(0.0, 38.0);
			float w = atan(q.y, q.x) / 6.28318 + length(q) / 7.0;
			streifen = smoothstep(0.42, 0.5, abs(fract(w) - 0.5) * 2.0);
		} else {
			streifen = smoothstep(0.5, 0.62, abs(fract((p.x + p.y * 0.6) / 6.0) - 0.5) * 2.0);
		}
		s.farbe = mix(a, vec3(0.98, 0.96, 0.95), streifen);
		s.glanz = 1.0;
		s.haerte = 70.0;
	} else if (m == M_STAEBCHEN) {
		s.farbe = vec3(0.98, 0.95, 0.9);
		s.glanz = 0.2;
		s.flaum = 0.3;
	} else if (m == M_PAPIER) {
		s.farbe = mix(lin(farbe1.rgb), vec3(1.0), 0.35);
		s.glanz = 0.9;
		s.haerte = 40.0;
	} else if (m == M_BEERE_ROT) {
		s.farbe = lin(vec3(0.93, 0.2, 0.2)) * (0.92 + 0.12 * rausch3(p / 2.0));
		s.farbe = mix(s.farbe, lin(vec3(0.75, 0.08, 0.12)), smoothstep(0.0, -14.0, p.y) * 0.5);
		s.glanz = 0.85;
		s.haerte = 55.0;
		s.flaum = 0.15;
	} else if (m == M_KERN) {
		s.farbe = lin(vec3(1.0, 0.88, 0.58));
		s.glanz = 0.5;
		s.haerte = 40.0;
	} else if (m == M_BEERE_BLAU) {
		s.farbe = lin(vec3(0.36, 0.42, 1.0)) * (0.92 + 0.1 * rausch3(p / 1.5));
		s.glanz = 0.6;
		s.haerte = 30.0;
		s.flaum = 0.25;
	} else if (m == M_HOLZ) {
		float mas = rausch3(vec3(p.x / 1.2, p.y / 6.0, p.z / 1.2));
		s.farbe = lin(vec3(0.6, 0.36, 0.17)) * (0.85 + 0.25 * mas);
		s.glanz = 0.35;
		s.haerte = 25.0;
	} else if (m == M_HERZ) {
		s.farbe = lin(vec3(1.0, 0.3, 0.42)) * (0.94 + 0.08 * rausch3(p / 1.5));
		s.glanz = 0.55;
		s.haerte = 35.0;
		s.flaum = 0.55;
	} else if (m == M_FEDER) {
		s.farbe = mix(lin(vec3(0.75, 0.82, 0.98)), vec3(1.0), smoothstep(-6.0, 4.0, abs(p.x) * -1.0 + 6.0));
		float fasern = 0.5 + 0.5 * sin((p.y + abs(p.x) * 0.9) * 2.6);
		s.farbe *= 0.93 + 0.07 * fasern;
		s.flaum = 0.9;
		s.glanz = 0.1;
	} else if (m == M_CHILI) {
		s.farbe = lin(vec3(0.95, 0.15, 0.1)) * (0.93 + 0.1 * rausch3(p / 2.0));
		s.glanz = 1.0;
		s.haerte = 60.0;
	} else if (m == M_PERLE) {
		float w = n.x * 0.5 + n.y * 0.3 + p.y * 0.03;
		s.farbe = mix(lin(vec3(1.0, 0.8, 0.88)), lin(vec3(0.78, 0.95, 1.0)), 0.5 + 0.5 * sin(w * 4.0));
		s.farbe = mix(s.farbe, lin(vec3(1.0, 0.95, 0.8)), 0.25 + 0.25 * sin(w * 7.0 + 1.0));
		s.glanz = 0.9;
		s.haerte = 45.0;
	} else if (m == M_STERN) {
		s.farbe = vec3(0.8);
		s.glanz = 0.5;
		s.haerte = 30.0;
		s.flaum = 0.5;
	} else if (m == M_SCHIEFER) {
		s.farbe = lin(vec3(0.34, 0.34, 0.45)) * (0.92 + 0.1 * rausch3(p / 2.0));
		s.glanz = 0.3;
		s.haerte = 25.0;
		s.flaum = 0.2;
	} else if (m == M_KAPPE) {
		s.farbe = lin(vec3(0.93, 0.27, 0.25)) * (0.94 + 0.08 * rausch3(p / 2.0));
		s.glanz = 0.8;
		s.haerte = 50.0;
		s.flaum = 0.3;
	} else if (m == M_MAST) {
		s.farbe = lin(vec3(0.93, 0.94, 0.98));
		s.glanz = 0.5;
		s.haerte = 40.0;
	} else if (m == M_BRETT) {
		vec3 a = lin(farbe1.rgb);
		vec3 b = lin(farbe2.rgb);
		float mas = rausch3(vec3(p.x / 14.0, p.y / 1.1, p.z / 3.0)) * 0.7 + rausch3(vec3(p.x / 5.0, p.y / 0.6, p.z)) * 0.3;
		s.farbe = mix(b, a, 0.45 + 0.55 * mas);
		s.farbe = mix(s.farbe, a * 1.15, smoothstep(-4.0, 0.0, p.y) * 0.5);
		s.glanz = 0.25;
		s.haerte = 20.0;
		s.flaum = 0.35;
	} else if (m == M_STEIN) {
		vec3 a = lin(farbe1.rgb);
		vec3 b = lin(farbe2.rgb);
		s.farbe = mix(b, a, 0.4 + 0.6 * fbm(p / 4.0)) * (0.92 + 0.1 * rausch3(p));
		s.glanz = 0.3;
		s.haerte = 25.0;
		s.flaum = 0.3;
	} else if (m == M_GLUT) {
		s.farbe = lin(vec3(1.0, 0.45, 0.12));
		s.licht = 0.9;
		s.glanz = 0.4;
	} else if (m == M_SCHOKO) {
		s.farbe = lin(farbe1.rgb) * (0.92 + 0.1 * rausch3(p / 1.5));
		s.glanz = 0.7;
		s.haerte = 40.0;
	} else if (m == M_GUSS) {
		s.farbe = lin(vec3(1.0, 0.55, 0.78));
		s.glanz = 0.9;
		s.haerte = 55.0;
		s.flaum = 0.1;
	} else if (m == M_FILZ) {
		s.farbe = lin(farbe1.rgb);
		s.flaum = 1.0;
		s.glanz = 0.05;
	} else if (m == M_SCHNEE) {
		s.farbe = vec3(0.95, 0.97, 1.0) * (0.94 + 0.08 * rausch3(p / 0.9));
		s.glanz = 0.35;
		s.haerte = 30.0;
		s.flaum = 0.6;
	}
	// Filz: feine Fasern verbiegen die Normale ein wenig
	if (s.flaum > 0.0) {
		vec3 f = vec3(rausch3(p * 2.6), rausch3(p * 2.6 + 11.0), rausch3(p * 2.6 + 23.0)) - 0.5;
		n = normalize(n + f * 0.22 * s.flaum);
	}
	return s;
}

// Kristall: Flächen mit starkem Hell-Dunkel, Leuchten von innen, helle Kanten
vec3 kristall_licht(vec3 p, vec3 n) {
	vec3 L = normalize(LICHT);
	vec3 V = vec3(0.0, 0.0, 1.0);
	vec3 a = lin(form == 44 ? farbe3.rgb : farbe1.rgb);
	// Kanten: dort weicht die grob gemessene Normale von der genauen ab
	const float e = 0.4;
	const vec2 k = vec2(1.0, -1.0);
	vec3 ng = normalize(k.xyy * szene(p + k.xyy * e).x + k.yyx * szene(p + k.yyx * e).x
			+ k.yxy * szene(p + k.yxy * e).x + k.xxx * szene(p + k.xxx * e).x);
	float kante = smoothstep(0.03, 0.2, length(n - ng));
	float hoch = smoothstep(0.0, 36.0, p.y);
	float dif = max(dot(n, L), 0.0);
	float fres = pow(1.0 - max(dot(n, V), 0.0), 3.0);
	vec3 tief = a * a * a * 0.5;
	vec3 c = mix(tief, a * 0.85, 0.15 + 0.85 * dif);
	c += a * mix(0.06, 0.32, hoch);                      // Leuchten von innen, oben stärker
	c += mix(a, vec3(1.0), 0.5) * fres * 0.5;
	c += mix(a, vec3(1.0), 0.7) * kante * 0.6;
	float sp = pow(max(dot(n, normalize(L + V)), 0.0), 80.0);
	c += vec3(1.0) * sp * 1.2;
	float sch = weicher_schatten(p + n * 0.3, L);
	float ao = umgebung(p, n);
	return c * mix(0.7, 1.0, sch) * mix(0.55, 1.0, ao);
}

// Metall (Gold, Silber): spiegelt eine einfache Umgebung (oben hell, unten warm dunkel)
vec3 metall_licht(vec3 p, vec3 n, vec3 grund) {
	vec3 L = normalize(LICHT);
	vec3 V = vec3(0.0, 0.0, 1.0);
	vec3 r = reflect(-V, n);
	float oben = smoothstep(-0.6, 0.8, r.y + r.x * -0.25);
	vec3 umg = mix(vec3(0.62, 0.48, 0.42), vec3(1.25, 1.2, 1.1), oben);
	umg += vec3(1.0, 0.97, 0.9) * pow(max(dot(r, L), 0.0), 30.0) * 1.8;
	float dif = max(dot(n, L), 0.0);
	vec3 c = grund * umg * (0.72 + 0.45 * dif);
	float fres = pow(1.0 - max(dot(n, V), 0.0), 3.0);
	c += mix(grund, vec3(1.0), 0.5) * fres * 0.35;
	float sch = weicher_schatten(p + n * 0.3, L);
	float ao = umgebung(p, n);
	return c * mix(0.7, 1.0, sch) * mix(0.6, 1.0, ao);
}

vec3 beleuchten(vec3 p, vec3 n, float m, out vec3 teile) {
	if (m == M_KRISTALL) {
		teile = vec3(1.0, 0.0, 0.0);
		return kristall_licht(p, n);
	}
	if (m == M_GOLD || m == M_SILBER) {
		teile = vec3(1.0, 0.0, 0.0);
		return metall_licht(p, n, m == M_GOLD ? lin(vec3(1.0, 0.8, 0.24)) : lin(vec3(0.8, 0.83, 0.9)));
	}
	vec3 nn = n;
	Stoff s = stoff(m, p, nn);
	vec3 L = normalize(LICHT);
	float sch = weicher_schatten(p + n * 0.3, L);
	float ao = umgebung(p, n);
	float wickel = 0.35 + s.flaum * 0.25;
	float dif = clamp((dot(nn, L) + wickel) / (1.0 + wickel), 0.0, 1.0);
	vec3 V = vec3(0.0, 0.0, 1.0);
	vec3 H = normalize(L + V);
	float sp = pow(max(dot(nn, H), 0.0), s.haerte) * s.glanz * (0.3 + 0.7 * sch);
	float fres = pow(1.0 - max(dot(n, V), 0.0), 2.5);
	vec3 himmel = mix(SCHATTEN_FARBE, vec3(0.78, 0.82, 0.95), clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
	vec3 diffus = LICHT_FARBE * dif * mix(0.35, 1.0, sch) + himmel * 0.42 * ao;
	vec3 c = s.farbe * diffus * mix(0.7, 1.0, ao);
	// Filz: heller weicher Rand
	c += s.farbe * fres * (0.35 * s.flaum + 0.12) * mix(0.6, 1.0, sch);
	// Randlicht warm von hinten oben
	c += vec3(1.0, 0.95, 0.85) * pow(fres, 2.0) * max(n.y, 0.0) * 0.25;
	c += vec3(1.0, 0.98, 0.94) * sp;
	c += s.farbe * s.licht;
	teile = vec3(dot(s.farbe * diffus * mix(0.7, 1.0, ao), vec3(0.33)) / max(dot(s.farbe, vec3(0.33)), 1e-3), sp, fres);
	return c;
}

// ---------------------------------------------------------------- Hauptteil

void fragment() {
	vec2 f = UV;
	vec4 summe = vec4(0.0);          // vormultipliziert
	vec3 teile_summe = vec3(0.0);
	float treffer = 0.0;
	const int N = 3;
	vec2 pixel = bereich.zw * SCREEN_PIXEL_SIZE;   // ein Bildpunkt in Spielpixeln
	vec3 hof = mix(lin(farbe1.rgb), vec3(1.0), 0.35);
	vec3 sc = vec3(0.10, 0.06, 0.16);
	for (int sy = 0; sy < N; sy++) {
		for (int sx = 0; sx < N; sx++) {
			vec2 o = (vec2(float(sx), float(sy)) + 0.5) / float(N) - 0.5;
			vec2 xy = vec2(bereich.x + f.x * bereich.z + o.x * pixel.x, bereich.y + (1.0 - f.y) * bereich.w - o.y * pixel.y);
			vec3 ro = vec3(xy, 80.0);
			vec3 rd = vec3(0.0, 0.0, -1.0);
			float t = 0.0;
			bool hit = false;
			vec2 h = vec2(1.0, 0.0);
			for (int i = 0; i < 200; i++) {
				h = szene(ro + rd * t);
				if (h.x < 0.004) {
					hit = true;
					break;
				}
				t += h.x * 0.75;
				if (t > 170.0) {
					break;
				}
			}
			if (hit) {
				vec3 pp = ro + rd * t;
				vec3 n = normale(pp);
				vec3 teile;
				summe += vec4(beleuchten(pp, n, h.y, teile), 1.0);
				teile_summe += teile;
				treffer += 1.0;
			} else {
				// weicher Schatten auf dem Boden unter der Form, darüber ein Lichthof
				float bs = 0.0;
				if (boden_schatten > 0.0) {
					bs = (1.0 - smoothstep(0.0, 1.0, length(vec2(xy.x / boden_schatten, (xy.y + 1.0) / 4.0)))) * 0.4;
				}
				if (form == 33) {
					// Seifenfilm im Ring: schillernd und fast durchsichtig
					vec2 fq = xy - vec2(8.0, 8.0);
					float fr = length(fq);
					if (fr < 9.6) {
						float dicke = fr * 0.11 + fq.y * 0.05 + 1.3;
						vec3 schiller = 0.5 + 0.5 * cos(6.28318 * (dicke + vec3(0.0, 0.33, 0.67)));
						float fa = 0.22 + 0.4 * smoothstep(5.5, 9.6, fr);
						vec3 fc = mix(vec3(1.0), schiller, 0.7) + vec3(1.0) * exp(-dot(fq - vec2(-3.0, 3.5), fq - vec2(-3.0, 3.5)) / 3.0);
						summe += vec4(fc * fa, fa);
						continue;
					}
				}
				float hs = 0.0;
				if (schein.w > 0.0) {
					hs = pow(1.0 - smoothstep(0.0, schein.z, length(xy - schein.xy)), 2.0) * schein.w;
				}
				summe += vec4(hof * hs + sc * bs * (1.0 - hs), hs + bs * (1.0 - hs));
			}
		}
	}
	float anz = float(N * N);
	float alpha = summe.a / anz;
	vec3 farbe = summe.a > 0.0 ? summe.rgb / summe.a : vec3(0.0);
	if (toenung > 0.5) {
		// zum Einfärben im Spiel: R = Licht (halbiert), G = Glanz, B = Rand
		vec3 tt = treffer > 0.0 ? teile_summe / treffer : vec3(0.0);
		COLOR = vec4(clamp(tt.x * 0.5, 0.0, 1.0), clamp(tt.y, 0.0, 1.0), clamp(tt.z, 0.0, 1.0), treffer / anz);
	} else {
		COLOR = vec4(srgb(farbe), alpha);
	}
}
