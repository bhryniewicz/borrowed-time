// Wielki bęben destylacji (Alembik, AlembicDistillDrum): ośmioboczny walec, w oknie widać jedną kamienną tabliczkę
// i skrawki sąsiednich. Punkt ekranu → punkt na ściance → komórka pixel-artowego pola `field` (100×70 komórek po 3 px;
// z lewej zwykła tabliczka, z prawej ta z X – art/v3/three/alembic_distill/gen_drum_field.py). Pole na wprost leży
// równo na siatce pikseli, w obrocie skraca się z perspektywą. Światło ścianek i cień ramy – skokami.
// Rodzaj pola (0 – X, dalej kryształy) podaje `kinds` – pas znaków jest dłuższy niż obwód bębna.
shader_type canvas_item;

uniform sampler2D field : filter_nearest, repeat_disable;
uniform sampler2D syms : filter_linear, repeat_disable;  // rząd znaków SYM × SYM px
uniform int sym_count = 1;
uniform float frac = 0.0;          // obrót między polami 0…1 (0 = pole na wprost)
uniform float smear = 0.0;         // droga w czasie migawki (pola)
uniform int kinds[16];              // [k + 8] = rodzaj pola k od przedniego
uniform float power = 1.0;         // światło wnętrza (0 = zgaszone)
uniform float focus = 0.0;         // przygaszenie pól innych niż przednie
uniform float ghost = 0.0;         // przygaszenie znaku przedniego pola (kamień stoi przed nim)
uniform float flash = 0.0;
uniform vec4 rim_color : source_color = vec4(0.4, 0.7, 0.4, 1.0);  // odblask zieleni na brzegach wnęki
uniform vec4 flash_color : source_color = vec4(1.0);

const float STEP = 0.7853981634;
const float D = 5.0;
const float UNIT = 253.4922;                     // px ekranu na jednostkę (apotema bębna): ścianka = 210 px
const vec2 VIEW = vec2(135.0, 165.0) / UNIT;     // pół okna
const vec2 CELLS = vec2(100.0, 70.0);            // komórki jednego pola
const float CELL = 3.0;                          // px ekranu
const float SYM = 144.0;                         // px ekranu
const float TONES = 8.0;                         // tyle stopni ma cień

vec3 stone(bool win, vec2 q) {
	vec2 t = q * UNIT / CELL + CELLS * 0.5;
	t = clamp(t, vec2(0.5), CELLS - 0.5) + vec2(win ? 0.0 : CELLS.x, 0.0);
	return textureLod(field, t / vec2(CELLS.x * 2.0, CELLS.y), 0.0).rgb;
}

vec4 symbol(int kind, vec2 q) {
	vec2 t = q * UNIT + SYM * 0.5;
	if (kind == 0 || t.x < 0.0 || t.y < 0.0 || t.x >= SYM || t.y >= SYM) {
		return vec4(0.0);
	}
	t.x = clamp(t.x, 0.5, SYM - 0.5) + SYM * float(kind);
	return textureLod(syms, t / vec2(SYM * float(sym_count), SYM), 0.0);
}

vec3 drum(vec2 v, float th) {
	float base = floor(th);
	float best = -1e9;
	float phi = 0.0;
	int m = 0;
	for (int j = -2; j <= 3; j++) {
		float a = (float(j) - (th - base)) * STEP;
		float den = v.y * sin(a) - D * cos(a);
		if (den < -1e-4) {
			float t = (1.0 - (D + 1.0) * cos(a)) / den;
			if (t > best) {
				best = t;
				phi = a;
				m = j;
			}
		}
	}
	vec3 P = vec3(v.x * best, v.y * best, D + 1.0 - D * best);
	vec2 q = vec2(P.x, P.z * sin(phi) - P.y * cos(phi));
	int kind = kinds[clamp(int(base) + m + 8, 0, 15)];
	float up = phi / STEP;  // światło z góry
	float lit = clamp(1.0 + 0.10 * up - 0.34 * up * up * (up < 0.0 ? 1.45 : 1.0), 0.2, 1.1);
	float mid = clamp(1.0 - abs(phi) / STEP * 1.6, 0.0, 1.0);
	float keep = 1.0 - ghost * mid;
	vec3 col = stone(kind > 0, q) * lit;
	col *= 1.0 - 0.6 * symbol(kind, q - vec2(6.0, 9.0) / UNIT).a * keep;
	vec4 sy = symbol(kind, q);
	col = mix(col, sy.rgb * lit, sy.a * mix(0.22, 1.0, keep));
	col *= mix(1.0, 0.4, focus * (1.0 - mid));
	col += flash_color.rgb * flash * mid * (0.30 + 1.2 * dot(col, vec3(0.3, 0.6, 0.1)));
	return col;
}

void fragment() {
	vec2 v = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0 * VIEW;
	int n = int(clamp(ceil(abs(smear) * 40.0), 1.0, 12.0));
	vec3 c = vec3(0.0);
	for (int i = 0; i < n; i++) {
		float o = n == 1 ? 0.0 : (float(i) + 0.5) / float(n) - 0.5;
		c += drum(v, frac + smear * o);
	}
	c /= float(n);
	// cień ramy: góra głębiej (światło z góry), dół i boki – na siatce komórek, skokami
	vec2 s = (floor(v * UNIT / CELL) + 0.5) * CELL;
	float e = smoothstep(162.0, 108.0, s.y) * mix(0.6, 1.0, smoothstep(-162.0, -132.0, s.y))
		* mix(0.6, 1.0, smoothstep(135.0, 114.0, abs(s.x)));
	e = floor(e * TONES + 0.5) / TONES;
	c = c * mix(0.14, 1.0, e) + c * rim_color.rgb * 0.7 * (1.0 - e);
	COLOR = vec4(c * power, 1.0);
}
