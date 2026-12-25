shader_type canvas_item;
// Gegner aus dem Studio: Stellen aus dem Glut-Bogen (Flammen, Blitze, Stachelspitzen) leuchten über 1.0 hinaus.

uniform sampler2D glut : filter_linear_mipmap, hint_default_black;
uniform float staerke = 1.4;         // so hell glüht der Glut-Bogen
uniform float grund = 0.0;           // ganze Figur leuchtet (Qualle)
uniform float nur_rosa = 0.0;        // 1 = nur rote und rosa Stellen (Stachelspitzen)
uniform float tempo = 5.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = texture(glut, UV).r;
	g *= mix(1.0, smoothstep(0.15, 0.55, c.r - c.g), nur_rosa);
	float puls = 0.78 + 0.22 * sin(TIME * tempo);
	float bunt = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	c.rgb *= 1.0 + g * staerke * puls + grund * puls * (0.3 + bunt);
	COLOR = c;
}
