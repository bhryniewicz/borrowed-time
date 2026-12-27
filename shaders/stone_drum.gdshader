// Wspólny bęben bonusu i Alembiku (StoneDrum): ośmioboczny walec z kamiennymi tabliczkami i dwiema żelaznymi obręczami.
// Kamień i żelazo liczone na siatce komórek 3 px – jeden kolor na komórkę; symbole w siatce `sym_px` razy drobniejszej
// (27.12.2026: dokładne ikony, piksel 1:1). Pole na wprost leży na tej
// siatce równo (jednostka = apotema bębna, ścianka = 54 komórki); w obrocie skraca się z perspektywą.
// `tiles` – trzy pola 90×54 (zwykłe, rzadkie, z X; art/v3/gen_stone_drum.py), `syms` – rząd symboli SYM × SYM komórek
// (po sym_px × sym_px pikseli).
// [k + 8] w `kinds` / `plates` = symbol (−1: brak) i tabliczka pola k od przedniego.
shader_type canvas_item;

uniform sampler2D tiles : filter_nearest, repeat_disable;
uniform sampler2D syms : filter_nearest, repeat_disable;
uniform int sym_px = 1;            // pikseli rysunku symbolu na komórkę
uniform int kinds[16];
uniform int plates[16];
uniform float frac = 0.0;          // obrót między polami 0…1 (0 = pole na wprost)
uniform float smear = 0.0;         // droga w czasie migawki (pola)
uniform float power = 1.0;         // światło wnętrza (0 = zgaszone)
uniform float focus = 0.0;         // przygaszenie pól innych niż przednie
uniform float ghost = 0.0;         // przygaszenie symbolu przedniego pola (Alembik: kamień stoi przed nim)
uniform float flash = 0.0;         // błysk przedniego pola
uniform float sweep = -2.0;        // odblask biegnący przez przednie pole (−1…1; poza = brak)
uniform vec4 flash_color : source_color = vec4(1.0);

const float STEP = 0.7853981634;
const float D = 3.2;                       // oko od przedniego pola
const vec2 VIEW = vec2(90.0, 100.0);       // okno (komórki)
const vec2 TILE = vec2(90.0, 54.0);
const float UNIT = 65.1838;                // komórek na jednostkę
const float SYM = 48.0;
const float MID_Y = -1.0;                  // środek tabliczki względem środka pola (pręt jest grubszy u dołu)
const float HOOP = 1.10;                   // promień obręczy
const vec2 HOOP_X = vec2(35.0, 40.0);      // i jej brzegi (komórki od osi)
const float STONE = 1.22;                  // tabliczki jaśniejsze od ramy
const float TONES = 7.0;                   // tyle stopni ma cień

float tone(float v) {
	return floor(v * TONES + 0.5) / TONES;
}

vec4 symbol(int kind, vec2 c) {
	float size = SYM * float(sym_px);
	vec2 t = floor((c + SYM * 0.5) * float(sym_px));
	if (kind < 0 || t.x < 0.0 || t.y < 0.0 || t.x >= size || t.y >= size) {
		return vec4(0.0);
	}
	return texelFetch(syms, ivec2(t) + ivec2(kind * int(size), 0), 0);
}

float shade(float up) {  // z góry: pola niżej w cieniu; `up` – kąt w polach
	return tone(clamp(1.0 + 0.06 * up - 0.34 * up * up * (up < 0.0 ? 1.6 : 1.0), 0.16, 1.1));
}

// Ścianka trafiona promieniem: położenie na niej (komórki od środka), kąt `phi` i numer pola `m` od floor(th).
vec2 face(vec2 v, float th, out float phi, out int m) {
	float base = floor(th);
	float best = -1e9;
	phi = 0.0;
	m = 0;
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
	return vec2(P.x, P.z * sin(phi) - P.y * cos(phi)) * UNIT;
}

