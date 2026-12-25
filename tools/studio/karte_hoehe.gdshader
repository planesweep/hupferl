// Erster Durchgang: Höhe des Geländes (R) und Glut (G) über der Grundfläche
shader_type canvas_item;
render_mode blend_disabled, unshaded;
#include "res://tools/studio/karte.gdshaderinc"

uniform vec4 gipfel[24];    // x, z, Radius, Höhe (Höhe < 0: Vulkan)
uniform int gipfel_n = 0;

void fragment() {
	vec2 xz = GRUND0 + UV * GRUND;
	float w[7];
	welten(xz, w);
	float pd = weg_abstand(xz);
	float k = kueste(xz);
	// Berge stehen auf eigenem Land
	for (int i = 0; i < gipfel_n; i++) {
		k = max(k, gipfel[i].z * 1.12 + (rau(xz / 27.0 + 7.0) - 0.5) * 16.0 - length(xz - gipfel[i].xy));
	}
	float land = smoothstep(-9.0, 17.0, k);
	float frei = smoothstep(20.0, 58.0, pd) * smoothstep(2.0, 34.0, k);   // Hügel weder auf dem Weg noch an der Küste

	float relief = 0.0;
	float glut = 0.0;
	relief += w[0] * (rau(xz / 46.0) * 20.0 + rau(xz / 19.0) * 4.0);
	relief += w[1] * (rau(xz / 40.0 + 3.0) * 17.0 + rau(xz / 15.0) * 4.0);
	vec3 zc = zellen(xz / 25.0);
	relief += w[3] * (sqrt(max(0.0, 1.0 - zc.x * zc.x)) * 19.0 + rau(xz / 50.0) * 10.0 - 6.0);
	vec3 zv = zellen(xz / 21.0);
	relief += w[4] * (floor(zv.z * 4.0) * 6.0 * smoothstep(0.02, 0.10, zv.y) + rau(xz / 44.0) * 8.0);
	vec3 zd = zellen(xz / 31.0 + 4.0);
	relief += w[5] * (zd.z * 20.0 * smoothstep(0.0, 0.30, zd.y) + rau(xz / 38.0) * 12.0);
	relief += w[6] * (rau(xz / 40.0) * 7.0);
	float h = -13.0 + land * 27.0 + relief * frei * land;

	// Wasserwelt: flache Lagune mit Sandbank für den Weg
	float lagune = -7.0 + 14.0 * smoothstep(26.0, 13.0, pd + (rau(xz / 14.0) - 0.5) * 8.0) + smoothstep(0.60, 0.76, rau(xz / 30.0 + 60.0)) * 9.0 * smoothstep(26.0, 40.0, pd);
	h = mix(h, min(h, mix(-13.0, lagune, land)), smoothstep(0.25, 0.75, w[2]));

	// Berge und Vulkane
	for (int i = 0; i < gipfel_n; i++) {
		vec4 g = gipfel[i];
		vec2 d = xz - g.xy;
		float wi = atan(d.y, d.x);
		float r = length(d) * (1.0 + 0.10 * sin(wi * 5.0 + g.x) + 0.05 * sin(wi * 11.0 + g.y));
		float t = clamp(1.0 - r / g.z, 0.0, 1.0);
		if (t <= 0.0) continue;
		if (g.w > 0.0) {
			h = max(h, 6.0 + g.w * (t * t * (1.35 - 0.35 * t)) + (rau(xz / 9.0) - 0.5) * 5.0 * smoothstep(0.0, 0.3, t));
		} else {
			float kegel = 6.0 - g.w * pow(t, 1.45);
			float rand = -g.w * 0.66;
			float krater = smoothstep(0.80, 0.90, t);
			kegel = mix(min(kegel, rand + 6.0), rand - 9.0, krater);
			h = max(h, kegel * step(0.001, t));
			if (t > 0.0 && h <= kegel + 0.01) {
				// Lavaströme laufen in Rinnen herab
				float strom = smoothstep(0.80, 0.97, sin(wi * 3.0 + g.x + (rau(xz / 11.0) - 0.5) * 1.6)) * smoothstep(0.12, 0.35, t);
				glut = max(glut, max(krater, strom));
				h -= strom * 2.5 * (1.0 - krater);
			}
		}
	}
	COLOR = vec4(h + 20.0, glut, clamp(k, -60.0, 200.0) + 64.0, 1.0);
}
