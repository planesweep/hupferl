// Die vier Spielfiguren. ART: 0 = Leo (Löwe), 1 = Panti (Panther), 2 = Pandi (Panda), 3 = Wuffi (Welpe)
// und die Bewohner: 4 = Hoppel (Hase), 5 = Mimi (Maus), 6 = Buddel (Maulwurf), 7 = Oma Yeti, 8 = Löschi (Feuerwehrfrosch),
// 9 = Ritter Igel, 10 = Schweini (Konditorin): Helme, Kleidung und Werkzeug dazu in bewohner_teile.gdshaderinc
// Die Figur schaut nach +Z, +X ist ihre linke Seite, Füße auf y = 0, Kopfoberkante etwa bei 2.
#include "res://tools/studio/sdf.gdshaderinc"

const float M_FELL = 1.0;
const float M_HELL = 2.0;
const float M_MAEHNE = 3.0;
const float M_OHR = 4.0;
const float M_NASE = 5.0;
const float M_AUGE = 6.0;
const float M_MUND = 7.0;
const float M_TUCH = 8.0;
const float M_ZUNGE = 9.0;
const float M_GLIED = 10.0;
const float M_BRAUE = 11.0;
const float M_BAMBUS = 12.0;
const float M_BLATT = 13.0;
const float M_HELM = 14.0;
const float M_LAMPE = 15.0;
const float M_METALL = 16.0;
const float M_PFOTE = 17.0;       // nackte Pfoten
const float M_STACHEL = 18.0;
const float M_WOLLE = 19.0;
const float M_STOFF = 20.0;       // Jacke, Schürze, Mütze
const float M_HOLZ = 21.0;
const float M_ZAHN = 22.0;
const float M_HAAR = 23.0;
const float M_FEDER = 24.0;

#if ART == 0
const vec3 AUGE_POS = vec3(0.235, 0.040, 0.455);
const vec3 AUGE_R = vec3(0.170, 0.218, 0.118);
const vec3 KOPF_R = vec3(0.60, 0.55, 0.53);
const float FELL = 0.045;
#elif ART == 1
const vec3 AUGE_POS = vec3(0.245, 0.03, 0.42);
const vec3 AUGE_R = vec3(0.170, 0.205, 0.122);
const vec3 KOPF_R = vec3(0.58, 0.51, 0.51);
const float FELL = 0.035;
#elif ART == 2
const vec3 AUGE_POS = vec3(0.225, 0.02, 0.475);
const vec3 AUGE_R = vec3(0.140, 0.176, 0.106);
const vec3 KOPF_R = vec3(0.64, 0.56, 0.55);
const float FELL = 0.060;
#elif ART == 4
const vec3 AUGE_POS = vec3(0.225, 0.04, 0.445);
const vec3 AUGE_R = vec3(0.150, 0.205, 0.114);
const vec3 KOPF_R = vec3(0.54, 0.52, 0.52);
const float FELL = 0.055;
#elif ART == 5
const vec3 AUGE_POS = vec3(0.215, 0.05, 0.445);
const vec3 AUGE_R = vec3(0.142, 0.185, 0.112);
const vec3 KOPF_R = vec3(0.55, 0.50, 0.52);
const float FELL = 0.040;
#elif ART == 6
const vec3 AUGE_POS = vec3(0.190, 0.035, 0.480);
const vec3 AUGE_R = vec3(0.122, 0.158, 0.096);
const vec3 KOPF_R = vec3(0.56, 0.50, 0.53);
const float FELL = 0.036;
#elif ART == 7
const vec3 AUGE_POS = vec3(0.205, 0.015, 0.490);
const vec3 AUGE_R = vec3(0.132, 0.165, 0.100);
const vec3 KOPF_R = vec3(0.60, 0.56, 0.54);
const float FELL = 0.095;
#elif ART == 8
const vec3 AUGE_POS = vec3(0.300, 0.335, 0.300);
const vec3 AUGE_R = vec3(0.182, 0.205, 0.150);
const vec3 KOPF_R = vec3(0.64, 0.45, 0.52);
const float FELL = 0.0;
#elif ART == 9
const vec3 AUGE_POS = vec3(0.205, 0.000, 0.430);
const vec3 AUGE_R = vec3(0.150, 0.195, 0.110);
const vec3 KOPF_R = vec3(0.52, 0.49, 0.50);
const float FELL = 0.042;
#elif ART == 10
const vec3 AUGE_POS = vec3(0.235, 0.060, 0.455);
const vec3 AUGE_R = vec3(0.145, 0.185, 0.108);
const vec3 KOPF_R = vec3(0.60, 0.53, 0.53);
const float FELL = 0.018;
#else
const vec3 AUGE_POS = vec3(0.215, 0.04, 0.44);
const vec3 AUGE_R = vec3(0.158, 0.202, 0.114);
const vec3 KOPF_R = vec3(0.54, 0.54, 0.52);
const float FELL = 0.050;
#endif

// Mund: halbe Breite und wie stark die Mundwinkel hochgehen
#if ART == 8
const float MUND_B = 0.300;
const float MUND_K = 0.95;
#else
const float MUND_B = 0.165;
const float MUND_K = 2.3;
#endif

vec3 im_kopf(vec3 p) {
	return transpose(dreh(j[3].xyz)) * (p - j[2].xyz);
}

vec3 im_koerper(vec3 p) {
	return transpose(dreh(j[1].xyz)) * (p - j[0].xyz);
}

#if ART >= 6
#include "res://tools/studio/bewohner_teile.gdshaderinc"
#endif

