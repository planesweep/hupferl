// Boden der Vulkanwelt: dunkle Basaltblöcke, in manchen Fugen glimmt es, oben eine erkaltete Kruste
// mit warmem Rand und losen Steinchen. Bereich welt.
shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://shaders/welt/boden.gdshaderinc"
#include "res://shaders/welt/boden_stein.gdshaderinc"

const float RA = 0.24;
const float RI = 0.18;
const float KISSEN = 13.0;

void vertex() {
	welt = VERTEX;
}

void fragment() {
	vec2 p = welt / T;
	float pxw = max(fwidth(welt.x), 0.05);
	vec3 k = kante(p, RA, RI);
	float sd = k.x * T;
	vec2 g = k.yz;
	ivec2 zc = ivec2(floor(p));
	int nb = (p.x - floor(p.x)) < 0.5 ? -1 : 1;
	vec4 ok0 = oberkante(zc);
	vec4 ok1 = oberkante(zc + ivec2(nb, 0));
	float dy = ok0.w > 0.5 ? welt.y - ok0.x : -999.0;
	vec3 warm = lin(farbe_oben_hell.rgb);
	vec4 erg = vec4(0.0);
	vec3 glut = vec3(0.0);

	// ---- Basalt
	if (sd < pxw) {
		float boden = clamp(0.5 - sd / pxw, 0.0, 1.0);
		vec4 gb = grob(p);
		float tiefe = max(-sd, (gb.g * 6.0 - 0.5) * T);
		vec2 schub = vec2(rausch(welt / 21.0), rausch(welt / 21.0 + 7.0)) - 0.5;
		vec4 b = brocken(welt + schub * 13.0, 50.0, 1.2, 9.0);
		vec3 a = mix(lin(farbe_erde.rgb) * 1.35, lin(farbe_erde_dunkel.rgb) * 1.05, b.w);
		// kühle und warme Blöcke gemischt
		a *= mix(vec3(0.90, 0.95, 1.16), vec3(1.16, 0.97, 0.90), fract(b.w * 7.3));
		a *= 0.70 + 0.38 * fbm3(welt / 13.0) + 0.24 * rausch(welt / 1.8);
		// Gasbläschen im Basalt
		vec2 zi = floor(welt / 8.0);
		vec4 h = hash42(zi + 91.0);
		if (h.w < 0.34) {
			vec2 d = welt - (zi + 0.25 + 0.5 * h.xy) * 8.0;
			float r = mix(0.8, 2.0, h.z);
			float loch = clamp((r - length(d)) / max(pxw, 0.7) + 0.5, 0.0, 1.0);
			a *= 1.0 - loch * 0.55;
			a *= 1.0 + 0.35 * clamp((r + 0.9 - length(d - vec2(0.3, 0.6))) / pxw, 0.0, 1.0) * (1.0 - loch);
		}
		float wulst = 1.0 - smoothstep(0.0, 11.0, b.z);
		vec3 n = normalize(vec3(b.xy * wulst * wulst * 1.1 + (vec2(rausch(welt / 6.0), rausch(welt / 6.0 + 31.0)) - 0.5) * 0.35, 1.0));
		float randnah = 1.0 - smoothstep(0.0, KISSEN, -sd);
		n = normalize(mix(n, kissen(g, randnah), randnah * 0.85));
		float ao = mix(0.30, 1.0, smoothstep(0.0, 4.5, b.z));
		// Schatten unter der Kruste
		if (dy > 0.0 && dy < 34.0) {
			ao *= mix(0.55, 1.0, smoothstep(14.0, 30.0, dy));
		}
		float innen = smoothstep(10.0, 150.0, tiefe);
		a *= mix(vec3(1.0), vec3(0.62, 0.52, 0.66), innen);
		vec3 c = beleuchte(a, n, ao);
		c += a * glanz(n, 12.0) * 0.5;
		// Seiten fangen das warme Licht der Welt ein
		c += warm * 0.13 * (1.0 - smoothstep(0.0, 3.5, -sd));
		// Glimmende Fugen: nur stellenweise, langsam atmend, in der Tiefe und nahe der Lava mehr
		float wo = smoothstep(0.56, 0.86, rausch(welt / 88.0 + 3.0) + gb.b * 0.22 + innen * 0.08);
		wo *= smoothstep(4.0, 17.0, -sd) * (dy > 0.0 ? smoothstep(20.0, 44.0, dy) : 1.0);
		if (wo > 0.0) {
			float fluss = 0.45 + 0.9 * rausch(vec2(welt.x / 24.0 - TIME * 0.12, welt.y / 24.0 + TIME * 0.35));
			float spalt = max(b.z + 1.6, 0.0) / mix(0.9, 1.35, wo);
			c *= 1.0 - 0.8 * exp(-spalt * spalt * 0.35) * min(wo * 2.0, 1.0);
			glut += vec3(1.65, 0.40, 0.05) * exp(-spalt * spalt * 0.35) * wo * fluss;
			glut += vec3(0.50, 0.065, 0.012) * exp(-spalt / 4.0) * wo * fluss * 0.8;
		}
		// Lavaschein
		c += (a * 2.6 + 0.045) * vec3(2.4, 0.72, 0.14) * gb.b * gb.b * (0.85 + 0.15 * sin(TIME * 1.7 + welt.x * 0.01)) * (0.55 + 0.45 * smoothstep(0.0, 5.0, b.z));
		erg = vec4(c * boden, boden);
		glut *= boden;
	}

	// ---- Kruste: erkaltete Lava mit runden Lappen, oben warm beschienen
	vec3 oben = lin(farbe_oben.rgb);
	if (dy >= -1.0 && dy < 32.0 && sd < pxw) {
		float ub = lappen(welt.x, 10.0, 2.0, 13.0, 19.0, 4.1) * an_wand(welt, zc, nb, ok0, ok1);
		float cov = clamp((ub - dy) / pxw + 0.5, 0.0, 1.0) * clamp(0.5 - sd / pxw, 0.0, 1.0);
		float t = clamp(dy / ub, 0.0, 1.0);
		vec3 a = mix(oben * 1.15, oben * 0.62, t);
		// Stricklava: gebogene Falten
		float falte = sin((dy + rausch(vec2(welt.x / 11.0, 2.0)) * 11.0) * 1.05 + rausch(welt / 5.0) * 1.6);
		a *= 0.86 + 0.14 * falte + 0.20 * (rausch(welt / 1.7) - 0.5);
		vec3 n = normalize(kissen(g, 1.0 + sd / 9.0) + vec3(0.0, falte * 0.18 + smoothstep(0.55, 1.0, t) * 0.8, 0.0));
		vec3 c = beleuchte(a, n, 1.0);
		c += warm * (0.75 * exp(-dy / 2.2) + 0.20 * exp(-dy / 8.0));
		erg = ueber(vec4(c * cov, cov), erg);
		glut *= 1.0 - cov;
		// Glut lugt unter den Lappen hervor
		float saum = dy - ub;
		if (saum > 0.0) {
			glut += vec3(1.3, 0.34, 0.05) * exp(-saum * saum * 0.35) * smoothstep(0.52, 0.8, rausch(vec2(welt.x / 37.0, 8.0))) * (0.7 + 0.3 * sin(TIME * 1.3 + welt.x * 0.05)) * (1.0 - cov) * smoothstep(2.0, 10.0, -sd);
		}
	}

	// ---- Steinchen auf der Kruste
	float dy1 = ok1.w > 0.5 ? welt.y - ok1.x : -999.0;
	if ((dy > -12.0 && dy < 9.0) || (dy1 > -12.0 && dy1 < 9.0)) {
		for (int lage = 0; lage < 2; lage++) {
			vec3 n;
			float fl = float(lage);
			vec4 bu = buckel(welt, zc.x, nb, ok0, ok1, 23.0 - fl * 6.0, 2.0 + fl, 10.5 - fl * 3.0, 0.82, 5.0 + fl * 9.0, pxw, n);
			if (bu.x > 0.0) {
				vec3 a = mix(oben, lin(farbe_erde.rgb) * 1.5, bu.y) * (0.72 + 0.3 * rausch(welt / 2.0) + fl * 0.16);
				vec3 c = beleuchte(a, n, smoothstep(-1.1, 0.1, bu.w));
				c += warm * pow(max(-n.y, 0.0), 2.5) * 0.60;
				erg = ueber(vec4(c * bu.x, bu.x), erg);
				glut *= 1.0 - bu.x;
			}
		}
	}

	// ---- Plattform
	if (brett_zelle(zc)) {
		erg = ueber(brett_stein(welt, zc, vec4(0.0), pxw), erg);
	}

	vec3 gerade = erg.rgb / max(erg.a, 1e-4);
	gerade = aus(stimmung_farbe(gerade) + glut / max(erg.a, 1e-4));
	COLOR = vec4(gerade * erg.a, erg.a);
}
