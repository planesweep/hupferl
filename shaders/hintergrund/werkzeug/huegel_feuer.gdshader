shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Erzeuger: nahtlose Hügelstreifen für Vulkan (Basaltsäulen), Drachenwelt (zerklüfteter Fels mit
// Kristallen) und Finale (Torten mit Sahnehaube). Lichtkanäle wie huegel.gdshader, aber
// B = Farbton 0..0.6, darüber der Zierstoff der Welt: Glut, Kristall oder Sahne.

#include "res://shaders/hintergrund/werkzeug/sdf.gdshaderinc"

uniform int stil = 0;            // 0 Basalt, 1 Drachenfels, 2 Torte
uniform vec4 huegel_a[32];       // x, z, Gipfelhöhe, Farbton
uniform vec4 huegel_b[32];       // Halbachse x, Halbachse z, Tiefe des Abfalls, Zufall
uniform int huegel_anzahl = 0;
uniform float periode = 2048.0;
uniform float zelle = 32.0;      // Breite einer Säule, Größe der Brocken
uniform float unten = -300.0;
uniform float glanz = 0.35;

// Geländehöhe bei x, z; ton = Farbton, gipfel = Höhe des bestimmenden Hügels
float hoehe(vec2 q, out float ton, out float gipfel) {
	float h = unten;
	ton = 0.3;
	gipfel = unten;
	for (int i = 0; i < huegel_anzahl; i++) {
		vec4 a = huegel_a[i];
		vec4 b = huegel_b[i];
		vec2 d = q - a.xy;
		d.x -= periode * round(d.x / periode);
		float l = length(d / b.xy);
		// Grate fallen gerade ab, Drachenfels rundlicher
		float f = stil == 0 ? a.z - b.z * (l * 0.75 + l * l * 0.25) : a.z - b.z * l * l;
		if (f > h) {
			ton = a.w;
			gipfel = a.z;
		}
		h = stil == 1 ? smax(h, f, 30.0) : max(h, f);
	}
	return h;
}

// Abstand zu einem Sechseck (Spitzen in z)
float sechseck(vec2 p, float r) {
	p = abs(p);
	return max(p.x, p.x * 0.5 + p.y * 0.8660254) - r;
}

float basalt(vec3 p, out float m) {
	vec2 g = vec2(zelle, zelle * 1.7320508);
	vec2 a = floor(p.xz / g + 0.5);
	vec2 b = floor(p.xz / g);
	float d = 1e9;
	m = 0.3;
	for (int k = 0; k < 2; k++) {
		vec2 z0 = k == 0 ? a : b;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 z = z0 + vec2(float(i), float(j));
				vec2 c = (z + (k == 0 ? 0.0 : 0.5)) * g;
				vec2 e = p.xz - c;
				if (abs(e.x) > zelle * 1.1 || abs(e.y) > zelle * 1.1) {
					continue;
				}
				float zx = mod(z.x, round(periode / g.x));
				float zufall = hash1(zx * 1.7 + z.y * 37.3 + float(k) * 11.0);
				float ton;
				float gipfel;
				float h = hoehe(c, ton, gipfel) + (zufall - 0.5) * zelle * 1.5;
				float s = sechseck(e, zelle * 0.5 - 4.2);
				float y = p.y - h + 3.0;
				float dd = length(max(vec2(s, y), 0.0)) + min(max(s, y), 0.0) - 3.0;
				if (dd < d) {
					d = dd;
					m = clamp(ton * 0.35 + zufall * 0.25, 0.0, 0.6);
				}
			}
		}
	}
	// zwischen den Säulen liegt Glut: in den Tälern hoch, an den Gipfeln tief
	float t2;
	float g2;
	float glut = p.y - hoehe(p.xz, t2, g2) + mix(1.5, 1.25, 0.0) * zelle * 0.62;
	glut *= 0.7;
	if (glut < d) {
		d = glut;
		m = 1.0;
	}
	return d;
}

