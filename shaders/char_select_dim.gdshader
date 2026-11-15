// Wybór postaci v6 (14.11.2026): przyciemnienie tła ilustracji – element ilustracji, nie chrome UI.
// Winieta: elipsa 42%×62% ze środkiem (33%, 56%), przezroczysta do 35% promienia, krycie 0,6 na brzegu;
// pod nią pionowy gradient: góra 0,35 → 0 na 18% wysokości, 0 do 78%, dół 0,7. Kolor = Pal.INK (uniform).
shader_type canvas_item;

uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 center = vec2(0.33, 0.56);
uniform vec2 radii = vec2(0.42, 0.62);
uniform float vignette_start = 0.35;
uniform float vignette_alpha = 0.6;
uniform float top_alpha = 0.35;
uniform float top_end = 0.18;
uniform float bottom_start = 0.78;
uniform float bottom_alpha = 0.7;

void fragment() {
	float r = length((UV - center) / radii);
	float a1 = vignette_alpha * clamp((r - vignette_start) / (1.0 - vignette_start), 0.0, 1.0);
	float y = UV.y;
	float a2 = 0.0;
	if (y < top_end) {
		a2 = top_alpha * (1.0 - y / top_end);
	} else if (y > bottom_start) {
		a2 = bottom_alpha * (y - bottom_start) / (1.0 - bottom_start);
	}
	COLOR = vec4(ink.rgb, a1 + a2 * (1.0 - a1));
}
