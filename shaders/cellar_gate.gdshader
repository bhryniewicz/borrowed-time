// Krata piwnicy (TransitionLayer, przejście zakładek panelu – 17.12.2026): żelazna krata z nitami i kolcami opada
// z góry na pole gry, za nią ciemność; po stuknięciu unosi się, a nowe pomieszczenie zapala się od środka jak od
// płomyka świecy (ciemność schodzi ditherem Bayera 4×4 w komórkach `cell` px, na czole żar `ember`).
// Wszystko w px pola gry (`rect_size`); kolory podaje skrypt z `Pal` – tu tylko proporcje. Bez gradientów: twarde
// pasy cieniowania prętów, dither zamiast przezroczystości (poza przyciemnieniem szczelin kraty).
shader_type canvas_item;

uniform vec2 rect_size = vec2(1507.0, 1080.0);
// Dolna krawędź kraty (czubki kolców) w px od góry pola; < 0 = krata schowana.
uniform float gate_y = -1.0;
// Wstrząs (px, całe piksele) – przesuwa kratę i jej krawędź.
uniform vec2 shake = vec2(0.0);
// Przyciemnienie szczelin kraty (0..1).
uniform float shade : hint_range(0.0, 1.0) = 0.8;
// Promień światła pod kratą (0 = ciemno, >= 1.3 = jasno); używany, gdy nie ma zrzutu.
uniform float light_r = 2.0;
uniform float band = 0.22;
uniform float cell = 4.0;
// Zrzut starego ekranu (pod kratą do stuknięcia).
uniform sampler2D old_tex : filter_linear;
uniform bool has_old = false;
uniform float old_alpha = 1.0;
uniform vec4 src_rect = vec4(0.0, 0.0, 1.0, 1.0);

uniform vec4 c_dark : source_color = vec4(0.05, 0.047, 0.06, 1.0);
uniform vec4 c_ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 c_iron : source_color = vec4(0.21, 0.2, 0.25, 1.0);
uniform vec4 c_iron_hi : source_color = vec4(0.29, 0.29, 0.35, 1.0);
uniform vec4 c_iron_lo : source_color = vec4(0.08, 0.075, 0.09, 1.0);
uniform vec4 c_rust : source_color = vec4(0.43, 0.09, 0.1, 1.0);
uniform vec4 c_rivet : source_color = vec4(0.85, 0.71, 0.71, 1.0);
uniform vec4 c_ember : source_color = vec4(0.23, 0.08, 0.09, 1.0);
uniform vec4 c_warm : source_color = vec4(0.69, 0.55, 0.55, 1.0);

const float PITCH = 112.0;   // rozstaw prętów pionowych
const float BAR_W = 22.0;
const float RAIL_PITCH = 176.0;
const float RAIL_H = 18.0;
const float SPIKE = 30.0;

varying vec2 px;

void vertex() {
	px = UV * rect_size;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[idx]) + 0.5) / 16.0;
}

// Pręt: u = 0..w w poprzek (światło z lewej-góry), zwraca kolor metalu.
vec4 bar_color(float u, float w, vec2 cellp) {
	if (u < 2.0 || u > w - 2.0) return c_ink;
	vec4 col = c_iron;
	if (u < 6.0) col = c_iron_hi;
	else if (u > w - 7.0) col = c_iron_lo;
	// rdza: zacieki w komórkach 4 px
	float r = hash(floor(cellp / vec2(4.0, 12.0)));
	if (r > 0.9) col = c_rust;
	return col;
}

void fragment() {
	vec2 p = px;
	vec4 base = vec4(0.0);
	if (has_old) {
		vec2 uv = src_rect.xy + (p / rect_size) * src_rect.zw;
		base = vec4(texture(old_tex, uv).rgb, old_alpha);
	}
	vec2 g = p - shake;            // układ kraty
	float edge = gate_y;
	float above = edge - g.y;      // > 0: wewnątrz kraty
	if (above > 0.0) {
		// szczeliny: ciemność za kratą
		if (has_old) base = vec4(mix(base.rgb, c_dark.rgb, shade), 1.0);
		else base = vec4(c_dark.rgb, shade);
		// pręty pionowe (z kolcem na dole)
		float bx = mod(g.x + PITCH * 0.5, PITCH);
		float cx = BAR_W * 0.5;
		float w = BAR_W;
		if (above < SPIKE) {
			w = max(floor(BAR_W * above / SPIKE / 2.0) * 2.0, 2.0);
		}
		float u = bx - (cx - w * 0.5);
		bool on_bar = u >= 0.0 && u < w;
		// poprzeczki – liczone od dolnej krawędzi, pierwsza nad kolcami
		float ry = mod(above - SPIKE - 26.0, RAIL_PITCH);
		bool on_rail = above > SPIKE + 26.0 && ry < RAIL_H;
		if (on_rail) {
			vec4 rc = c_iron;
			if (ry < 2.0 || ry > RAIL_H - 2.0) rc = c_ink;
			else if (ry > RAIL_H - 7.0) rc = c_iron_hi;   // górna krawędź (y rośnie w dół – above maleje)
			else if (ry < 6.0) rc = c_iron_lo;
			if (hash(floor(vec2(g.x / 12.0, floor((above - SPIKE - 26.0) / RAIL_PITCH)))) > 0.88 && rc != c_ink) rc = c_rust;
			base = rc;
		}
		if (on_bar) {
			base = bar_color(u, w, g);
			// nity na skrzyżowaniach
			if (on_rail) {
				vec2 rv = vec2(u - w * 0.5, ry - RAIL_H * 0.5);
				if (abs(rv.x) < 5.0 && abs(rv.y) < 5.0) {
					base = c_rivet;
					if (rv.x > 1.0 || rv.y < -1.0) base = c_warm;
					if (abs(rv.x) >= 4.0 || abs(rv.y) >= 4.0) base = c_ink;
				} else if (abs(rv.x) < 7.0 && abs(rv.y) < 7.0) {
					base = c_ink;
				}
			}
		}
	} else if (!has_old && light_r < 1.3) {
		// pod kratą: pomieszczenie zapala się od środka (dither)
		vec2 c = rect_size * 0.5;
		vec2 d = (floor(p / cell) * cell + cell * 0.5 - c) / c;
		float dist = length(d) * 0.7071;
		float v = (dist - light_r) / band;
		float t = bayer4(floor(p / cell));
		if (v > t) base = c_dark;
		else if (v > t - 0.55 && v > -0.4) base = c_ember;
	}
	COLOR = base;
}
