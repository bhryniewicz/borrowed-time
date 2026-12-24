// Wielki bęben destylacji (Alembik, AlembicDistillDrum): ośmioboczny walec z taśmy three.js (16 klatek na
// 45°), w oknie widać jedną kamienną tabliczkę i skrawki sąsiednich. Punkt ekranu → punkt na ściance → to samo miejsce
// w dwóch sąsiednich klatkach taśmy, więc obrót jest płynny przy każdej prędkości. Rodzaj pola (0 – X, dalej kryształy)
// podaje `kinds` – pas znaków jest dłuższy niż obwód bębna. Geometria jak w art/v3/three/alembic_distill/kit.js.
shader_type canvas_item;

uniform sampler2D tape_win : filter_linear_mipmap, repeat_disable;
uniform sampler2D tape_lose : filter_linear_mipmap, repeat_disable;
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
const float HALF = 0.4142135624;
const float D = 5.0;
const vec2 VIEW = vec2(0.5745, 0.636);  // pół kadru taśmy (jednostki bębna)
const float UNIT = 235.0;               // px ekranu na jednostkę
const float SYM = 144.0;                // px ekranu
const float PH = 16.0;

vec3 tape(bool win, float k, vec2 p) {
	vec2 u = clamp(vec2(p.x / VIEW.x, -p.y / VIEW.y) * 0.5 + 0.5, vec2(0.004), vec2(0.996));
	vec2 uv = (vec2(mod(k, 4.0), floor(k / 4.0)) + u) / 4.0;
	return win ? textureLod(tape_win, uv, 0.2).rgb : textureLod(tape_lose, uv, 0.2).rgb;
}

vec4 symbol(int kind, vec2 q) {
	vec2 t = q * UNIT + SYM * 0.5;
	if (t.x < 0.0 || t.y < 0.0 || t.x >= SYM || t.y >= SYM) {
		return vec4(0.0);
	}
	t.x = clamp(t.x, 0.5, SYM - 0.5) + SYM * float(kind);
	return textureLod(syms, t / vec2(SYM * float(sym_count), SYM), 0.0);
}

vec3 drum(vec2 v, float th) {
	float base = floor(th);
	float fr = (th - base) * PH;
	float k = min(floor(fr), PH - 1.0);
	float w = fr - k;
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
	float s = P.y * cos(phi) - P.z * sin(phi);
	int kind = kinds[clamp(int(base) + m + 8, 0, 15)];
	bool win = kind > 0;
	float a = (float(m) - k / PH) * STEP;
	float b = (float(m) - (k + 1.0) / PH) * STEP;
	vec2 ya = vec2(sin(a) + s * cos(a), cos(a) - s * sin(a));
	vec2 yb = vec2(sin(b) + s * cos(b), cos(b) - s * sin(b));
	vec2 pa = vec2(P.x, ya.x) * D / (D + 1.0 - ya.y);
	vec2 pb = vec2(P.x, yb.x) * D / (D + 1.0 - yb.y);
	float wa = (1.0 - w) * step(abs(pa.y), VIEW.y);
	float wb = w * step(abs(pb.y), VIEW.y);
	if (wa + wb < 1e-3) {
		wa = 1.0;
	}
	vec3 col = (tape(win, k, pa) * wa + tape(win, mod(k + 1.0, PH), pb) * wb) / (wa + wb);
	vec2 q = vec2(P.x, -s);
	float up = phi / STEP;  // światło z góry
	float lit = clamp(1.0 + 0.10 * up - 0.34 * up * up * (up < 0.0 ? 1.45 : 1.0), 0.2, 1.1);
	float mid = clamp(1.0 - abs(phi) / STEP * 1.6, 0.0, 1.0);
	float keep = 1.0 - ghost * mid;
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
	// cień ramy: góra głębiej (światło z góry), dół i boki
	float e = smoothstep(0.62, 0.42, v.y) * mix(0.6, 1.0, smoothstep(-0.62, -0.50, v.y))
		* mix(0.5, 1.0, smoothstep(0.57, 0.50, abs(v.x)));
	c = c * mix(0.14, 1.0, e) + c * rim_color.rgb * 0.7 * (1.0 - e);
	COLOR = vec4(c * power, 1.0);
}
