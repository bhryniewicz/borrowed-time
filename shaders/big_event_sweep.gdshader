// Wzorzec „duże wydarzenie” (BigEventFx): przelot światła po licu napisu. Rysowana jest warstwa lica (atlas glifów
// `big_event_glyphs_*`); z tekstury bierzemy tylko alfę, kolor = modulate (Pal.BONE). Ukośny pas w lokalnych px
// węzła: środek `sweep_x`, półszerokość `sweep_w`, pochylenie `slope`, siła `k`. Mieszanie addytywne.
shader_type canvas_item;
render_mode blend_add;

uniform float sweep_x = -10000.0;
uniform float sweep_w = 60.0;
uniform float slope = 0.45;
uniform float k = 0.0;

varying vec2 lp;
varying vec4 tint;

void vertex() {
	lp = VERTEX;
	tint = COLOR;
}

void fragment() {
	float d = (lp.x - lp.y * slope) - sweep_x;
	float band = pow(clamp(1.0 - abs(d) / sweep_w, 0.0, 1.0), 1.5);
	COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * tint.a * band * k);
}