vec3 kopf(vec3 p) {
	vec3 q = im_kopf(p);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	float auge = ell(s - AUGE_POS + vec3(0.0, 0.0, 0.035 * max(j[13].x, j[16].z)), AUGE_R);
	// Schädel mit Pausbacken
	float d = ell(q, KOPF_R);
	d = smin(d, ell(s - vec3(0.27, -0.20, 0.20), vec3(0.27, 0.23, 0.26)), 0.22);
	vec3 r = vec3(d, M_FELL, FELL);
	// Schnauze
#if ART == 1
	vec3 mz = vec3(0.095, -0.175, 0.475);
	float schn = ell(s - mz, vec3(0.165, 0.125, 0.145));
#elif ART == 3
	vec3 mz = vec3(0.075, -0.165, 0.53);
	float schn = ell(s - mz, vec3(0.185, 0.150, 0.215));
#elif ART == 6
	vec3 mz = vec3(0.055, -0.165, 0.56);
	float schn = ell(s - mz, vec3(0.165, 0.130, 0.250));
#elif ART == 8
	// breites Froschmaul: heller Unterkiefer über die ganze Breite
	vec3 mz = vec3(0.0, -0.110, 0.44);
	float schn = ell(q - vec3(0.0, -0.215, 0.230), vec3(0.520, 0.225, 0.350));
#elif ART == 9
	// spitze Igelschnauze
	vec3 mz = vec3(0.045, -0.180, 0.52);
	float schn = ell(s - mz, vec3(0.140, 0.115, 0.215));
	schn = smin(schn, kapsel(q, vec3(0.0, -0.150, 0.38), vec3(0.0, -0.115, 0.760), 0.200, 0.055), 0.05);
#elif ART == 10
	vec3 mz = vec3(0.060, -0.235, 0.47);
	float schn = ell(s - mz, vec3(0.200, 0.130, 0.160));
#else
	vec3 mz = vec3(0.090, -0.175, 0.50);
	float schn = ell(s - mz, vec3(0.180, 0.140, 0.165));
#endif
	float kinn = ell(q - vec3(0.0, -0.29 - 0.08 * j[13].y, 0.42), vec3(0.17, 0.10 + 0.03 * j[13].y, 0.13));
	schn = smin(schn, kinn, 0.06);
	r = su(r, vec3(schn, M_HELL, 0.022), 0.07);
	// Mund: Mulde, die beim Freuen aufgeht
	float auf = j[13].y;
	float am_mund = 1.0;
	if (auf > 0.01) {
		// lachender Mund: oben ein Bogen nach unten, unten rund
		vec3 mp = q - vec3(0.0, mz.y - 0.082, mz.z + 0.10);
		mp.y -= MUND_K * mp.x * mp.x;        // Mundwinkel nach oben: immer ein Lächeln
		float mund = ell(mp, vec3(MUND_B, 0.155 * auf + 0.01, 0.17));
		mund = smax(mund, mp.y + 0.015 - 0.7 * mp.x * mp.x, 0.02);
		am_mund = smoothstep(0.004, 0.045, mund);
		r.z *= am_mund;
		if (-mund > r.x - 0.008) {
			r = vec3(max(r.x, -mund), M_MUND, 0.0);
		}
		float zunge = ell(mp - vec3(0.0, -0.125 * auf - 0.01, -0.075), vec3(0.085, 0.060 * auf, 0.080));
		if (mund < 0.01) {
			r = uu(r, vec3(zunge, M_ZUNGE, 0.0));
		}
	}
	// Fell um Augen, Nase und Mund kürzer
	vec3 np = vec3(0.0, mz.y + 0.085, mz.z + (ART == 3 ? 0.185 : 0.135));
	float nase = ell(q - np, ART == 3 ? vec3(0.092, 0.066, 0.066) : vec3(0.072, 0.050, 0.052));
	nase = smin(nase, ell(q - np + vec3(0.0, 0.035, 0.006), vec3(0.034, 0.045, 0.038)), 0.035);
#if ART == 6
	// dicke rosa Rüsselnase
	nase = ell(q - vec3(0.0, -0.095, 0.800), vec3(0.128, 0.105, 0.095));
#elif ART == 8
	nase = 1e3;
#elif ART == 9
	nase = ell(q - vec3(0.0, -0.095, 0.845), vec3(0.088, 0.076, 0.072));
#elif ART == 10
	// Steckdose: flache Scheibe mit zwei Löchern (die malt farbe())
	vec3 rq = q - vec3(0.0, -0.105, 0.545);
	nase = smax(ell(rq, vec3(0.190, 0.142, 0.200)), rq.z - 0.105, 0.05);
#endif
	r.z *= smoothstep(-0.01, 0.10, auge) * smoothstep(0.0, 0.06, nase) * mix(0.35, 1.0, smoothstep(0.55, 0.20, q.z));
	r.z = max(r.z, 0.012 * am_mund);
	if (r.y == M_MUND || r.y == M_ZUNGE) {
		r.z = 0.0;
	}

	// Ohren
#if ART == 0
	vec3 oq = s - vec3(0.49, 0.50, 0.16);
	float ohr = ell(oq, vec3(0.200, 0.200, 0.105));
	float innen = ell(oq - vec3(-0.010, -0.015, 0.085), vec3(0.130, 0.130, 0.058));
	r = su(r, vec3(ohr, M_FELL, 0.04), 0.05);
	r = uu(r, vec3(innen, M_OHR, 0.018));
#elif ART == 1
	vec3 oq = dreh(vec3(-0.12, 0.0, 0.34 + j[16].x * 0.3)) * (s - vec3(0.34, 0.42, 0.0));
	float ohr = ell(oq - vec3(0.0, 0.10, 0.0), vec3(0.185, 0.29, 0.10));
	ohr = smin(ohr, kapsel(oq, vec3(0.0, 0.1, 0.0), vec3(0.015, 0.345, 0.0), 0.10, 0.035), 0.08);
	float innen = ell(oq - vec3(0.0, 0.10, 0.075), vec3(0.115, 0.20, 0.055));
	r = su(r, vec3(ohr, M_FELL, 0.03), 0.06);
	r = uu(r, vec3(innen, M_OHR, 0.018));
#elif ART == 2
	vec3 oq = s - vec3(0.46, 0.44, -0.04);
	float ohr = ell(oq, vec3(0.205, 0.200, 0.120));
	r = su(r, vec3(ohr, M_GLIED, 0.055), 0.03);
#elif ART == 4
	// lange Löffel, einer knickt lustig ab; wippen mit j[16].x
	float seite = sign(q.x);
	float w = j[16].x * 0.6 + seite * j[16].y;
	vec3 a0 = vec3(0.20, 0.40, -0.02);
	vec3 a1 = a0 + vec3(0.10 + 0.10 * w, 0.36, -0.04);
	vec3 a2 = a1 + (seite > 0.0 ? vec3(0.07 + 0.16 * w, 0.27, -0.03) : vec3(0.27, 0.02 + 0.10 * w, 0.12));
	vec3 oq = s;
	oq.z = (oq.z + 0.03) * 1.7 - 0.03;
	float ohr = smin(kapsel(oq, a0, a1, 0.10, 0.145), kapsel(oq, a1, a2, 0.145, 0.095), 0.06) * 0.72;
	r = su(r, vec3(ohr, M_FELL, 0.035), 0.05);
	vec3 iv = vec3(0.0, 0.0, 0.135);
	float innen = smin(kapsel(oq, a0 + iv + vec3(0.02, 0.10, 0.0), a1 + iv, 0.045, 0.080), kapsel(oq, a1 + iv, mix(a1, a2, 0.75) + iv, 0.080, 0.045), 0.04) * 0.72;
	r = uu(r, vec3(innen, M_OHR, 0.015));
#elif ART == 5
	// riesige runde Mausohren
	vec3 oq = dreh(vec3(0.0, 0.25, 0.10 + j[16].x * 0.25)) * (s - vec3(0.52, 0.42, -0.04));
	float ohr = ell(oq, vec3(0.315, 0.320, 0.100));
	float innen = ell(oq - vec3(0.0, -0.01, 0.075), vec3(0.230, 0.235, 0.055));
	r = su(r, vec3(ohr, M_FELL, 0.03), 0.05);
	r = uu(r, vec3(innen, M_OHR, 0.015));
#elif ART >= 6
	r = kopfputz(q, s, r);
#else
	// Schlappohren, wippen mit j[16].x
	float seite = sign(q.x);
	vec3 a0 = vec3(0.37, 0.37, 0.02);
	float w = j[16].x + seite * j[16].y;
	vec3 a1 = a0 + vec3(0.225 + 0.10 * w, 0.02 + 0.26 * w, 0.03);
	vec3 a2 = a1 + vec3(0.085 + 0.12 * w, -0.40 + 0.42 * w, 0.05);
	vec3 oq = s;
	oq.z = (oq.z - 0.04) * 1.75 + 0.04;
	float ohr = smin(kapsel(oq, a0, a1, 0.12, 0.155), kapsel(oq, a1, a2, 0.155, 0.185), 0.10) * 0.72;
	r = su(r, vec3(ohr, M_GLIED, 0.05), 0.035);
#endif

	// Haarschopf
#if ART == 3 || ART == 1 || ART == 5
	float schopf = kapsel(q, vec3(0.0, 0.47, 0.12), vec3(0.05, 0.63, 0.17), 0.09, 0.03);
	schopf = smin(schopf, kapsel(q, vec3(-0.06, 0.46, 0.10), vec3(-0.12, 0.60, 0.13), 0.07, 0.025), 0.05);
	r = su(r, vec3(schopf, M_FELL, 0.05), 0.08);
#endif

#if ART == 0
	// Mähne: dicker Kranz aus Locken hinter dem Gesicht
	vec3 mq = q - vec3(0.0, 0.03, -0.13);
	float win = atan(mq.y, mq.x);
	float rad = length(mq.xy);
	float dreher = win + 0.55 * mq.z;
	float vorn = abs(sin(dreher * 5.5 + 0.4));
	float hinten = abs(sin(dreher * 5.5 + 1.97));
	float tiefe = smoothstep(-0.16, 0.10, mq.z);
	float locken = mix(hinten, vorn, tiefe) * 0.085 - 0.035 + 0.03 * (rausch(mq * 6.0) - 0.5);
	float kranz = length(vec2(rad - 0.585, mq.z * 0.92)) - (0.200 + locken * smoothstep(0.40, 0.72, rad));
	kranz = smin(kranz, ell(mq - vec3(0.0, 0.0, -0.14), vec3(0.64, 0.64, 0.38)), 0.10);
	vec3 mae = vec3(kranz * 0.78, M_MAEHNE, 0.085);
	r = uu(r, mae);
	// Stirnlocke
	float locke = kapsel(q, vec3(0.0, 0.55, 0.28), vec3(0.08, 0.44, 0.49), 0.110, 0.035);
	locke = smin(locke, kapsel(q, vec3(-0.11, 0.55, 0.26), vec3(-0.14, 0.45, 0.46), 0.095, 0.03), 0.04);
	r = uu(r, vec3(locke, M_MAEHNE, 0.05));
#endif

	r = uu(r, vec3(auge, M_AUGE, 0.0));
	r = uu(r, vec3(nase, M_NASE, 0.0));
	// Augenbrauen
	float bw = j[16].w;
	vec3 b0 = AUGE_POS + vec3(-0.066, AUGE_R.y + 0.038 + 0.048 * bw + 0.045 * min(bw, 0.0), 0.028);
	vec3 b1 = AUGE_POS + vec3(0.006, AUGE_R.y + 0.066 + 0.044 * bw, 0.008);
	vec3 b2 = AUGE_POS + vec3(0.080, AUGE_R.y + 0.032 + 0.032 * bw, -0.045);
#if ART == 8
	const vec3 weg = vec3(0.0, 0.055, 0.075);    // sitzt auf dem Augenhügel statt in der Luft
#else
	const vec3 weg = vec3(0.0);
#endif
	float br = smin(kapsel(s + weg, b0, b1, 0.014, 0.021), kapsel(s + weg, b1, b2, 0.021, 0.012), 0.02);
#if ART == 9
	br += step(0.35, j[20].x);     // Helm ist unten: keine Brauen
#endif
	r = uu(r, vec3(br, M_BRAUE, 0.0));
	return r;
}

