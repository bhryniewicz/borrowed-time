// Odsłonięcie ramy bojowej kręgiem światła (BattleSkin, 24.12.2026): wewnątrz `radius` nowa rama, na brzegu zielona
// poświata z ditherem w kratce 2 px i jasna krawędź, na zewnątrz nic (widać dzisiejszą ramę pod spodem).
shader_type canvas_item;

uniform vec2 size_px = vec2(519.0, 812.0);
uniform vec2 center = vec2(259.0, 405.0);
uniform float radius = 9999.0;
uniform float band = 30.0;
uniform vec4 glow : source_color;
uniform vec4 core : source_color;

float bayer(vec2 c) {
	vec2 a = mod(c, 2.0);
	vec2 b = mod(floor(c / 2.0), 2.0);
	float fine = a.y < 0.5 ? (a.x < 0.5 ? 0.0 : 2.0) : (a.x < 0.5 ? 3.0 : 1.0);
	float wide = b.y < 0.5 ? (b.x < 0.5 ? 0.0 : 2.0) : (b.x < 0.5 ? 3.0 : 1.0);
	return (fine * 4.0 + wide + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = floor(UV * size_px / 2.0);
	float d = distance(cell * 2.0 + 1.0, center) - radius;
	vec4 col = d < 0.0 ? texture(TEXTURE, UV) : vec4(glow.rgb, 0.0);
	float lit = clamp(1.0 - abs(d) / band, 0.0, 1.0);
	float a = floor(lit * 4.0 + bayer(cell)) / 4.0 * 0.8;
	col.rgb = mix(col.rgb, glow.rgb, a);
	col.a = max(col.a, a);
	if (abs(d) < 3.5) {
		col = vec4(core.rgb, 1.0);
	}
	COLOR = col;
}
