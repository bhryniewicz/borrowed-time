// Umiejętność automatu bojowego na całej sali (27.12.2026, scripts/ui/skill_screen_fx.gd). Jeden shader dla wszystkich:
// `layer` 0 = posadzka (pod pułapkami), 1 = zasłona nad salą, 2 = odblask na prawym panelu. Klocki o sile 0…1: chmura
// przy krawędziach, smuga światła, fala uderzenia, żyły w posadzce, strugi deszczu, poświata pod pułapkami,
// skupienie na celu. Malarskość z szumu wykrzywionego szumem – bez ostrych krawędzi i pikseli.
// Krycie w środku sali nie przekracza `cap`; przy pułapkach i stworach (`calm_at`) zasłona rzednie.
// Wyjście: premul_alpha – ciemne zakrywa, światło tylko się dodaje.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

const int N = 16;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform int layer = 0;
uniform vec2 field = vec2(1401.0, 1080.0); // px pola gry
uniform vec2 rect_at = vec2(0.0); // lewy górny róg prostokąta w układzie pola
uniform vec2 rect_px = vec2(1401.0, 1080.0);
uniform float t = 0.0;
uniform float level = 0.0; // siła całości 0…1
uniform float flash = 0.0; // błysk uderzenia 0…1
uniform vec4 c_dark : source_color;
uniform vec4 c_main : source_color;
uniform vec4 c_light : source_color;
uniform float cap = 0.35;
uniform float edge = 0.0;
uniform float edge_px = 220.0;
uniform vec4 edge_side = vec4(1.0); // lewa, góra, prawa, dół
uniform float edge_lit = 0.5; // ile światła w chmurze
uniform float noise_px = 420.0;
uniform vec2 flow = vec2(0.02, -0.01);
uniform float floor_y = 400.0; // odtąd w dół leży posadzka
uniform float sweep = 0.0;
uniform float sweep_x = 0.0;
uniform float sweep_w = 160.0;
uniform float ring = 0.0;
uniform vec2 ring_at = vec2(700.0, 440.0);
uniform float ring_r = 0.0;
uniform float ring_w = 60.0;
uniform float veins = 0.0;
uniform float rain = 0.0;
uniform float rain_tilt = 0.12;
uniform float focus = 0.0;
uniform vec2 focus_at = vec2(700.0, 380.0);
uniform float focus_r = 260.0;
uniform float glint = 0.0;
uniform vec4 halos[N]; // x, y, promień, siła
uniform vec4 calm_at[N]; // x, y, promień, siła

float n1(vec2 p) {
	return texture(noise, p).r;
}

// szum wykrzywiony szumem: kłęby jak rozprowadzone pędzlem
float paint(vec2 p) {
	vec2 w = vec2(n1(p * 0.45 + vec2(t * 0.013, 0.31)), n1(p * 0.45 + vec2(0.67, -t * 0.011))) - 0.5;
	p += w * 0.42 + flow * t;
	return n1(p) * 0.68 + n1(p * 2.3 + w * 0.5) * 0.32;
}

// strugi: jedna warstwa kolumn o szerokości `w` i długości `len` (px)
float streaks(vec2 p, float w, float len, float speed, float seed) {
	p.x += p.y * rain_tilt;
	float col = floor(p.x / w);
	float h = n1(vec2(col * 0.137 + seed, seed * 0.71));
	float h2 = n1(vec2(seed * 0.33, col * 0.219 + seed));
	float y = fract(p.y / len - t * speed * (0.8 + h * 0.6) + h2 * 7.0 + h * 3.0);
	float x = abs(fract(p.x / w) - 0.5 - (h - 0.5) * 0.4) * w;
	float body = smoothstep(0.35, 0.95, y) * smoothstep(1.0, 0.97, y); // kropla z ogonem ku górze
	return body * smoothstep(1.6 + 2.4 * h2, 0.0, x) * smoothstep(0.36, 0.52, h);
}

