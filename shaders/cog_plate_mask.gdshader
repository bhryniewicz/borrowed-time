// D269 (Grafik, Q-330): ikona węzła drzewka Maszyny przycięta do kształtu płytki – koło (płaski), sześciokąt
// (warunkowy), kwadrat (z wadą, NOTABLE, KEYSTONE). Maska liczona schodkami na siatce px rysunku płytki (te same wzory
// co `GearNode.inside()` – brzeg ikony leży równo z ramką rysowaną w skrypcie). Opcjonalnie monochrom w tokenach żelaza
// (zablokowany / planowany – jak `mono_locked`). Kolory podaje skrypt z `Pal`.
shader_type canvas_item;

uniform int shape = 0;        // 0 kwadrat, 1 koło, 2 sześciokąt
uniform float plate = 24.0;   // bok płytki (px rysunku)
uniform float off = 3.0;      // lewy górny róg ikony w płytce (px rysunku)
uniform float span = 18.0;    // bok ikony (px rysunku)
uniform float inset = 3.0;    // wcięcie wnętrza od brzegu płytki
uniform bool mono = false;
uniform vec4 col_dark : source_color;
uniform vec4 col_mid : source_color;
uniform vec4 col_light : source_color;

bool inside(vec2 p) {
	vec2 d = abs(p - vec2(plate * 0.5));
	float r = plate * 0.5 - inset;
	if (shape == 1) {
		return dot(d, d) <= r * r;
	} else if (shape == 2) {
		return d.y <= r && d.x <= r - d.y * 0.5;
	}
	return max(d.x, d.y) <= r;
}

void fragment() {
	vec2 p = floor(vec2(off) + UV * span) + vec2(0.5);
	vec4 c = texture(TEXTURE, UV);
	if (!inside(p)) {
		c.a = 0.0;
	}
	if (mono) {
		float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		vec3 g = l < 0.5 ? mix(col_dark.rgb, col_mid.rgb, l * 2.0) : mix(col_mid.rgb, col_light.rgb, l * 2.0 - 1.0);
		c.rgb = g;
	}
	COLOR = c;
}
