// Malowanie ilustracji postaci (plansza odblokowania – 21.12.2026): niewidzialna ręka maluje obraz pędzlem.
// `paint_map` (art/v3/gen_char_paint_maps.py, piksel 1:1, texelFetch): R + górne 4 bity G – czas dotarcia farby
// (12 bit, ułamek `duration`), dolne 4 bity G – cień włosia (smugi wzdłuż pociągnięcia), B – czas podmalówki
// (8 bit; 1 = brak).
// Warstwy: grunt (`ground` + płótno) → podmalówka (rozmyta ilustracja w chłodnym fiolecie, `under_tex`) → farba
// (ilustracja; świeża farba przez `wet_len` jaśniejsza, ze smugami włosia) → laserunek akcentów (czerwienie /
// zielenie wracają na końcu plamami, z krótkim rozbłyskiem) → koniec: dokładnie ilustracja.
// `two_pass` (warianty g): farba z R/G to CAŁY obraz bez koloru (podmalówka w szarościach, `grisaille`), a kolor kładzie
// drugie przejście – czas 11 bit i włosie z B + A mapy. `dab_n` > 0 (g3): akcenty (czerwienie / zielenie) wchodzą
// osobno, krótkimi dotknięciami pędzla `dabs` / `dab_dirs` / `dab_cols` (miejsca liczy CharPaintStage z ilustracji).
// `tip_*` – końcówka pędzla (ciemne, rozmyte włosie jadące po czole pociągnięcia; parametr `tip_on`).
// `fade_only` („Ogranicz ruch”): zwykłe przenikanie z gruntu. Ilustracja świata (filtr liniowy) – poza paletą UI.
shader_type canvas_item;

uniform sampler2D paint_map : filter_nearest, repeat_disable;
uniform sampler2D under_tex : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(1920.0, 1080.0);
uniform float t_sec = 0.0;
uniform float duration = 3.0;
uniform float soft = 0.03;
uniform float wet_len = 0.38;
uniform float wet_gain = 0.55;
uniform bool has_under = false;
uniform bool under_color = false;  // b2: podmalówka w kolorach ilustracji (rozmyta), nie monochrom
uniform bool glaze_on = true;      // b2: bez osobnego laserunku akcentów
uniform vec2 glaze = vec2(2.2, 2.85);
uniform bool two_pass = false;
const int DABS = 12;
uniform int dab_n = 0;
uniform vec4 dabs[DABS];      // x, y, pół szerokości, czas startu
uniform vec4 dab_dirs[DABS];  // kierunek (x, y), pół długości, czas trwania
uniform vec4 dab_cols[DABS];  // kolor akcentu
uniform float dab_end = 9.0;
uniform bool fade_only = false;
uniform float fade = 1.0;
uniform vec4 ground : source_color = vec4(0.051, 0.047, 0.059, 1.0);
uniform vec4 under_dark : source_color = vec4(0.078, 0.075, 0.09, 1.0);
uniform vec4 under_mid : source_color = vec4(0.208, 0.204, 0.255, 1.0);
uniform vec4 under_light : source_color = vec4(0.294, 0.29, 0.353, 1.0);
uniform bool tip_on = true;
uniform vec2 tip_pos = vec2(-9999.0);
uniform vec2 tip_dir = vec2(1.0, 0.0);
uniform float tip_w = 200.0;
uniform float tip_a = 0.0;
uniform float tip_strength = 1.0;  // warianty e: subtelniejsza końcówka
uniform vec4 tip_col : source_color = vec4(0.0, 0.0, 0.0, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(3.1, 7.7);
		a *= 0.5;
	}
	return v / 0.9375;
}

float lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// czerwienie i zielenie ilustracji (fiolet mgły nie: tam b > r)
float accent_mask(vec3 c) {
	float s = max(c.r - max(c.g, c.b), c.g - max(c.r, c.b));
	return smoothstep(0.004, 0.05, s);
}

