// Wielki Bęben (bonus automatu, ReelBonusDrum): ośmioboczny walec z taśmy three.js (16 klatek na 45°).
// Punkt ekranu → punkt na ściance bębna → to samo miejsce w dwóch sąsiednich klatkach taśmy, więc obrót jest płynny
// przy każdej prędkości. Symbole i napisy (`strip`, pola jedno pod drugim) nakładane tutaj, ze światłem płyty.
// Liczby geometrii jak w art/v3/three/bonus_drum/kit.js (jednostka = apotema bębna, kamera 5 przed polem).
shader_type canvas_item;

uniform sampler2D iron : filter_linear_mipmap, repeat_disable;
uniform sampler2D gold : filter_linear_mipmap, repeat_disable;
uniform sampler2D strip : filter_linear, repeat_disable;
uniform float turn = 0.0;          // obrót w polach (całkowity = pole na wprost)
uniform float smear = 0.0;         // droga w czasie migawki (pola)
uniform int gold_mask = 0;         // bity pól w złotej oprawie
uniform float unit_px = 320.0;     // px ekranu na jednostkę
uniform float strip_scale = 2.0;   // px ekranu na px paska
uniform vec2 cell_px = vec2(218.0, 110.0);
uniform float lod = 0.0;
uniform float power = 1.0;         // oświetlenie wnętrza (0 = zgaszone)
uniform float focus = 0.0;         // przygaszenie pól innych niż środkowe
uniform float flash = 0.0;         // błysk środkowego pola
uniform float sweep = -1.0;        // odblask biegnący przez środkowe pole (−1…1; poza = brak)
uniform vec4 flash_color : source_color = vec4(1.0);

const float STEP = 0.7853981634;
const float HALF = 0.4142135624;
const float D = 5.0;
const vec2 VIEW = vec2(0.8125, 0.9);
const float PH = 16.0;

vec3 tape(bool au, float k, vec2 p) {
	vec2 u = clamp(vec2(p.x / VIEW.x, -p.y / VIEW.y) * 0.5 + 0.5, vec2(0.003), vec2(0.997));
	vec2 c = vec2(mod(k, 4.0), floor(k / 4.0));
	vec2 uv = (c + u) / 4.0;
	return au ? textureLod(gold, uv, lod).rgb : textureLod(iron, uv, lod).rgb;
}

vec4 symbol(int field, vec2 q) {
	vec2 t = q * unit_px / strip_scale + cell_px * 0.5;
	if (t.x < 0.5 || t.y < 0.5 || t.x > cell_px.x - 0.5 || t.y > cell_px.y - 0.5) {
		return vec4(0.0);
	}
	vec2 f = floor(t);
	t = f + clamp((fract(t) - 0.5) * strip_scale + 0.5, 0.0, 1.0);  // ostry piksel z miękką krawędzią
	t = clamp(t, vec2(0.5), cell_px - 0.5);
	return textureLod(strip, vec2(t.x, t.y + float(field) * cell_px.y) / vec2(cell_px.x, cell_px.y * 8.0), 0.0);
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
	int field = (int(base) + m) % 8;
	field = field < 0 ? field + 8 : field;
	bool au = ((gold_mask >> field) & 1) == 1;
	bool hit = abs(s) < HALF + 0.02 && abs(P.x) < 0.80;
	vec2 pa = v;
	vec2 pb = v;
	float wa = 1.0 - w;
	float wb = w;
	if (hit) {
		float a = (float(m) - k / PH) * STEP;
		float b = (float(m) - (k + 1.0) / PH) * STEP;
		vec2 ya = vec2(sin(a) + s * cos(a), cos(a) - s * sin(a));
		vec2 yb = vec2(sin(b) + s * cos(b), cos(b) - s * sin(b));
		pa = vec2(P.x, ya.x) * D / (D + 1.0 - ya.y);
		pb = vec2(P.x, yb.x) * D / (D + 1.0 - yb.y);
		wa *= step(abs(pa.y), VIEW.y);
		wb *= step(abs(pb.y), VIEW.y);
		if (wa + wb < 1e-3) {
			wa = 1.0;
		}
	}
	vec3 ca = tape(au, k, pa);
	vec3 cb = tape(au, mod(k + 1.0, PH), pb);
	vec3 col = (ca * wa + cb * wb) / (wa + wb);
	if (hit && abs(s) < HALF) {
		vec2 q = vec2(P.x, -s);
		float up = phi / STEP;  // światło płyty: pola u góry jaśniejsze, u dołu w cieniu
		float lit = clamp(1.0 + up * (up < 0.0 ? 0.56 : 0.1), 0.3, 1.12);
		vec4 sh = symbol(field, q - vec2(3.0, 4.0) * strip_scale / unit_px);
		col *= 1.0 - 0.6 * sh.a;
		vec4 sy = symbol(field, q);
		col = mix(col, sy.rgb * lit, sy.a);
		float mid = clamp(1.0 - abs(phi) / STEP * 1.6, 0.0, 1.0);
		float in_f = 1.0 - smoothstep(HALF - 0.05, HALF, abs(s));
		col *= mix(1.0, 0.42, focus * (1.0 - mid));
		col += flash_color.rgb * flash * mid * (0.35 * in_f + 1.3 * dot(col, vec3(0.3, 0.6, 0.1)));
		float band = 1.0 - smoothstep(0.0, 0.16, abs(P.x + s * 0.55 - sweep * 1.1));
		col += (col * 1.1 + 0.05) * band * mid;
	} else {
		col *= mix(1.0, 0.6, focus);
	}
	return col;
}

void fragment() {
	vec2 v = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0 * VIEW;
	int n = int(clamp(ceil(abs(smear) * 48.0), 1.0, 14.0));
	vec3 c = vec3(0.0);
	for (int i = 0; i < n; i++) {
		float o = n == 1 ? 0.0 : (float(i) + 0.5) / float(n) - 0.5;
		c += drum(v, turn + smear * o);
	}
	c /= float(n);
	// cień ramy: góra głębiej (światło z góry), boki, dół
	float e = smoothstep(0.90, 0.66, v.y) * mix(0.55, 1.0, smoothstep(-0.90, -0.70, v.y))
		* mix(0.45, 1.0, smoothstep(0.80, 0.70, abs(v.x)));
	COLOR = vec4(c * mix(0.12, 1.0, e) * power, COLOR.a);  // alfa: przenikanie panelu („Ogranicz ruch”)
}
