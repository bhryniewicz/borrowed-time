// Wrota (SceneTransition3D, „gate”): klatka z taśmy three.js (RGBA premultiplied, siatka `cols` kolumn) na wierzchu
// żywego ekranu – alfa taśmy jest maską przejścia. Zamknięte wrota = osobny, ostry obraz 1920×1080 (`shut`).
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform sampler2D sheet : filter_linear, repeat_disable;
uniform sampler2D shut : filter_linear, repeat_disable;
uniform vec2 grid = vec2(4.0, 8.0);
uniform vec2 frame_px = vec2(960.0, 540.0);
// Klatka (z ułamkiem – sąsiednie klatki przenikają się) i ostatnia klatka fazy.
uniform float frame = 0.0;
uniform float last_frame = 0.0;
uniform bool is_shut = false;
// Część klatki 16:9 widoczna w oknie (<= 1 na osi przyciętej).
uniform vec2 cover = vec2(1.0);
// Wstrząs (ułamek ekranu) i rozbłysk po zatrzaśnięciu.
uniform vec2 shake = vec2(0.0);
uniform float gain = 1.0;

vec4 cell(vec2 p, float f) {
	vec2 q = clamp(p, 0.5 / frame_px, 1.0 - 0.5 / frame_px);
	return texture(sheet, (vec2(mod(f, grid.x), floor(f / grid.x)) + q) / grid);
}

void fragment() {
	vec2 p = (UV - 0.5) * cover + 0.5 - shake;
	vec4 c;
	if (is_shut) {
		c = vec4(texture(shut, clamp(p, 0.0, 1.0)).rgb, 1.0);
	} else {
		float f = floor(frame);
		c = mix(cell(p, f), cell(p, min(f + 1.0, last_frame)), frame - f);
	}
	COLOR = vec4(c.rgb * gain, c.a);
}