vec3 brush_tip(vec2 p, vec3 col) {
	if (!tip_on || tip_a <= 0.0) {
		return col;
	}
	vec2 d = p - tip_pos;
	vec2 perp = vec2(-tip_dir.y, tip_dir.x);
	float a = dot(d, tip_dir) / tip_w;   // >0 przed czołem, <0 za (włosie i trzonek)
	float c = dot(d, perp) / (tip_w * 0.5);
	// włosie: pasma od czoła (a≈0) w tył, każde innej długości; zwężenie ku oprawce; brzegi miękkie
	float half_w = mix(0.92, 0.5, clamp(-a / 0.6, 0.0, 1.0));
	float strand = vnoise(vec2(c * 26.0, 0.5));
	float len = 0.25 + 0.4 * strand;
	float body = smoothstep(0.03, -0.03, a) * smoothstep(-len - 0.12, -len, a);
	body *= smoothstep(half_w, half_w * 0.6, abs(c));
	float hair = smoothstep(0.25, 0.75, vnoise(vec2(c * 40.0, a * 3.0)));
	// miękki cień ręki i trzonka (światło z lewej-góry – cień w prawo-dół od pędzla)
	vec2 sd = vec2(a + 0.55, c - 0.25);
	float shadow = smoothstep(1.1, 0.0, length(sd * vec2(0.9, 1.2)));
	float k = clamp(body * (0.25 + 0.5 * hair) + shadow * 0.22, 0.0, 0.75) * tip_a * tip_strength;
	return mix(col, tip_col.rgb, k);
}

// podmalówka wariantów g: kształty i cienie w neutralnej szarości, trochę zgrubnie i kontrastowo (bez koloru)
vec3 grisaille(vec3 img, vec3 blurred) {
	float l = mix(lum(img), lum(blurred), 0.35);
	l = max(0.0, l * 1.42 - 0.022);
	return l * vec3(1.0, 0.95, 1.09);
}

// świeży kolor: nasycenie i jasność ponad docelowe, ze smugami włosia; schnie do ilustracji
vec3 wet_color(vec3 img, float wet, float sh) {
	vec3 c = max(mix(vec3(lum(img)), img, 1.0 + 0.8 * wet), vec3(0.0));
	return c * (1.0 + wet * wet_gain * (0.5 + 1.1 * (sh - 0.5)));
}

// krótkie dotknięcie pędzla: x – krycie, y – wilgoć, z – włosie
vec3 dab_at(int i, vec2 p) {
	vec2 d = p - dabs[i].xy;
	vec2 dir = dab_dirs[i].xy;
	float a = dot(d, dir) / dab_dirs[i].z;
	float c = dot(d, vec2(-dir.y, dir.x)) / dabs[i].z;
	if (abs(a) > 1.4 || abs(c) > 1.2) {
		return vec3(0.0);
	}
	float seed = float(i) * 9.7;
	float hair = vnoise(vec2(c * 13.0 + seed, a * 0.9)) * 0.6 + vnoise(vec2(c * 34.0 + seed, a * 2.2)) * 0.4;
	float shape = 1.0 - smoothstep(0.78, 0.86, abs(c) * 0.9 + 0.3 * (0.6 - hair) + 0.25 * a * a * abs(c));
	shape *= step(a, 1.25 - 0.9 * hair) * step(-1.15 + 0.5 * hair, a);
	float at = dabs[i].w + dab_dirs[i].w * clamp(a * 0.5 + 0.5, 0.0, 1.0);
	float k = shape * smoothstep(at, at + 0.025, t_sec);
	return vec3(k, k * (1.0 - smoothstep(at + 0.03, at + 0.34, t_sec)), hair);
}