void fragment() {
	vec2 p = UV * rect_px + rect_at;
	vec2 q = p / noise_px;
	vec3 dark = c_dark.rgb;
	float a = 0.0;
	vec3 glow = vec3(0.0);

	if (layer == 2) { // panel: światło sali na lewej krawędzi obudowy
		float x = UV.x * rect_px.x;
		float soft = exp(-x / 130.0) * (0.55 + 0.45 * paint(q)) * smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.7, UV.y);
		COLOR = vec4(c_main.rgb * soft * glint * (level + flash), 0.0);
	} else {
		float cl = paint(q * vec2(0.5, 0.8));
		float lit = clamp((cl - paint(q * vec2(0.5, 0.8) + vec2(0.012, 0.03))) * 7.0 + 0.35, 0.0, 1.0); // światło z góry
		vec4 side = vec4(p.x, p.y, field.x - p.x, field.y - p.y) / max(edge_side, vec4(0.001));
		float d = min(min(side.x, side.y), min(side.z, side.w));
		float rim = 1.0 - smoothstep(-0.15, 1.25, d / edge_px + (cl - 0.5) * 1.5);
		float middle = smoothstep(edge_px * 0.35, edge_px * 1.15, d);

		if (layer == 1) {
			float calm = 0.0;
			for (int i = 0; i < N; i++) {
				if (calm_at[i].w > 0.0) {
					vec2 c = (p - calm_at[i].xy) / calm_at[i].z;
					calm = max(calm, calm_at[i].w * smoothstep(1.25, 0.45, length(c)));
				}
			}
			a = rim * edge;
			dark = mix(c_dark.rgb, c_main.rgb, lit * edge_lit);
			glow += c_main.rgb * rim * rim * edge_lit * 0.22;
			if (focus > 0.0) {
				vec2 f = (p - focus_at) / focus_r;
				a = max(a, focus * smoothstep(0.8, 3.2, length(f) + (cl - 0.5) * 0.9));
				calm *= 1.0 - focus * 0.5;
			}
			if (rain > 0.0) {
				float far = streaks(p * 1.35 + 91.0, 13.0, 460.0, 2.1, 0.13);
				float near = streaks(p, 24.0, 820.0, 1.9, 0.57);
				float drop = (far * 0.45 + near * 0.8) * rain * (1.0 - 0.6 * calm);
				a = max(a, rain * 0.16 * (0.6 + cl));
				dark = mix(dark, c_main.rgb, clamp(drop * 1.6, 0.0, 1.0));
				a = max(a, drop);
				glow += c_light.rgb * near * near * 0.22 * rain;
			}
			if (sweep > 0.0) {
				float s = (p.x - sweep_x + (p.y - floor_y) * 0.22 + (cl - 0.5) * 150.0) / sweep_w;
				glow += mix(c_main.rgb, c_light.rgb, 0.4) * exp(-s * s) * sweep * 0.2 * (1.0 - 0.5 * calm);
			}
			a *= 1.0 - calm * 0.65;
			a = min(a, mix(0.92, cap, middle));
			glow += c_light.rgb * flash * mix(0.75, 0.24, middle) * (0.65 + 0.7 * cl);
		} else {
			float down = smoothstep(floor_y - 40.0, floor_y + 70.0, p.y + (cl - 0.5) * 90.0);
			vec2 flat_q = q * vec2(1.0, 1.75);
			if (veins > 0.0) {
				float r = abs(n1(flat_q * 0.62 + (cl - 0.5) * 0.12) - 0.5);
				float line = exp(-r * 90.0) + exp(-r * 18.0) * 0.28;
				float run = 0.35 + 0.65 * smoothstep(0.45, 0.62, n1(q * 0.6 - vec2(-t * 0.16, t * 0.05)));
				glow += mix(c_main.rgb, c_light.rgb, exp(-r * 130.0) * 0.8) * line * run * veins * down;
			}
			if (ring > 0.0) {
				float r = length((p - ring_at) * vec2(1.0, 1.9)) + (cl - 0.5) * 130.0;
				float s = (r - ring_r) / ring_w;
				float wave = exp(-s * s) + 0.4 * exp(-pow((r - ring_r) / (ring_w * 3.4), 2.0)) * step(r, ring_r + ring_w);
				glow += mix(c_main.rgb, c_light.rgb, exp(-s * s * 3.0) * 0.7) * wave * ring * down;
			}
			if (sweep > 0.0) {
				float s = (p.x - sweep_x + (p.y - floor_y) * 0.22 + (cl - 0.5) * 150.0) / sweep_w;
				glow += mix(c_main.rgb, c_light.rgb, exp(-s * s * 4.0) * 0.6) * exp(-s * s) * sweep * mix(0.35, 1.0, down);
			}
			float h = 0.0;
			for (int i = 0; i < N; i++) {
				if (halos[i].w > 0.0) {
					vec2 c = (p - halos[i].xy) / halos[i].z * vec2(1.0, 2.0);
					h += halos[i].w * exp(-dot(c, c) * 1.8);
				}
			}
			glow += mix(c_main.rgb, c_light.rgb, 0.25) * min(h, 1.2) * (0.75 + 0.5 * cl);
			glow += c_main.rgb * flash * 0.5 * down * (0.6 + 0.8 * cl);
		}
		a *= level;
		COLOR = vec4(dark * a + glow * mix(level, 1.0, step(0.001, flash)), a);
	}
}
