// Biała poświata wolnego gniazda (scripts/ui/nests/): kałuża światła na obręczy i niska zasłona światła nad nią.
// Prostokąt węzła `rect_px`, środek gniazda `center_px`, obręcz to elipsa `ring_px`. Dodawane do tła (blend_add).
// `power` – siła (oddech liczy kod), `hot` – gniazdo wskazane: mocniej i wyżej. Barwa z Pal.
shader_type canvas_item;
render_mode blend_add;

uniform vec2 rect_px = vec2(300.0, 230.0);
uniform vec2 center_px = vec2(150.0, 150.0);
uniform vec2 ring_px = vec2(74.0, 33.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 0.0;
uniform float hot = 0.0;
uniform float t = 0.0;  // stoi przy „Ogranicz ruch”

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

float wave(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 p = UV * rect_px - center_px;
	float e = length(p / ring_px);
	float rim = exp(-pow((e - 1.0) * 5.5, 2.0));
	float pool = exp(-max(e - 0.55, 0.0) * 2.6) * 0.42;
	// zasłona: światło wstaje z obręczy, przy brzegach gęstsze, ku górze gaśnie
	float u = p.x / ring_px.x;
	float inside = smoothstep(1.04, 0.9, abs(u));
	float foot = ring_px.y * sqrt(max(1.0 - u * u, 0.0));
	float h = (foot - p.y) / mix(74.0, 128.0, hot);
	float veil = inside * smoothstep(0.0, 0.1, h) * pow(clamp(1.0 - h, 0.0, 1.0), 2.0);
	veil *= 0.34 + 0.5 * u * u + 0.3 * (wave(u * 7.0 + t * 0.35 + 40.0) - 0.5);
	float a = rim * mix(0.5, 0.95, hot) + pool * mix(0.75, 1.3, hot) + veil * mix(0.5, 0.85, hot);
	vec2 edge = min(UV, 1.0 - UV) * rect_px;  // nic nie urywa się na krawędzi prostokąta
	a *= smoothstep(0.0, 18.0, min(edge.x, edge.y));
	COLOR = vec4(tint.rgb, clamp(a * power, 0.0, 1.0));
}
