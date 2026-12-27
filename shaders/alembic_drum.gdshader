// Malowany bęben destylacji (AlembicDrumBody): ośmioboczny walec z okutymi polami i dwoma wieńcami zębatymi, za szybą.
// Punkt ekranu → punkt na ściance → farba pola (`plate`, z X: `plate_x`) i symbol (`syms`, rząd komórek SYM × SYM px
// ekranu); gładko, z rozmyciem ruchu. Wewnątrz świeci ektoplazma: pada na pola od dołu, przez szpary i zza kryształu.
// [k + 8] w `kinds` / `plates` = symbol (−1: brak) i rodzaj pola k od przedniego. Miary w px ekranu.
shader_type canvas_item;

uniform sampler2D plate : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D plate_x : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ring : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D syms : filter_linear_mipmap_anisotropic, repeat_disable;
uniform int sym_count = 1;
uniform int kinds[16];
uniform int plates[16];
uniform float frac = 0.0;          // obrót między polami 0…1 (0 = pole na wprost)
uniform float smear = 0.0;         // droga w czasie migawki (pola)
uniform float power = 1.0;         // światło wnętrza (0 = zgaszone)
uniform float glow = 1.0;          // oddech ektoplazmy
uniform float focus = 0.0;         // przygaszenie pól innych niż przednie
uniform float ghost = 0.0;         // przygaszenie symbolu przedniego pola (kamień stoi przed nim)
uniform float flash = 0.0;         // błysk przedniego pola
uniform float sweep = -2.0;        // odblask biegnący przez przednie pole (−1…1; poza = brak)
uniform vec4 flash_color : source_color = vec4(1.0);
uniform vec4 ecto : source_color = vec4(0.4, 0.7, 0.4, 1.0);
uniform vec4 blood : source_color = vec4(0.9, 0.1, 0.1, 1.0);

const float STEP = 0.7853981634;
const float D = 3.2;                   // oko od przedniego pola
const vec2 VIEW = vec2(270.0, 300.0);
const vec2 PLATE = vec2(196.0, 162.0);
const float UNIT = 195.5512;           // px na jednostkę (apotema bębna)
const float SYM = 108.0;
const float R = 1.10;                  // promień wieńca
const vec2 RING_X = vec2(97.0, 123.0); // brzegi wieńca od osi
const int CROSS = 2;
const float SAMPLES = 12.0;

vec4 symbol(int kind, vec2 c, float lod) {
	vec2 t = c / SYM + 0.5;
	if (kind < 0 || t.x < 0.0 || t.y < 0.0 || t.x > 1.0 || t.y > 1.0) {
		return vec4(0.0);
	}
	return textureLod(syms, vec2((clamp(t.x, 0.02, 0.98) + float(kind)) / float(sym_count), t.y), lod);
}

float shade(float up) {  // z góry: pola niżej w cieniu; `up` – kąt w polach
	return clamp(1.0 + 0.08 * up - 0.40 * up * up * (up < 0.0 ? 1.5 : 1.0), 0.10, 1.1);
}

vec3 from_inside(vec3 col, float up) {  // zielone światło na krzywiznach
	float k = 0.42 * smoothstep(0.35, 1.15, -up) + 0.25 * smoothstep(0.5, 1.2, up);
	return ecto.rgb * (dot(col, vec3(0.3, 0.55, 0.15)) * 2.2 + 0.02) * k * glow;
}

vec3 drum(vec2 v, float th) {
	float base = floor(th);
	float qa = v.y * v.y + D * D;
	float qb = D * (D + 1.0);
	float disc = qb * qb - qa * ((D + 1.0) * (D + 1.0) - R * R);
	float away = abs(v.x) * UNIT;
	if (disc > 0.0) {
		float t = (qb - sqrt(disc)) / qa;
		float x = abs(v.x) * t * UNIT;
		if (x > RING_X.x && x < RING_X.y) {
			float up = asin(clamp(v.y * t / R, -1.0, 1.0)) / STEP;
			vec2 uv = vec2((sign(v.x) * (x - RING_X.x) / (RING_X.y - RING_X.x)), -(up + th));
			uv.x = v.x < 0.0 ? 1.0 + uv.x : uv.x;
			vec3 c = textureLod(ring, uv, 1.0 + 0.8 * abs(up)).rgb * 1.7;
			return (c * shade(up) + from_inside(c, up)) * mix(1.0, 0.75, focus);
		}
	}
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
	vec2 c = vec2(P.x, P.z * sin(phi) - P.y * cos(phi)) * UNIT;
	if (abs(c.x) >= PLATE.x * 0.5) {  // szpara: prześwit do wnętrza
		return ecto.rgb * 0.30 * glow * exp(-abs(v.y) * 1.6) * smoothstep(RING_X.y + 9.0, RING_X.x, away);
	}
	int k = clamp(int(base) + m + 8, 0, 15);
	bool cross_plate = plates[k] == CROSS;
	float up = phi / STEP;
	float front = clamp(1.0 - abs(up) * 1.6, 0.0, 1.0);
	float keep = 1.0 - ghost * front;
	vec2 uv = c / PLATE + 0.5;
	float lod = 1.0 + 0.9 * smoothstep(0.3, 1.3, abs(up));
	vec3 col = (cross_plate ? textureLod(plate_x, uv, lod).rgb : textureLod(plate, uv, lod).rgb) * 1.5;
	float bowl = exp(-dot(c, c) / 1500.0);
	vec3 lamp = cross_plate ? blood.rgb * 0.05 : ecto.rgb * 0.26 * glow;
	col += lamp * bowl * (1.0 - 0.5 * focus * (1.0 - front));
	col *= 1.0 - 0.7 * symbol(kinds[k], c - vec2(5.0, 7.0), 3.0).a * keep;
	vec4 sy = symbol(kinds[k], c, lod);
	col = mix(col, sy.rgb * 1.05, sy.a * keep);
	col = col * shade(up) + from_inside(col, up);
	col *= mix(1.0, 0.62, focus * (1.0 - front));
	col += flash_color.rgb * flash * front * (0.16 + 1.1 * dot(col, vec3(0.3, 0.6, 0.1)));
	float band = 1.0 - smoothstep(0.02, 0.11, abs(c.x / UNIT - c.y / UNIT * 0.55 - sweep * 0.8));
	return col + (col * 0.7 + 0.03) * band * front;
}

void fragment() {
	vec2 px = (UV - 0.5) * VIEW;
	vec2 v = vec2(px.x, -px.y) / UNIT;
	int n = int(clamp(ceil(abs(smear) * 90.0), 1.0, SAMPLES));
	vec3 c = vec3(0.0);
	for (int i = 0; i < n; i++) {
		float o = n == 1 ? 0.0 : (float(i) + 0.5) / float(n) - 0.5;
		c += drum(v, frac + smear * o);
	}
	c /= float(n);
	// miękki cień ramy: góra głębiej, światło z lewej-góry
	float e = mix(0.22, 1.0, smoothstep(-144.0, -100.0, px.y)) * mix(0.55, 1.0, smoothstep(142.0, 112.0, px.y))
		* mix(0.5, 1.0, smoothstep(-130.0, -100.0, px.x)) * mix(0.75, 1.0, smoothstep(130.0, 108.0, px.x));
	float red = clamp((c.r - 2.2 * c.g) * 8.0, 0.0, 1.0);  // krew X żarzy się jeszcze po zgaśnięciu wnętrza
	COLOR = vec4(c * e * mix(power, max(power, 0.62 * smoothstep(0.0, 0.2, power)), red), COLOR.a);  // alfa: przenikanie panelu („Ogranicz ruch”)
}