vec3 map(vec3 p) {
	// Rumpf
	vec3 k = im_koerper(p);
	float q = j[0].w;
#if ART == 2
	float rumpf = ell(k, vec3(0.42 / sqrt(q), 0.42 * q, 0.39 / sqrt(q)));
#elif ART == 1
	float rumpf = ell(k, vec3(0.335 / sqrt(q), 0.41 * q, 0.31 / sqrt(q)));
#elif ART == 7
	float rumpf = ell(k, vec3(0.455 / sqrt(q), 0.43 * q, 0.42 / sqrt(q)));
#elif ART == 10
	float rumpf = ell(k, vec3(0.420 / sqrt(q), 0.41 * q, 0.395 / sqrt(q)));
#else
	float rumpf = ell(k, vec3(0.365 / sqrt(q), 0.41 * q, 0.335 / sqrt(q)));
#endif
	vec3 r = vec3(rumpf, M_FELL, FELL);
	mat3 kr = dreh(j[1].xyz);
	const float g = (ART == 2) ? M_GLIED : M_FELL;
#if ART == 8
	r.y = M_STOFF;                 // Feuerwehrjacke: Rumpf und Ärmel aus Stoff
	const float g_arm = M_STOFF;
#else
	const float g_arm = g;
#endif
#if ART == 2
	// Panda: dunkles Band über den Schultern
	if (k.y > 0.13) {
		r.y = M_GLIED;
	}
#endif
	for (int i = 0; i < 2; i++) {
		float seite = i == 0 ? 1.0 : -1.0;
		// Beine mit dicken Pfoten
		vec3 huefte = j[0].xyz + kr * vec3(0.17 * seite, -0.22 * q, 0.0);
		vec3 fuss = j[6 + i].xyz;
		float bein = kapsel(p, huefte, fuss + vec3(0.0, 0.05, -0.03), 0.165, 0.125);
		vec3 fq = transpose(dreh(vec3(j[6 + i].w, 0.0, 0.0))) * (p - fuss);
		float pf = ell(fq - vec3(0.0, 0.0, 0.055), vec3(0.158, 0.115, 0.205));
		pf = max(pf, -(fq.y + 0.095));
		// Zehen
		vec3 zq = vec3(abs(fq.x), fq.y, fq.z);
		pf = smin(pf, length(zq - vec3(0.0, -0.01, 0.215)) - 0.072, 0.035);
		pf = smin(pf, length(zq - vec3(0.095, -0.015, 0.185)) - 0.064, 0.035);
		r = su(r, vec3(bein, g, FELL * 0.9), 0.10);
#if ART == 8
		// Froschfüße: lange Zehen mit runden Spitzen
		pf = smin(pf, kapsel(zq, vec3(0.05, -0.03, 0.12), vec3(0.150, -0.045, 0.270), 0.050, 0.062), 0.05);
		pf = smin(pf, kapsel(fq, vec3(0.0, -0.03, 0.12), vec3(0.0, -0.045, 0.320), 0.050, 0.062), 0.05);
		r = su(r, vec3(pf, g, 0.0), 0.05);
#elif ART == 6 || ART == 7
		r = su(r, vec3(pf, M_PFOTE, 0.012), 0.05);
#else
		r = su(r, vec3(pf, g, 0.022), 0.05);
#endif
		// Arme mit runden Pfoten
		vec3 schulter = j[0].xyz + kr * vec3(0.27 * seite, 0.17 * q, 0.02);
		vec3 hand = j[4 + i].xyz;
		vec3 ell_b = mix(schulter, hand, 0.52) + kr * vec3(0.05 * seite, -0.03, -0.035);
		float arm = smin(kapsel(p, schulter, ell_b, 0.105, 0.098), kapsel(p, ell_b, hand, 0.098, 0.105), 0.05);
#if ART == 6 || ART == 8
		r = su(r, vec3(arm, g_arm, FELL * 0.8), 0.045);
		vec3 aus = normalize(hand - ell_b);
		vec3 qu = normalize(cross(aus, vec3(0.0, 0.0, 1.0)) + vec3(0.001));
		vec3 hz = p - hand;
#if ART == 6
		// große rosa Grabeschaufeln mit Krallen
		r = su(r, vec3(ell(hz - aus * 0.03, vec3(0.175, 0.165, 0.150)), M_PFOTE, 0.010), 0.03);
		float kralle = 1e3;
		for (int z = -1; z <= 1; z++) {
			vec3 wo = normalize(aus + qu * float(z) * 0.55 + vec3(0.0, 0.0, 0.25));
			kralle = min(kralle, kapsel(hz, wo * 0.15, wo * 0.265, 0.040, 0.014));
		}
		r = uu(r, vec3(kralle, M_ZAHN, 0.0));
#else
		// grüne Hand mit drei runden Fingerkuppen
		float ha = length(hz - aus * 0.05) - 0.128;
		for (int z = -1; z <= 1; z++) {
			vec3 wo = normalize(aus + qu * float(z) * 0.75);
			ha = smin(ha, kapsel(hz, wo * 0.08, wo * 0.215, 0.042, 0.056), 0.03);
		}
		r = uu(r, vec3(ha, M_PFOTE, 0.0));
#endif
#else
		arm = smin(arm, length(p - hand) - 0.135, 0.06);
		r = su(r, vec3(arm, g_arm, FELL * 0.8), 0.045);
#endif
	}
#if ART >= 6
	r = kleidung(p, k, q, r);
#endif
	// Schwanz
#if ART == 7 || ART == 8 || ART == 9
	// keiner zu sehen
#elif ART == 2 || ART == 4
	r = su(r, vec3(length(p - j[8].xyz) - (ART == 4 ? 0.155 : 0.13), ART == 4 ? M_HELL : M_FELL, ART == 4 ? 0.08 : 0.06), 0.05);
#else
	float dick = ART == 0 ? 0.045 : (ART == 1 ? 0.075 : (ART == 5 ? 0.036 : (ART == 10 ? 0.040 : 0.085)));
	float sw = 1e3;
	for (int i = 8; i < 12; i++) {
		float t0 = float(i - 8) / 4.0;
		float r0 = ART == 3 ? mix(dick * 1.15, dick * 0.75, t0) : dick;
		float r1 = ART == 3 ? mix(dick * 1.15, dick * 0.75, t0 + 0.25) : dick;
		sw = smin(sw, kapsel(p, j[i].xyz, j[i + 1].xyz, r0, r1), 0.03);
	}
	r = su(r, vec3(sw, ART == 5 || ART == 6 ? M_OHR : M_FELL, ART == 0 ? 0.022 : (ART >= 5 ? 0.012 : 0.05)), 0.05);
#if ART == 0
	vec3 qd = normalize(j[12].xyz - j[11].xyz);
	r = uu(r, vec3(kapsel(p, j[12].xyz, j[12].xyz + qd * 0.13, 0.115, 0.045), M_MAEHNE, 0.07));
#endif
#endif
	// Kopf
	r = uu(r, kopf(p));
	// Halstuch: gewickelter Ring, Knoten hinten, zwei flatternde Enden
	vec3 hals = j[0].xyz + kr * vec3(0.0, 0.335 * q, 0.02);
	vec3 tq = transpose(kr) * (p - hals);
	tq.y += 0.10 * tq.z + 0.02;
	float falte = 0.010 * sin(atan(tq.x, tq.z) * 9.0 + tq.y * 30.0);
	float tuch = length(vec2(length(tq.xz * vec2(1.0, 1.06)) - 0.315, tq.y * 0.80)) - 0.105 - falte;
	// Zipfel vorne
	vec3 dq = tq - vec3(0.0, -0.06, ART == 2 || ART == 10 ? 0.430 : (ART == 7 ? 0.475 : (ART == 9 ? 0.430 : 0.385)));
	dq.z += dq.y * 0.12;
	dq.z += 0.016 * sin(dq.x * 15.0 + 0.6) * smoothstep(0.05, -0.20, dq.y);
	float zip = smax(abs(dq.z) - 0.012, smax(dq.y - 0.05, abs(dq.x) * 0.80 - (dq.y + 0.25) * 0.72, 0.05), 0.045) * 0.70 - 0.026;
	tuch = smin(tuch, zip, 0.05);
	vec3 kn = j[14].xyz;
	tuch = smin(tuch, length(p - kn) - 0.085, 0.03);
	vec3 e1 = j[15].xyz;
	vec3 e2 = e1 + vec3(0.03, -0.14, 0.05);
	for (int i = 0; i < 2; i++) {
		vec3 en = i == 0 ? e1 : e2;
		vec3 ri = normalize(en - kn);
		vec3 qu = normalize(cross(ri, vec3(1.0, 0.0, 0.0)));
		vec3 lp = p - kn;
		float l = dot(lp, ri);
		float len = length(en - kn);
		float br = mix(0.045, 0.115, clamp(l / len, 0.0, 1.0));
		vec3 lok = vec3(lp.x - 0.03 * sin(l * 9.0 + j[15].w), dot(lp, qu), l - len * 0.5);
		tuch = smin(tuch, rbox(lok, vec3(0.026, br, len * 0.5), 0.022) * 0.85, 0.02);
	}
	r = uu(r, vec3(tuch * 0.9, M_TUCH, 0.0));
#if ART == 2
	// Bambus zum Mampfen: j[18] Mitte (w = Länge, 0 = keiner), j[19] Richtung
	if (j[18].w > 0.01) {
		vec3 bd = normalize(j[19].xyz);
		vec3 bp = p - j[18].xyz;
		float bl = clamp(dot(bp, bd), -j[18].w * 0.5, j[18].w * 0.5);
		float bam = length(bp - bd * bl) - 0.050 - 0.012 * smoothstep(0.86, 1.0, cos(bl * 24.0));
		r = uu(r, vec3(bam, M_BAMBUS, 0.0));
		vec3 bo = bp - bd * j[18].w * 0.5;
		float bt = ell(bo - vec3(0.07, 0.10, 0.0), vec3(0.035, 0.13, 0.050));
		bt = min(bt, ell(bo - vec3(-0.06, 0.12, 0.03), vec3(0.035, 0.12, 0.045)));
		r = uu(r, vec3(bt * 0.8, M_BLATT, 0.0));
	}
#endif
	return r;
}

