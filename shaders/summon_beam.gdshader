// Przywołanie Maszyny – kolumna promienia (MachineSummonFx). Addytywnie: rdzeń (core) prawie biały, płaszcz w barwie
// rodzaju Maszyny (mantle), miękkie krawędzie, smugi szumu spływające w dół, ziarno pyłu, blask sufitu u góry.
// Barwy z uniformów (tokeny Pal). Prostokąt: od górnej krawędzi pola do posadzki (dół = punkt bazy Maszyny).
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 mantle : source_color = vec4(0.94, 0.1, 0.1, 1.0);
uniform vec4 deep : source_color = vec4(0.43, 0.09, 0.1, 1.0);
uniform vec4 core : source_color = vec4(0.95, 0.85, 0.85, 1.0);
uniform float t = 0.0;            // czas efektu (s)
uniform float width = 0.0;        // szerokość płaszcza (0..1 połowy prostokąta)
uniform float core_w = 0.0;       // szerokość rdzenia (0..1 połowy prostokąta)
uniform float power = 0.0;        // jasność całości
uniform float head = 1.0;         // dokąd sięga promień od góry (0..1 wysokości)
uniform float cut = 0.0;          // gaśnięcie od góry: nic powyżej `cut` (0..1)
uniform float ceiling = 0.0;      // blask sufitu u góry
uniform float body_top = 0.9;     // górna krawędź bryły Maszyny (UV y)
uniform float occl = 0.0;         // na materializację rdzeń i płaszcz gasną na bryle (widać sylwetkę)
uniform float aspect = 4.0;       // wysokość / szerokość prostokąta
uniform float px_w = 300.0;       // szerokość prostokąta w px (smugi, ziarno, czoło w px)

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

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = UV.y;
	float ax = abs(x);
	float px_h = aspect * px_w;
	// płaszcz: miękka kolumna bez płaskiego środka, lekko faluje (oddech światła)
	float wob = 1.0 + 0.07 * sin(t * 23.0 + y * 9.0) + 0.05 * sin(t * 41.0 - y * 17.0);
	float s = max(width * wob, 0.001);
	float m = exp(-(ax * ax) / (2.0 * s * s * 0.09));
	float glow = exp(-(ax * ax) / (2.0 * s * s * 0.5)) * 0.32;
	// smugi spływające w dół (szum rozciągnięty w pionie) i cienkie włókna światła
	float st1 = vnoise(vec2(x * 7.0 / max(s, 0.05), y * px_h / 70.0 - t * 9.0));
	float st2 = vnoise(vec2(x * 19.0 / max(s, 0.05) + 4.0, y * px_h / 30.0 - t * 15.0));
	float streak = smoothstep(0.25, 0.95, st1 * 0.65 + st2 * 0.45);
	float fil_n = vnoise(vec2(x * 3.0, y * px_h / 200.0 - t * 2.0));
	float fil = pow(abs(sin((x / max(s, 0.05)) * 9.0 + fil_n * 6.0)), 28.0) * m;
	// ziarno pyłu (wolumetryczne, migocące)
	vec2 g = vec2(UV.x * px_w / 3.0, y * px_h / 3.0 - t * 45.0);
	float grain = step(0.992, hash(floor(g))) * (0.5 + 0.5 * sin(t * 30.0 + hash(floor(g) + 3.0) * 40.0));
	float c = exp(-(ax * ax) / (2.0 * max(core_w * core_w, 1e-6)));
	float c_wide = exp(-(ax * ax) / (2.0 * max(core_w * core_w * 6.0, 1e-6))) * 0.45;
	// światło gęstnieje przy posadzce i u wylotu z sufitu
	float pool = 1.0 + 0.8 * exp(-(1.0 - y) * px_h / 90.0) + 0.3 * exp(-y * px_h / 120.0);
	vec3 col = mantle.rgb * m * (0.25 + 1.05 * streak) * pool + deep.rgb * glow * (0.5 + 0.6 * streak);
	col += mix(mantle.rgb, core.rgb, 0.6) * fil * 0.8;
	col += core.rgb * (c * (1.2 + 0.3 * streak) + c_wide) * pool;
	col += mix(mantle.rgb, core.rgb, 0.6) * grain * smoothstep(s * 1.2, 0.0, ax) * 1.2;
	// czoło promienia (jasna kropla na końcu w trakcie uderzenia) i maski pionowe
	float tip = exp(-pow((y - head) * px_h / 30.0, 2.0)) * step(head, 0.999) * exp(-ax * ax * 120.0);
	float vis = smoothstep(head + 0.004, head - 0.01, y);
	vis *= smoothstep(cut - 0.02, cut + 0.06, y);
	vis *= smoothstep(1.0, 0.985, y);
	// góra: rozjarzenie sufitu
	float ceil_g = exp(-(x * x) * 2.5 - y * px_h / 60.0) * ceiling;
	float below = smoothstep(body_top - 0.01, body_top + 0.05, y) * occl;
	col *= 1.0 - below * 0.8;
	col = col * vis + core.rgb * tip * 1.6 + mix(deep.rgb, mantle.rgb, 0.6) * ceil_g;
	col *= power * smoothstep(1.0, 0.55, ax);
	float a = clamp(max(max(col.r, col.g), col.b), 0.0, 1.0);
	COLOR = vec4(col / max(a, 1e-4), a);
}