float drachenfels(vec3 p, out float m) {
	float ton;
	float gipfel;
	float h = hoehe(p.xz, ton, gipfel);
	// große, weich gefügte Felsbrocken
	float per = round(periode / 58.0);
	vec3 q = p * per / periode;
	q.y *= 1.25;
	q += (vec3(fbm_periodisch(p / 32.0, periode / 32.0, 2), fbm_periodisch(p / 32.0 + 7.0, periode / 32.0, 2), 0.0) - 0.4) * 0.5;
	vec3 zi = floor(q);
	float f1 = 9.0;
	float f2 = 9.0;
	float wahl = 0.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 z = zi + vec3(float(i), float(j), float(k));
				vec3 zp = vec3(mod(z.x, per), z.yz);
				vec3 o = vec3(hash3(zp + 0.3), hash3(zp + 17.7), hash3(zp + 41.1));
				float l = length(z + 0.12 + 0.76 * o - q);
				if (l < f1) {
					f2 = f1;
					f1 = l;
					wahl = o.x;
				} else if (l < f2) {
					f2 = l;
				}
			}
		}
	}
	float fuge = smoothstep(0.0, 0.42, f2 - f1);
	float d = (p.y - h) * 0.62 - fuge * 13.0 + 6.0 + (fbm_periodisch(p / 16.0, periode / 16.0, 3) - 0.45) * 6.0;
	d *= 0.5;   // die Fugen sind steil: kleine Schritte, sonst reißt die Oberfläche auf
	m = clamp(ton * 0.2 + wahl * 0.42, 0.0, 0.6);
	// Kristalle wachsen in Nestern aus dem Fels
	float nx = round(periode / 146.0);
	float w = periode / nx;
	float zx = floor(p.x / w);
	for (int i = -1; i <= 1; i++) {
		float id = mod(zx + float(i), nx);
		if (hash1(id * 3.1 + 5.0) < 0.35) {
			continue;
		}
		vec2 c = vec2((zx + float(i) + 0.25 + 0.5 * hash1(id + 0.7)) * w, 30.0 + 60.0 * hash1(id * 1.9 + 2.0));
		if (abs(p.x - c.x) > 60.0) {
			continue;
		}
		float t2;
		float g2;
		float hc = hoehe(c, t2, g2);
		for (int j = 0; j < 4; j++) {
			float fj = float(j);
			vec3 k = p - vec3(c.x + (fj - 1.5) * 9.0, hc + 16.0, c.y + 8.0 * sin(fj * 2.3));
			k.xy = dreh(-(fj - 1.5) * 0.32) * k.xy;
			k.yz = dreh(0.45) * k.yz;
			float gr = 19.0 + 24.0 * hash1(id * 7.0 + fj);
			float r = 4.0 + gr * 0.09;
			float s = max(sechseck(k.xz, r), sechseck(k.xz, r) * 0.7 + (k.y - gr) * 0.5);
			s = max(s, -k.y - 12.0) * 0.8;
			if (s < d) {
				d = s;
				m = 1.0;
			}
		}
	}
	return d;
}

