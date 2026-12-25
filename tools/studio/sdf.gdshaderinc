// Bausteine für das Figuren-Studio: Formen (SDF), weiches Verschmelzen, Rauschen.
// Ein Treffer ist vec3(Abstand zur Haut, Material, Felllänge).

uniform vec4 j[32];               // Gelenke und Gesicht, siehe rig.gd
uniform vec3 cam_ziel = vec3(0.0, 1.0, 0.0);
uniform float cam_hoehe = 3.3;    // so viele Einheiten sind im Bild hoch
uniform float cam_yaw = 0.78;     // Figur schaut nach rechts und etwas zu uns
uniform float cam_pitch = 0.10;
uniform vec2 bild = vec2(384.0, 384.0);
uniform int proben = 3;           // Kantenglättung: proben x proben Strahlen je Pixel
uniform int modus = 0;            // 0 = Farbe, 1 = Maske (einfärbbare Teile)
uniform float fell_dichte = 44.0;
uniform float licht_x = 1.0;      // beim Umdrehen wandert das Licht von links (1) nach rechts (-1), siehe scripts/drehung.gd

mat3 dreh(vec3 a) {
	vec3 c = cos(a);
	vec3 s = sin(a);
	mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x));
	mat3 ry = mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y));
	mat3 rz = mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));
	return ry * rx * rz;
}

float smin(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float smax(float a, float b, float k) {
	return -smin(-a, -b, k);
}

// Weich verschmelzen: Material vom näheren Teil, Felllänge gemischt
vec3 su(vec3 a, vec3 b, float k) {
	float h = clamp(0.5 + 0.5 * (b.x - a.x) / k, 0.0, 1.0);
	return vec3(smin(a.x, b.x, k), a.x < b.x ? a.y : b.y, mix(b.z, a.z, h));
}

// Hart vereinigen: verglichen wird die Außenkante des Fells
vec3 uu(vec3 a, vec3 b) {
	return (a.x - a.z) < (b.x - b.z) ? a : b;
}

float ell(vec3 p, vec3 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k0 < 0.6 ? (k0 - 1.0) * min(min(r.x, r.y), r.z) : k0 * (k0 - 1.0) / k1;
}

float kapsel(vec3 p, vec3 a, vec3 b, float ra, float rb) {
	vec3 pa = p - a;
	vec3 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}

float rbox(vec3 p, vec3 b, float r) {
	vec3 q = abs(p) - b + r;
	return length(max(q, vec3(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

float ring(vec3 p, float gross, float klein) {
	return length(vec2(length(p.xz) - gross, p.y)) - klein;
}

// Stehender Kegelstumpf, Fuß bei y = 0
float kegel(vec3 p, float h, float r0, float r1) {
	float t = clamp(p.y / h, 0.0, 1.0);
	float d = (length(p.xz) - mix(r0, r1, t)) * h / length(vec2(h, r0 - r1));
	return max(d, max(-p.y, p.y - h));
}

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float rausch(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash31(i), hash31(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 0.0)), hash31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0.0, 0.0, 1.0)), hash31(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 1.0)), hash31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return rausch(p) * 0.55 + rausch(p * 2.03 + 7.1) * 0.29 + rausch(p * 4.1 + 3.7) * 0.16;
}

// sRGB-Hexwert als lineare Farbe
vec3 hex(int c) {
	vec3 s = vec3(float((c >> 16) & 255), float((c >> 8) & 255), float(c & 255)) / 255.0;
	return pow(s, vec3(2.2));
}
