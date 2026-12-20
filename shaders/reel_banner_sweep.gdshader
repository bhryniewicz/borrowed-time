// Komunikat „OSTATECZNA PRÓBA” v6: przelot światła po licu napisu. Rysowana jest maska lica (`title_face_*`, biała)
// z modulate = kolor światła (Pal.BONE); shader zostawia tylko ukośny pas w lokalnych px węzła: środek `sweep_x`,
// półszerokość `sweep_w`, pochylenie `slope`, siła `k`. Mieszanie addytywne.
shader_type canvas_item;
render_mode blend_add;

uniform float sweep_x = -10000.0;
uniform float sweep_w = 60.0;
uniform float slope = 0.45;
uniform float k = 0.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float d = (lp.x - lp.y * slope) - sweep_x;
	float band = pow(clamp(1.0 - abs(d) / sweep_w, 0.0, 1.0), 1.5);
	COLOR = vec4(COLOR.rgb, COLOR.a * band * k);
}
