// Światło AKTYWNEJ zakładki prawego panelu v6 (PanelTabButton, 19.12.2026 – autor: „jak światła przywołania
// Maszyny, wszystkie w jednym kolorze”). Charakter promienia przywołania (summon_beam): światło pada z góry w łuk –
// miękka kolumna, smugi spływające w dół, ziarno pyłu, rozjarzenie u szpicu i plama na parapecie; lekki oddech.
// JEDEN kolor dla wszystkich zakładek, barwy bazowe tylko z tokenów (uniformy: mantle = `alarm`, deep = `scab`),
// bez rozbielania w `bone`. Addytywnie; kształt przycięty do ostrołuku łuku ramy (miękka krawędź samego światła).
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 mantle : source_color = vec4(0.937, 0.102, 0.102, 1.0);
uniform vec4 deep : source_color = vec4(0.431, 0.09, 0.098, 1.0);
uniform float t = 0.0;          // czas (s); stały przy „Ogranicz ruch”
uniform float power = 1.0;      // jasność (najechanie – mocniej)
uniform float breath = 0.12;    // amplituda oddechu (0 – bez)
uniform float breath_s = 2.4;   // okres oddechu (s)
uniform vec2 px_size = vec2(80.0, 160.0); // rozmiar prostokąta w px
uniform float axis_x = 40.0;    // oś ostrołuku (px)
uniform float half_w = 38.0;    // pół-szerokość światła łuku (px)
uniform float apex_y = 0.0;     // szpic (px od góry)
uniform float spring_y = 46.0;  // nasada (px od góry)
uniform float floor_y = 156.0;  // parapet (px od góry)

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

// pół-szerokość ostrołuku na wysokości y (dwa łuki koła o promieniu = szerokość, środki na przeciwnych nasadach)
float arch_half(float y) {
	if (y >= spring_y) return half_w;
	float rise = max(spring_y - apex_y, 1.0);
	float u = clamp((spring_y - y) / rise, 0.0, 1.0) * 0.8660254;
	float w = half_w * 2.0;
	return max(w * sqrt(1.0 - u * u) - half_w, 0.0);
}

void fragment() {
	vec2 p = UV * px_size;
	float dx = p.x - axis_x;
	float ax = abs(dx) / max(half_w, 1.0);           // 0 oś … 1 kamień
	float y = clamp((p.y - apex_y) / max(floor_y - apex_y, 1.0), 0.0, 1.0); // 0 szpic … 1 parapet
	// maska ostrołuku: miękko 3 px od kamienia, nic nad szpicem i pod parapetem
	float h = arch_half(p.y);
	float inside = smoothstep(0.0, 3.0, h - abs(dx)) * step(apex_y, p.y) * smoothstep(floor_y + 1.0, floor_y - 2.0, p.y);
	// kolumna z góry: miękki płaszcz, lekko faluje
	float wob = 1.0 + 0.06 * sin(t * 5.0 + y * 9.0) + 0.04 * sin(t * 8.0 - y * 17.0);
	float s = 0.62 * wob;
	float m = exp(-(ax * ax) / (2.0 * s * s * 0.35));
	float glow = exp(-(ax * ax) / (2.0 * s * s)) * 0.45;
	// smugi spływające w dół i ziarno pyłu
	float st1 = vnoise(vec2(dx / 7.0, p.y / 22.0 - t * 2.2));
	float st2 = vnoise(vec2(dx / 3.5 + 4.0, p.y / 10.0 - t * 3.6));
	float streak = smoothstep(0.25, 0.95, st1 * 0.65 + st2 * 0.45);
	vec2 g = vec2(p.x / 2.0, p.y / 2.0 - t * 10.0);
	float grain = step(0.985, hash(floor(g))) * (0.5 + 0.5 * sin(t * 6.0 + hash(floor(g) + 3.0) * 40.0));
	// światło gęstnieje u szpicu (wylot) i na parapecie (plama)
	float pool = 0.35 + 0.55 * y + 1.1 * exp(-(1.0 - y) * 9.0) + 0.6 * exp(-y * 10.0);
	vec3 col = mantle.rgb * m * (0.35 + 0.75 * streak) * pool + deep.rgb * glow * (0.7 + 0.5 * streak) * (0.6 + y);
	col += mantle.rgb * grain * m * 0.9;
	float b = 1.0 + breath * sin(t * 6.2831853 / max(breath_s, 0.01));
	col *= power * b * inside;
	float a = clamp(max(max(col.r, col.g), col.b), 0.0, 1.0);
	COLOR = vec4(col / max(a, 1e-4), a);
}