vec4 auge(vec3 p) {
	vec3 q = im_kopf(p);
	float seite = sign(q.x);
	vec3 s = vec3(abs(q.x), q.y, q.z);
	vec2 u = (s.xy - AUGE_POS.xy) / AUGE_R.xy;
	u.x *= seite;                              // echte Richtung: +1 = linke Seite der Figur
	vec2 blick = j[13].zw;
	blick.x -= seite * j[17].y;                // schielen
	// Lider
#if ART == 1
	vec3 lid = hex(0x4a3f78);
#elif ART == 2
	vec3 lid = hex(0x3a3844);
#elif ART == 0
	vec3 lid = hex(0xf5ab58);
#elif ART == 4
	vec3 lid = hex(0xe8d2c4);
#elif ART == 5
	vec3 lid = hex(0x9aa2c0);
#elif ART == 6
	vec3 lid = hex(0x7a5648);
#elif ART == 7
	vec3 lid = hex(0x9ab8ea);
#elif ART == 8
	vec3 lid = hex(0x76c84a);
#elif ART == 9
	vec3 lid = hex(0xd8ae80);
#elif ART == 10
	vec3 lid = hex(0xf4a0b4);
#else
	vec3 lid = hex(0xe0a868);
#endif
	float zu = j[13].x;
	float froh = j[16].z;
#if ART == 8 || ART == 9
	const float tief = 0.02;       // Wangen verdecken hier das untere Auge: Lidstrich höher
#else
	const float tief = -0.35;
#endif
	float oben = mix(1.25, tief, zu) - 0.18 * u.x * u.x;
	float unten = mix(-1.25, tief - 0.07, zu);
	if (froh > 0.5) {
		float bogen = smoothstep(0.24, 0.12, abs(u.y - (0.30 - 0.85 * u.x * u.x))) * step(abs(u.x), 0.88);
		return vec4(mix(lid * (0.86 + 0.28 * fbm(p * 26.0)), ART == 2 ? hex(0xf4f2ff) : hex(0x1a1018), bogen), 0.0);
	}
	float strich = smoothstep(0.16, 0.06, abs(u.y - oben));
	if (u.y > oben || u.y < unten) {
		return vec4(mix(lid * (0.80 + 0.28 * fbm(p * 26.0)), hex(0x1a1018), strich * zu), 0.0);
	}
	// Augapfel mit weichem Schatten vom Oberlid
	vec3 c = mix(hex(0xe9e4f4), hex(0xffffff), smoothstep(0.9, 0.2, u.y));
#if ART == 1
	c = mix(hex(0xc9d63a), hex(0xf2f56a), smoothstep(0.8, -0.6, u.y));
#endif
	vec2 iu = u - blick - vec2(0.0, -0.02);
	iu.x *= AUGE_R.x / AUGE_R.y;
	float ri = length(iu);
	if (j[17].x > 0.5) {
		// Schwindel: Spiralaugen
		float w = atan(iu.y, iu.x);
		float sp = abs(fract(ri * 2.3 - w / TAU * seite + j[17].w) - 0.5);
		return vec4(mix(hex(0x2a2038), hex(0xffffff), clamp(smoothstep(0.12, 0.24, sp) + step(0.95, ri), 0.0, 1.0)), 0.35);
	}
#if ART == 0
	vec3 iris = mix(hex(0x5a2c0c), hex(0xc7772a), smoothstep(0.35, -0.5, iu.y));
	float gr = 0.60;
	float pu = 0.36;
#elif ART == 1
	vec3 iris = mix(hex(0x5f8f1c), hex(0xd8ea4a), smoothstep(0.45, -0.5, iu.y));
	float gr = 0.70;
	float pu = 0.40;
#elif ART == 2
	vec3 iris = mix(hex(0x2a1a14), hex(0x7a4a2c), smoothstep(0.30, -0.5, iu.y));
	float gr = 0.68;
	float pu = 0.44;
#elif ART == 4
	vec3 iris = mix(hex(0x4a1c5a), hex(0xb06ad0), smoothstep(0.35, -0.5, iu.y));
	float gr = 0.62;
	float pu = 0.38;
#elif ART == 5
	vec3 iris = mix(hex(0x1c4a34), hex(0x5cc88a), smoothstep(0.35, -0.5, iu.y));
	float gr = 0.64;
	float pu = 0.40;
#elif ART == 6
	vec3 iris = mix(hex(0x3a2010), hex(0xa8682c), smoothstep(0.35, -0.5, iu.y));
	float gr = 0.70;
	float pu = 0.46;
#elif ART == 7
	vec3 iris = mix(hex(0x1c3a8a), hex(0x6cc0ff), smoothstep(0.35, -0.5, iu.y));
	float gr = 0.62;
	float pu = 0.36;
#elif ART == 8
	vec3 iris = mix(hex(0xb05a0c), hex(0xffc83a), smoothstep(0.45, -0.5, iu.y));
	float gr = 0.62;
	float pu = 0.38;
#elif ART == 9
	vec3 iris = mix(hex(0x2c1a10), hex(0x8a5628), smoothstep(0.35, -0.5, iu.y));
	float gr = 0.68;
	float pu = 0.44;
#elif ART == 10
	vec3 iris = mix(hex(0x0c5a6a), hex(0x4ad0d8), smoothstep(0.35, -0.5, iu.y));
	float gr = 0.62;
	float pu = 0.38;
#else
	vec3 iris = mix(hex(0x12406a), hex(0x4aa8e0), smoothstep(0.35, -0.5, iu.y));
	float gr = 0.60;
	float pu = 0.36;
#endif
	c = mix(c, iris * 0.35, smoothstep(gr + 0.05, gr, ri));
	c = mix(c, iris, smoothstep(gr - 0.05, gr - 0.13, ri));
#if ART == 1
	float pr = length(iu * vec2(1.75, 1.0));
	c = mix(c, hex(0x0c0812), smoothstep(pu + 0.05, pu, pr));
#else
	c = mix(c, hex(0x0c0812), smoothstep(pu + 0.05, pu, ri));
#endif
	// Glanzlichter: immer gleich, wie Fensterlicht von oben links (Bild)
	float g1 = length((iu - vec2(-0.20 * licht_x, 0.26)) * vec2(1.0, 0.85));
	float g2 = length(iu - vec2(0.22 * licht_x, -0.24));
	c = mix(c, vec3(1.0), smoothstep(0.23, 0.18, g1));
	c = mix(c, vec3(1.0), smoothstep(0.12, 0.08, g2) * 0.80);
	c += iris * 0.75 * smoothstep(0.34, 0.05, length((iu - vec2(0.06, -0.34)) * vec2(0.75, 1.25))) * smoothstep(gr - 0.05, gr - 0.16, ri);
	c *= mix(0.62, 1.0, smoothstep(0.0, 0.42, oben - u.y));
	c = mix(c, hex(0x24141c), smoothstep(0.86, 0.97, length(u)) * smoothstep(-0.05, 0.35, u.y));
	return vec4(c, 0.55);
}

