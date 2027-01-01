// Mgła ektoplazmy tuż nad posadzką (Czyszczenie ogólne; 27.12.2026 przemalowana na miękką, dawniej gruby piksel):
// kłęby z szumu wykrzywionego szumem, światło z góry, gęściej przy krawędziach sali niż w środku (`middle`).
// Rozlewa się od krawędzi prostokąta (`front`), rzednie rozrywając się na strzępy (`thin`). Barwy z uniformów (Pal).
// `veil` – ledwie widoczny pas przy stopach stworów zamiast całej posadzki.
// 1.01.2027: płaskie tony i kłęby bez ziarna (mat).
shader_type canvas_item;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 c_dark : source_color;
uniform vec4 c_mid : source_color;
uniform vec4 c_light : source_color;
uniform vec2 size_px = vec2(1401.0, 720.0);
uniform float t = 0.0;
uniform float front = 0.0; // 0 – nic, 1 – cała posadzka
uniform float thin = 0.0; // 0 – gęsta, 1 – rozwiana
uniform float alpha = 0.6;
uniform float puff = 520.0; // px jednego kafla szumu
uniform float horizon = 90.0; // px miękkiego brzegu u góry
uniform float middle = 0.6; // krycie w środku sali względem krawędzi
uniform bool veil = false;

// Płaskie stopnie z gładkim brzegiem (mat): `n` tonów zamiast przejścia.
float flat_steps(float v, float n) {
	float x = v * n;
	float w = max(fwidth(x), 0.002);
	return clamp((floor(x) + smoothstep(1.0 - w, 1.0, fract(x))) / n, 0.0, 1.0);
}

float n1(vec2 p) {
	return texture(noise, p).r;
}

float paint(vec2 p) {
	vec2 w = vec2(n1(p * 0.45 + vec2(t * 0.016, 0.31)), n1(p * 0.45 + vec2(0.67, -t * 0.013))) - 0.5;
	p += w * 0.2 + vec2(t * 0.022, -t * 0.012);
	return n1(p) * 0.94 + n1(p * 1.6 + w * 0.6) * 0.06; // duże, okrągłe kłęby bez drobnicy
}

void fragment() {
	vec2 px = UV * size_px;
	vec2 p = px / puff * vec2(1.0, 1.6); // posadzka w skrócie: kłęby szersze niż wyższe
	float n = paint(p);
	float lit = clamp((n - paint(p + vec2(0.02, 0.07))) * 2.2 + n * 0.9 - 0.05, 0.0, 1.0);
	float edge = n1(px / puff * 0.6 + vec2(t * 0.02, 0.4));
	float side = min(px.x, size_px.x - px.x) / (size_px.x * 0.5);
	float low = (size_px.y - px.y) / size_px.y;
	float far = veil ? side : min(side, low);
	float reach = smoothstep(0.0, 0.4, front * 1.9 - far - edge * 0.5);
	float top = smoothstep(horizon * edge * 0.6, horizon * (0.9 + edge), px.y);
	if (veil) {
		top *= smoothstep(0.0, 0.5, 1.0 - UV.y);
	}
	float body = smoothstep(0.12 + thin * 0.55, 0.78 + thin * 0.3, n) * reach * top * (1.0 - thin * thin);
	body *= mix(1.0, middle, smoothstep(0.05, 0.5, far));
	body = flat_steps(clamp(body * 1.25, 0.0, 1.0), 3.0);
	lit = flat_steps(lit, 3.0);
	vec3 col = mix(c_dark.rgb, mix(c_mid.rgb, c_light.rgb, lit * 0.45), lit);
	COLOR = vec4(col, clamp(body, 0.0, 1.0) * alpha * COLOR.a);
}
