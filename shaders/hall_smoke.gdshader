// Zielony dym na posadzce (Czyszczenie ogólne, 26.12.2026): kłęby z przewijanego szumu w grubym pikselu, światło
// z lewej-góry, krycie w progach. Rozlewa się od krawędzi prostokąta (`front`), rzednie rozrywając się na strzępy
// (`thin`). Barwy z uniformów (tokeny Pal). `veil` – cienki pas przy stopach stworów zamiast całej posadzki.
shader_type canvas_item;

uniform vec4 c_dark : source_color;
uniform vec4 c_mid : source_color;
uniform vec4 c_light : source_color;
uniform vec2 size_px = vec2(1548.0, 780.0);
uniform float cell = 3.0;
uniform float t = 0.0;
uniform float front = 0.0; // 0 – nic, 1 – cała posadzka
uniform float thin = 0.0; // 0 – gęsty, 1 – rozwiany
uniform float alpha = 0.6;
uniform float puff = 190.0; // px jednego kłębu
uniform float horizon = 90.0; // px miękkiego brzegu u góry
uniform bool veil = false;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// okrągłe garby wokół punktów, które krążą – jedna warstwa kłębów
float puffs(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float h = hash(i + g);
			vec2 c = g + 0.5 + 0.34 * vec2(sin(t * (0.7 + h) + h * 40.0), cos(t * (0.6 + h) + h * 71.0));
			vec2 d = f - c;
			best = max(best, 1.0 - dot(d, d) * (1.0 + 0.7 * h));
		}
	}
	return max(best, 0.0);
}

float billow(vec2 p) {
	return puffs(p) * 0.56 + puffs(p * 2.1 + vec2(3.1, 1.7 + t * 0.12)) * 0.28 + puffs(p * 4.3 + vec2(t * 0.1, 8.2)) * 0.16;
}

void fragment() {
	vec2 px = (floor(UV * size_px / cell) + 0.5) * cell;
	vec2 p = px / puff * vec2(1.0, 1.7); // posadzka w skrócie: kłęby szersze niż wyższe
	vec2 warp = vec2(vnoise(p * 0.8 + vec2(t * 0.16, 3.1)), vnoise(p * 0.8 + vec2(7.7, -t * 0.13))) - 0.5;
	p += warp * 0.7 + vec2(t * 0.12, -t * 0.07);
	float n = billow(p);
	float lit = n - billow(p + vec2(-0.1, -0.15));

	float edge = vnoise(px / puff * 1.3 + vec2(t * 0.2, 5.0));
	float side = min(px.x, size_px.x - px.x) / (size_px.x * 0.5);
	float low = (size_px.y - px.y) / size_px.y;
	float far = veil ? side : min(side, low);
	float reach = smoothstep(0.0, 0.22, front * 1.6 - far - edge * 0.38);
	float top = smoothstep(horizon * edge * 0.7, horizon * (0.6 + edge), px.y);
	if (veil) {
		top *= smoothstep(0.0, 0.45, 1.0 - UV.y);
	}
	float body = smoothstep(0.42, 0.78, n) * reach * top;
	body -= thin * (0.35 + 0.65 * (1.0 - n)) * 1.2;
	float steps = floor(clamp(body, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
	vec3 col = c_dark.rgb;
	float shade = lit * 1.6 + (n - 0.75) * 0.9;
	if (shade > -0.02) {
		col = c_mid.rgb;
	}
	if (shade > 0.09) {
		col = mix(c_mid.rgb, c_light.rgb, 0.4);
	}
	if (shade > 0.22) {
		col = mix(c_mid.rgb, c_light.rgb, 0.8);
	}
	COLOR = vec4(col, steps * alpha * COLOR.a);
}