vec4 farbe(vec3 p, vec3 n, float m) {
	if (m == M_AUGE) {
		return auge(p);
	}
#if ART == 10
	if (m == M_NASE) {
		vec3 rq = im_kopf(p) - vec3(0.0, -0.105, 0.0);
		float loch = smoothstep(1.10, 0.85, length((vec2(abs(rq.x), rq.y) - vec2(0.068, 0.004)) / vec2(0.032, 0.052)));
		return vec4(mix(hex(0xff8fa8), hex(0x9a2f50), loch), 0.35 * (1.0 - loch));
	}
#elif ART == 9
	if (m == M_NASE) {
		return vec4(hex(0x2a1c22), 0.62);
	}
#endif
	if (m == M_NASE) {
		return vec4(ART == 0 ? hex(0x7a3020) : (ART == 1 ? hex(0x3a2440) : (ART >= 4 ? hex(0xf0708a) : hex(0x2a2024))), 0.62);
	}
	if (m == M_MUND) {
		return vec4(hex(0x6a1424), 0.1);
	}
	if (m == M_ZUNGE) {
		return vec4(hex(0xff7f96), 0.35);
	}
	if (m == M_TUCH) {
		vec3 k = im_koerper(p);
		// Baumwolle mit Tupfen
		float web = 0.96 + 0.04 * sin(k.x * 130.0) * sin(k.y * 130.0);
		vec2 tp = vec2(k.x + 0.5 * k.z * step(0.18, abs(k.x)), k.y) * 9.5;
		tp.x += 0.5 * mod(floor(tp.y), 2.0);
		float tupfen = smoothstep(0.27, 0.20, length(fract(tp) - 0.5));
		return vec4(vec3(mix(0.56, 0.98, tupfen)) * web, 0.0);
	}
	if (m == M_BAMBUS) {
		return vec4(mix(hex(0x5fae3a), hex(0xb9e06a), fbm(p * 9.0)), 0.45);
	}
	if (m == M_BLATT) {
		return vec4(hex(0x3f9a3a), 0.35);
	}
#if ART >= 6
	if (m == M_ZAHN) {
		return vec4(hex(0xfff8e8), 0.45);
	}
	if (m == M_LAMPE) {
		return vec4(mix(hex(0xfff0a0), hex(0xffffff), smoothstep(0.55, 1.0, n.z)), 2.0);
	}
	vec4 ding = teilfarbe(p, n, m);
	if (ding.a >= 0.0) {
		return ding;
	}
#endif
	if (m == M_OHR) {
		return vec4(ART == 1 ? hex(0xc98ac0) : hex(0xf7b59a), 0.0);
	}
	vec3 k = im_koerper(p);
	vec3 q = im_kopf(p);
	float zum_kopf = ell(q, KOPF_R);
	bool am_kopf = zum_kopf < 0.20 && p.y > j[0].y + 0.22;   // Arme und Schwanz neben dem Kopf gehören zum Körper
	float hoehe = mix(k.y, q.y, smoothstep(0.30, 0.16, zum_kopf) * step(j[0].y + 0.22, p.y));
	float fleck = fbm(p * 5.0);
#if ART == 0
	vec3 fell = mix(hex(0xef9340), hex(0xffc272), smoothstep(-0.4, 0.5, hoehe));
	vec3 hell = hex(0xfff0cc);
	if (m == M_BRAUE) {
		return vec4(hex(0x8a3a10), 0.0);
	}
	if (m == M_MAEHNE) {
		float str = smoothstep(0.35, 0.75, length(q.xy - vec2(0.0, 0.03)));
		vec3 mc = mix(hex(0x8e3214), hex(0xd8622c), str);
		return vec4(mc * (0.82 + 0.42 * fleck), 0.0);
	}
	float bauch = smoothstep(0.30, 0.22, length((k - vec3(0.0, -0.06, 0.30)) * vec3(1.0, 0.85, 0.75)));
#elif ART == 1
	vec3 fell = mix(hex(0x2c2450), hex(0x51458c), smoothstep(-0.4, 0.6, hoehe));
	vec3 hell = hex(0x9587cc);
	if (m == M_BRAUE) {
		return vec4(hex(0x8d7fd0), 0.0);
	}
	float bauch = smoothstep(0.28, 0.20, length((k - vec3(0.0, -0.06, 0.28)) * vec3(1.0, 0.80, 0.75)));
	if (am_kopf) {
		// Stirnstreifen
		float st = smoothstep(0.030, 0.012, abs(abs(q.x) - 0.10)) * smoothstep(0.24, 0.32, q.y) * step(0.0, q.z);
		st = max(st, smoothstep(0.030, 0.012, abs(q.x)) * smoothstep(0.28, 0.36, q.y) * step(0.0, q.z));
		fell = mix(fell, hex(0x8d7fd0), st * 0.75);
	}
	if (length(p - j[12].xyz) < 0.17) {
		fell = hex(0x9587cc);
	}
#elif ART == 2
	vec3 fell = mix(hex(0xdcd9ea), hex(0xf6f5fb), smoothstep(-0.5, 0.3, hoehe));
	vec3 hell = hex(0xffffff);
	vec3 dunkel = mix(hex(0x24222e), hex(0x474458), smoothstep(-0.3, 0.6, n.y));
	if (m == M_BRAUE || m == M_GLIED) {
		return vec4(dunkel, 0.0);
	}
	float bauch = 0.0;
	if (am_kopf && q.z > 0.0) {
		vec2 e = vec2(abs(q.x), q.y) - AUGE_POS.xy - vec2(0.035, -0.035);
		e = mat2(vec2(0.86, 0.5), vec2(-0.5, 0.86)) * e;
		fell = mix(fell, dunkel, smoothstep(0.215, 0.180, length(e * vec2(1.25, 0.92))));
	}
#elif ART == 4
	vec3 fell = mix(hex(0xe2c6b4), hex(0xfbeadd), smoothstep(-0.4, 0.5, hoehe));
	vec3 hell = hex(0xffffff);
	if (m == M_BRAUE) {
		return vec4(hex(0xa87860), 0.0);
	}
	float bauch = smoothstep(0.31, 0.23, length((k - vec3(0.0, -0.05, 0.30)) * vec3(1.0, 0.80, 0.75)));
#elif ART == 5
	vec3 fell = mix(hex(0x8088ac), hex(0xb4bcd8), smoothstep(-0.4, 0.5, hoehe));
	vec3 hell = hex(0xf4f2fb);
	if (m == M_BRAUE) {
		return vec4(hex(0x4a5070), 0.0);
	}
	float bauch = smoothstep(0.31, 0.23, length((k - vec3(0.0, -0.05, 0.30)) * vec3(1.0, 0.80, 0.75)));
#elif ART == 6
	vec3 fell = mix(hex(0x5a3c30), hex(0x8a6450), smoothstep(-0.4, 0.5, hoehe));
	vec3 hell = hex(0xe8cdb0);
	if (m == M_BRAUE) {
		return vec4(hex(0x2e1a14), 0.0);
	}
	float bauch = smoothstep(0.31, 0.23, length((k - vec3(0.0, -0.05, 0.30)) * vec3(1.0, 0.80, 0.75)));
#elif ART == 7
	vec3 fell = mix(hex(0xc4d2f0), hex(0xf8faff), smoothstep(-0.5, 0.4, hoehe));
	vec3 hell = hex(0xc4dcfa);
	if (m == M_BRAUE) {
		return vec4(hex(0x8a94c0), 0.0);
	}
	float bauch = 0.0;
	if (am_kopf && q.z > 0.0) {
		float ge = length((q - vec3(0.0, -0.085, 0.0)).xy / vec2(0.415, 0.330));
		fell = mix(hex(0x9cc0f0), fell, smoothstep(0.86, 1.12, ge));
	}
#elif ART == 8
	vec3 fell = mix(hex(0x3f9a34), hex(0x8ede52), smoothstep(-0.4, 0.5, hoehe));
	vec3 hell = hex(0xe8f6b0);
	if (m == M_BRAUE) {
		return vec4(hex(0x24601e), 0.0);
	}
	float bauch = 0.0;
	fell = mix(fell, hex(0x3a8f30), smoothstep(0.60, 0.72, rausch(p * 6.5 + 3.0)) * 0.45);   // dunklere Tupfen
#elif ART == 9
	vec3 fell = mix(hex(0xb07c4e), hex(0xd8a470), smoothstep(-0.4, 0.5, hoehe));
	vec3 hell = hex(0xfff2dc);
	if (am_kopf) {
		// helles Gesicht, zu den Stacheln hin braun
		float ge = length((q - vec3(0.0, -0.10, 0.0)).xy / vec2(0.46, 0.40));
		fell = mix(hex(0xffe6c4), fell, max(smoothstep(0.86, 1.10, ge), step(q.z, 0.0)));
	}
	if (m == M_BRAUE) {
		return vec4(hex(0x5a3420), 0.0);
	}
	float bauch = 0.0;
#elif ART == 10
	vec3 fell = mix(hex(0xf58aa4), hex(0xffbccb), smoothstep(-0.4, 0.5, hoehe));
	vec3 hell = hex(0xffd0d8);
	if (m == M_BRAUE) {
		return vec4(hex(0xb04a6a), 0.0);
	}
	float bauch = 0.0;
#else
	vec3 fell = mix(hex(0xd8924c), hex(0xf4c07e), smoothstep(-0.4, 0.5, hoehe));
	vec3 hell = hex(0xfff6e4);
	if (m == M_BRAUE) {
		return vec4(hex(0x7a4420), 0.0);
	}
	if (m == M_GLIED) {
		return vec4(mix(hex(0x7a4322), hex(0xa8683a), fleck), 0.0);
	}
	float bauch = smoothstep(0.31, 0.23, length((k - vec3(0.0, -0.05, 0.30)) * vec3(1.0, 0.80, 0.75)));
	if (am_kopf && q.z > -0.1) {
		// weiße Blesse und brauner Fleck um ein Auge
		float bl = smoothstep(0.105, 0.06, abs(q.x) - 0.05 * smoothstep(0.5, 0.0, q.y)) * smoothstep(-0.2, 0.05, q.y + 0.2);
		vec2 e = vec2(q.x + AUGE_POS.x, q.y - AUGE_POS.y - 0.02);
		float fl = smoothstep(0.25, 0.20, length(e * vec2(1.0, 0.85)));
		fell = mix(fell, hex(0x9a5c30), fl);
		fell = mix(fell, hell, bl);
	}
	// weiße Pfoten und Schwanzspitze
	float pfote = min(min(length(p - j[4].xyz), length(p - j[5].xyz)) - 0.05, min(length(p - j[6].xyz - vec3(0.0, 0.0, 0.09)), length(p - j[7].xyz - vec3(0.0, 0.0, 0.09))) - 0.11);
	fell = mix(fell, hell, smoothstep(0.21, 0.17, pfote));
	fell = mix(fell, hell, smoothstep(0.17, 0.12, length(p - j[12].xyz)));
#endif
	if (m == M_HELL) {
		// Schnauze mit Lächeln
		float li = smoothstep(0.013, 0.005, abs(q.x)) * smoothstep(-0.215, -0.195, q.y) * step(q.y, -0.10);
		vec2 b = vec2(abs(q.x) - 0.075, q.y + 0.205);
		float bogen = smoothstep(0.013, 0.005, abs(length(b) - 0.075)) * step(b.y, 0.012);
#if ART == 8
		// breites Froschlächeln
		li = 0.0;
		bogen = smoothstep(0.015, 0.006, abs(q.y + 0.215 - 0.95 * q.x * q.x)) * smoothstep(0.40, 0.36, abs(q.x)) * step(0.0, q.z);
#elif ART == 6 || ART == 9
		li *= step(q.y, -0.16);
#elif ART == 10
		li = 0.0;
		b = vec2(abs(q.x) - 0.070, q.y + 0.270);
		bogen = smoothstep(0.013, 0.005, abs(length(b) - 0.070)) * step(b.y, 0.012);
#endif
		float zu = 1.0 - smoothstep(0.05, 0.3, j[13].y);
		vec3 c = mix(hell, hex(0x4a2020), max(li, bogen) * max(zu, li) * 0.85);
		return vec4(c, 0.0);
	}
	vec3 c = mix(fell, hell, bauch);
	if (am_kopf) {
		// rosa Bäckchen
		float ba = smoothstep(0.14, 0.02, length(vec2(abs(q.x) - 0.385, q.y + (ART == 2 ? 0.215 : 0.175)))) * step(0.0, q.z);
		c = mix(c, ART == 1 ? hex(0xd070b8) : hex(0xff8a86), ba * (ART == 2 ? 0.30 : 0.42));
	}
#if ART == 8
	return vec4(c * (0.94 + 0.12 * fleck), 0.42);      // feucht glänzende Haut
#endif
	return vec4(c * (0.90 + 0.20 * fleck), 0.0);
}

vec3 kaemmen(vec3 p, float m) {
#if ART == 0
	if (m == M_MAEHNE) {
		// Mähne fällt vom Gesicht weg nach außen und unten
		vec3 q = im_kopf(p);
		return dreh(j[3].xyz) * normalize(vec3(q.xy * 1.6, -0.5)) + vec3(0.0, -0.35, 0.0);
	}
#endif
	return vec3(0.0, -1.0, 0.0);
}

float maske(float m) {
	return m == M_TUCH ? 1.0 : 0.0;
}

#include "res://tools/studio/licht.gdshaderinc"
