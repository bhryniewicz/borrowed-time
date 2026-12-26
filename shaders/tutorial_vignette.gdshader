// Miekkie przygaszenie ekranu (samouczek, 26.12.2026): elipsy swiatla wokol wskazanych elementow, bez krawedzi.
shader_type canvas_item;

const int MAX_SPOTS = 4;
uniform vec4 spots[MAX_SPOTS]; // srodek x, y, promien x, y (px ekranu)
uniform int spot_count = 0;
uniform float feather = 150.0; // px zanikania
uniform vec2 rect_size = vec2(1920.0, 1080.0);

void fragment() {
	vec2 p = UV * rect_size;
	float dark = 1.0;
	for (int i = 0; i < spot_count; i++) {
		vec2 r = max(spots[i].zw, vec2(1.0));
		float k = length((p - spots[i].xy) / r);
		float px = (k - 1.0) * min(r.x, r.y);
		dark = min(dark, smoothstep(0.0, feather, px));
	}
	COLOR.a *= dark;
}