void fragment() {
	vec4 img = texture(TEXTURE, UV);
	if (fade_only) {
		COLOR = vec4(mix(ground.rgb, img.rgb, clamp(fade, 0.0, 1.0)), 1.0);
	} else if (t_sec >= duration) {
		COLOR = vec4(img.rgb, 1.0);
	} else {
		vec2 p = UV * map_size;
		vec4 m = texelFetch(paint_map, ivec2(clamp(p, vec2(0.0), map_size - 1.0)), 0);
		float g8 = floor(m.g * 255.0 + 0.5);
		float g_hi = floor(g8 / 16.0);
		float t2 = (floor(m.r * 255.0 + 0.5) * 16.0 + g_hi) / 4095.0 * duration;
		float t1 = m.b > 0.999 ? 1.0e9 : m.b * duration;
		float sh = (g8 - g_hi * 16.0) / 15.0;
		// grunt: ciemne płótno z ledwo widocznym splotem
		float weave = vnoise(p * vec2(0.5, 0.05)) * 0.5 + vnoise(p * vec2(0.05, 0.5)) * 0.5;
		vec3 col = ground.rgb * (0.85 + 0.3 * weave);
		// podmalówka
		if (has_under) {
			vec3 u = texture(under_tex, UV).rgb;
			float g = fbm(p / 42.0 + 11.0);  // plamy szybkiej podmalówki
			vec3 uc;
			if (under_color) {
				uc = u * (0.7 + 0.3 * g);  // zgrubna warstwa w kolorze, plamy szybkiego pędzla
			} else {
				float ul = lum(u) * (0.75 + 0.5 * g);
				uc = mix(under_dark.rgb, under_mid.rgb, smoothstep(0.03, 0.16, ul));
				uc = mix(uc, under_light.rgb, smoothstep(0.2, 0.45, ul));
			}
			float a1 = smoothstep(t1, t1 + soft, t_sec);
			float wet1 = a1 * (1.0 - smoothstep(t1, t1 + wet_len * 0.8, t_sec));
			uc *= 1.0 + wet1 * (0.35 + 0.4 * (sh - 0.5));
			col = mix(col, uc, a1);
		}
		// farba: ilustracja bez akcentów, które wracają laserunkiem
		float am = glaze_on ? accent_mask(img.rgb) : 0.0;
		float gt = glaze.x + (glaze.y - glaze.x - 0.18) * fbm(p / vec2(140.0, 90.0) + 3.0);
		float gz = smoothstep(gt, gt + 0.18, t_sec);
		vec3 dull = vec3(lum(img.rgb)) * vec3(0.9, 0.82, 1.08) * 0.5;  // akcent przed laserunkiem: ciemny, chłodny
		vec3 paint = mix(img.rgb, dull, am * (1.0 - gz));
		paint += img.rgb * am * gz * (1.0 - gz) * 4.0 * 0.45;  // rozbłysk przy laserunku
		float a2 = smoothstep(t2, t2 + soft, t_sec);
		float wet = a2 * (1.0 - smoothstep(t2, t2 + wet_len, t_sec));
		// świeża farba: połysk i smugi włosia, na czole najmocniej
		paint = paint * (1.0 + wet * wet_gain * (0.55 + 0.9 * (sh - 0.5))) + wet * 0.035 * vec3(0.85, 0.8, 0.95);
		if (two_pass) {
			vec3 base = grisaille(img.rgb, texture(under_tex, UV).rgb);
			base = base * (1.0 + wet * wet_gain * (0.55 + 0.9 * (sh - 0.5))) + wet * 0.03;
			col = mix(col, base, a2);
			float b8 = floor(m.b * 255.0 + 0.5);
			float a8 = 255.0 - floor(m.a * 255.0 + 0.5);
			float lo = floor(a8 / 16.0);
			float t3 = (b8 * 8.0 + lo) / 2047.0 * duration;
			float sh3 = (a8 - lo * 16.0) / 15.0;
			float a3 = smoothstep(t3, t3 + soft, t_sec);
			float wet3 = a3 * (1.0 - smoothstep(t3, t3 + wet_len, t_sec));
			vec3 c3 = wet_color(img.rgb, wet3, sh3);
			if (dab_n > 0) {
				float acc = accent_mask(img.rgb);
				float k = smoothstep(dab_end, dab_end + 0.2, t_sec);  // drobne akcenty spoza dotknięć
				float w = 0.0;
				vec3 smear = vec3(0.0);
				for (int i = 0; i < dab_n; i++) {
					vec3 q = dab_at(i, p);
					k = max(k, q.x);
					w = max(w, q.y);
					smear = max(smear, dab_cols[i].rgb * q.y * (0.25 + 0.75 * q.z));
				}
				c3 = mix(c3, base, acc);
				col = mix(col, c3, a3);
				col = mix(col, wet_color(img.rgb, w, 0.7), k * acc);
				col += smear * 0.62;  // mokra smuga akcentu wokół – schnie i znika
			} else {
				col = mix(col, c3, a3);
			}
		} else {
			col = mix(col, paint, a2);
		}
		col = brush_tip(p, col);
		float fin = smoothstep(duration - 0.22, duration, t_sec);
		COLOR = vec4(mix(col, img.rgb, fin), 1.0);
	}
}