// `v` – środek komórki 3 px, `fine` – środek piksela symbolu
vec3 drum(vec2 v, vec2 fine, float th) {
	float base = floor(th);
	// obręcz: walec szerszy od ścianek
	float qa = v.y * v.y + D * D;
	float qb = D * (D + 1.0);
	float disc = qb * qb - qa * ((D + 1.0) * (D + 1.0) - HOOP * HOOP);
	if (disc > 0.0) {
		float t = (qb - sqrt(disc)) / qa;
		float sx = v.x * t * UNIT;
		float x = abs(sx);
		if (x > HOOP_X.x && x < HOOP_X.y) {
			float up = asin(clamp(v.y * t / HOOP, -1.0, 1.0)) / STEP;
			float peg = abs(fract((up + th) * 3.0) - 0.5);  // kołki zapadki: 3 na pole
			vec3 c = texelFetch(tiles, ivec2(30, 51), 0).rgb * 1.12;           // ash-light
			c = x > HOOP_X.y - 1.0 || x < HOOP_X.x + 1.0 ? c * 0.42 : (sx * (x - 37.5) > 0.0 ? c * 0.72 : c);
			c = peg < 0.09 ? c * 1.35 : (peg < 0.19 ? c * 0.35 : c);
			return c * shade(up) * mix(1.0, 0.6, focus);
		}
	}
	float phi;
	int m;
	vec2 c = face(v, th, phi, m);
	if (abs(c.x) >= TILE.x * 0.5) {
		return vec3(0.0);
	}
	int k = clamp(int(base) + m + 8, 0, 15);
	float up = phi / STEP;
	float lit = shade(up);
	float front = clamp(1.0 - abs(up) * 1.6, 0.0, 1.0);
	float keep = 1.0 - ghost * front;
	vec2 t = clamp(floor(c + TILE * 0.5), vec2(0.0), TILE - 1.0);
	vec3 col = texelFetch(tiles, ivec2(t) + ivec2(plates[k] * int(TILE.x), 0), 0).rgb * STONE;
	float fphi;
	int fm;
	vec2 q = face(fine, th, fphi, fm) - vec2(0.0, MID_Y);
	int fk = clamp(int(base) + fm + 8, 0, 15);
	col *= 1.0 - 0.55 * step(0.5, symbol(kinds[fk], q - vec2(2.0, 2.0)).a) * keep;
	vec4 sy = symbol(kinds[fk], q);
	col = mix(col, sy.rgb, step(0.5, sy.a) * keep) * lit;
	col *= mix(1.0, 0.55, focus * (1.0 - front));
	col += flash_color.rgb * flash * front * (0.2 + 1.1 * dot(col, vec3(0.3, 0.6, 0.1)));
	float band = step(abs(c.x / UNIT - c.y / UNIT * 0.55 - sweep * 0.8), 0.07);
	return col + (col * 0.8 + 0.03) * band * front;
}

void fragment() {
	vec2 cell = floor(UV * VIEW) + 0.5 - VIEW * 0.5;
	vec2 v = vec2(cell.x, -cell.y) / UNIT;
	vec2 dot_px = (floor(UV * VIEW * float(sym_px)) + 0.5) / float(sym_px) - VIEW * 0.5;
	vec2 fine = vec2(dot_px.x, -dot_px.y) / UNIT;
	int n = int(clamp(ceil(abs(smear) * 40.0), 1.0, 4.0));
	vec3 c = vec3(0.0);
	for (int i = 0; i < n; i++) {
		float o = n == 1 ? 0.0 : (float(i) + 0.5) / float(n) - 0.5;
		c += drum(v, fine, frac + smear * o);
	}
	c /= float(n);
	// twardy cień ramy: góra głębiej (światło z góry), boki – pasami
	float e = cell.y < -45.0 ? 0.35 : (cell.y < -40.0 ? 0.65 : 1.0);
	e *= cell.x < -40.0 || cell.y > 45.0 ? 0.6 : 1.0;
	COLOR = vec4(c * e * power, COLOR.a);  // alfa: przenikanie panelu („Ogranicz ruch”)
}
