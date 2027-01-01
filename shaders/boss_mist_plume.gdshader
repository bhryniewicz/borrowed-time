// Siarkowy dym wokół bossa w macie (1.01.2027): cztery smugi z zachodzących na siebie kłębów – u dołu grube, wyżej coraz
// mniejsze, na końcu odrywają się pojedyncze – i niski wał dymu przy posadzce. Jeden kontur wokół całości, trzy płaskie
// tony, bez szumu i rastra. Pola i ruch jak w boss_mist.gdshader; włącza go pole `shader` w sekcji `mist` bossa.
// c_shade = kontur, c_body = środek, c_light = światło, cień liczony z nich. `grain`, `steps`, `shade_fill`, `trail` bez skutku.
shader_type canvas_item;

const int PLUMES = 4;
const int LINKS = 8;
const int BANK = 5; // kłęby wału na stronę

uniform vec4 c_shade : source_color;
uniform vec4 c_body : source_color;
uniform vec4 c_light : source_color;
uniform vec2 size_px = vec2(400.0);
uniform vec2 feet = vec2(200.0, 380.0);
uniform vec2 reach = vec2(200.0, 300.0);
uniform vec2 lag = vec2(0.0);
uniform float t = 0.0;
uniform float alpha : hint_range(0.0, 1.0) = 0.4;
uniform float density : hint_range(0.0, 1.0) = 0.5;
uniform float base = 1.0;
uniform float rise = 14.0;
uniform float spin = 0.25;
uniform float tint : hint_range(0.0, 1.0) = 0.5;
uniform float line_px = 3.0;
uniform float thick : hint_range(0.0, 1.0) = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform bool front = false;

float h1(float k) {
	return fract(sin(k * 12.9898) * 43758.5453);
}

float ball(vec2 p, vec2 c, float r) {
	return r < line_px ? 1e4 : length(p - c) - r;
}

// Odległość od brzegu dymu: ujemna w środku.
float cloud(vec2 p) {
	float d = 1e4;
	float h = clamp(-p.y / reach.y, 0.0, 1.0);
	p -= lag * mix(0.15, 1.0, h);
	p.x /= 1.0 + gone * 0.3;
	float fat = reach.x * (0.7 + 0.3 * density + 0.25 * thick) * (1.0 - gone);
	for (int i = 0; i < BANK * 2; i++) { // wał przy posadzce, po obu stronach szaty
		float k = float(i) + (front ? 40.0 : 0.0);
		float side = i < BANK ? -1.0 : 1.0;
		float u = (float(i % BANK) + 0.5 * h1(k)) / float(BANK);
		float breath = 0.85 + 0.15 * sin(t * (0.9 + 0.6 * h1(k + 5.0)) + k * 2.4);
		float x = side * reach.x * (front ? 0.36 + 0.22 * u : 0.16 + 0.54 * u) + sin(t * spin * 3.0 + k) * 6.0;
		float r = fat * base * (front ? 0.085 : 0.12) * (1.0 - 0.55 * u) * (0.8 + 0.4 * h1(k + 2.0)) * breath;
		d = min(d, ball(p, vec2(x, (front ? 0.012 : -0.01) * reach.y - r * 0.55), r));
	}
	if (front) {
		return d;
	}
	for (int j = 0; j < PLUMES; j++) {
		float s = float(j);
		float side = j % 2 == 0 ? -1.0 : 1.0;
		float from = side * (j < 2 ? 0.52 : 0.2) * reach.x;
		float tall = reach.y * (j < 2 ? 0.66 : 0.98) * (0.94 + 0.12 * h1(s + 9.0));
		float flow = t * rise / tall * float(LINKS) * (0.85 + 0.3 * h1(s + 4.0)) + h1(s) * float(LINKS);
		float step_u = fract(flow);
		for (int i = 0; i <= LINKS; i++) {
			float u = (float(i) + step_u - 0.5) / float(LINKS);
			float id = floor(flow) - float(i); // kłąb pamięta kształt przez całą drogę w górę
			float n = h1(id * 1.7 + s * 23.0);
			float r = fat * 0.15 * (1.0 - 0.72 * smoothstep(0.1, 0.9, u)) * (0.85 + 0.35 * n);
			r *= smoothstep(-0.1, 0.12, u) * (1.0 - smoothstep(0.74, 0.96, u));
			vec2 c = vec2(from, -0.03 * reach.y - tall * u);
			c.x += side * reach.x * 0.11 * sin(u * 5.0 + t * spin * 2.0 + s) + (n - 0.5) * r * 0.9;
			d = min(d, ball(p, c, r));
			float turn = n * TAU; // mniejszy kłąb na boku większego
			d = min(d, ball(p, c + vec2(cos(turn), 0.6 * sin(turn)) * r * 0.85, r * 0.62));
		}
	}
	return d;
}

void fragment() {
	vec2 p = UV * size_px - feet;
	float d = cloud(p);
	if (d > line_px + 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec3 body = mix(c_shade.rgb, c_body.rgb, tint);
		vec3 col = body;
		float s = reach.x * 0.05;
		col = mix(col, mix(c_shade.rgb, body, 0.6), smoothstep(-0.8, 0.8, cloud(p + vec2(0.55, 1.0) * s)));
		col = mix(col, mix(body, c_light.rgb, tint), smoothstep(-0.8, 0.8, cloud(p - vec2(0.6, 1.0) * s * 0.7)));
		col = mix(col, c_shade.rgb, smoothstep(-0.8, 0.8, d));
		COLOR = vec4(col, (1.0 - smoothstep(line_px - 0.8, line_px + 0.8, d)) * alpha * COLOR.a);
	}
}