float torte(vec3 p, out float m) {
	float kuchen = 1e9;
	float sahne = 1e9;
	float ton = 0.3;
	for (int i = 0; i < huegel_anzahl; i++) {
		vec4 a = huegel_a[i];
		vec4 b = huegel_b[i];
		vec3 q = p - vec3(a.x, a.z, a.y);
		q.x -= periode * round(q.x / periode);
		float sx = b.x / b.y;
		// flach gewölbte runde Torte: oben breit gerundet, Seiten fast senkrecht
		vec3 s = vec3(q.x / sx, q.y, q.z);
		float r = length(s.xz);
		s.y += r * r / b.y * 0.13;
		float rund = min(26.0, b.y * 0.3);
		vec2 e = vec2(r - b.y + rund, s.y + rund);
		float d = (length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - rund) * 0.72;
		if (d < kuchen) {
			kuchen = d;
			ton = a.w;
		}
		// Sahnehaube, läuft in runden Nasen herunter
		float w = q.x + q.z * 0.6;
		float nase = pow(0.5 + 0.5 * sin(w / 13.0 + b.w * 40.0), 2.0) * mix(10.0, 46.0, 0.5 + 0.5 * sin(w / 31.0 + b.w * 90.0));
		sahne = min(sahne, smax(d - 5.0, (-s.y - 20.0 - nase) * 0.6, 7.0));
	}
	// Schichten: alle 44 Pixel eine Cremelage, die leicht vorsteht
	float y = mod(p.y + sin(p.x * 6.2831853 * 5.0 / periode) * 4.0, 44.0) - 22.0;
	float lage = smoothstep(6.5, 4.0, abs(y));
	kuchen -= lage * 2.6;
	kuchen += (fbm_periodisch(p / 8.0, periode / 8.0, 2) - 0.4) * 2.6 * (1.0 - lage);
	m = lage > 0.5 ? 0.8 : clamp(ton * 0.6, 0.0, 0.6);
	float d = kuchen;
	if (sahne < d) {
		d = sahne;
		m = 1.0;
	}
	float boden = p.y - unten;
	return min(d * 0.7, boden);
}

float szene(vec3 p, out float m) {
	if (stil == 0) {
		return basalt(p, m);
	} else if (stil == 1) {
		return drachenfels(p, m);
	}
	return torte(p, m);
}

float karte(vec3 p) {
	float m;
	return szene(p, m);
}

#include "res://shaders/hintergrund/werkzeug/raymarch.gdshaderinc"

// Wie verdeckung(), aber für Abstandsfelder, die nur einen Teil (mass) des echten Abstands melden
float mulden(vec3 p, vec3 n, float skala, float mass) {
	float occ = 0.0;
	float w = 1.0;
	for (int i = 1; i <= 6; i++) {
		float h = skala * float(i) / 6.0;
		occ += (h - min(karte(p + n * h) / mass, h * 1.2)) * w;
		w *= 0.7;
	}
	return clamp(1.0 - 1.6 * occ / skala, 0.0, 1.0);
}

void fragment() {
	float mass = stil == 0 ? 1.0 : (stil == 1 ? 0.42 : 0.5);
	vec2 pix0 = kachel_pos + UV * kachel_groesse - 0.5;
	vec3 summe = vec3(0.0);
	float deck = 0.0;
	int n = unterproben;
	vec3 l = normalize(LICHT);
	for (int j = 0; j < n; j++) {
		for (int i = 0; i < n; i++) {
			vec2 w = welt_punkt(pix0 + (vec2(float(i), float(j)) + 0.5) / float(n));
			vec3 ro;
			vec3 rd;
			strahl(w, 420.0, ro, rd);
			float t = marsch(ro, rd, 900.0);
			if (t > 0.0) {
				vec3 p = ro + rd * t;
				vec3 nr = normale(p, stil == 0 ? 0.7 : 1.3);
				float ton;
				szene(p, ton);
				float nv = clamp(dot(nr, -rd), 0.0, 1.0);
				float dif = clamp((dot(nr, l) + 0.3) / 1.3, 0.0, 1.0);
				float sch = schatten(p + nr * (stil == 0 ? 2.0 : 5.0), l, stil == 0 ? 2.0 : 4.0, 500.0, 6.0 / mass);
				float ao = mulden(p, nr, 30.0, mass);
				float sheen = pow(1.0 - nv, 3.0) * smoothstep(-0.1, 0.7, nr.y) * mix(0.4, 1.0, sch);
				float blank = ton > 0.9 && stil > 0 ? pow(max(dot(nr, normalize(l - rd)), 0.0), 60.0) * 0.22 : 0.0;
				float r = clamp(dif * sch * 0.85 + sheen * glanz + blank, 0.0, 1.0);
				float g = ao * (0.45 + 0.55 * clamp(nr.y * 0.5 + 0.5, 0.0, 1.0));
				summe += vec3(r, g, ton);
				deck += 1.0;
			}
		}
	}
	COLOR = vec4(deck > 0.0 ? summe / deck : vec3(0.0), deck / float(n * n));
}
