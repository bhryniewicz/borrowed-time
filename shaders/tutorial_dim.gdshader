// Przyciemnienie ekranu z wycieciami na wskazane elementy (samouczek, 26.12.2026). Prostokaty w px ekranu, twarde
// krawedzie jak w reszcie UI.
shader_type canvas_item;

const int MAX_HOLES = 16;
uniform vec4 holes[MAX_HOLES]; // x, y, szerokosc, wysokosc
uniform int hole_count = 0;
uniform vec2 rect_size = vec2(1920.0, 1080.0);

void fragment() {
	vec2 p = UV * rect_size;
	for (int i = 0; i < hole_count; i++) {
		vec2 d = p - holes[i].xy;
		if (d.x >= 0.0 && d.y >= 0.0 && d.x <= holes[i].z && d.y <= holes[i].w) {
			discard;
		}
	}
}
