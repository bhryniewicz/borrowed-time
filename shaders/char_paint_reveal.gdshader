// Malowanie ilustracji (CharPaintStage, 21.12.2026): niewidzialna ręka maluje obraz pędzlem, w dwóch przejściach.
// `paint_map` RGBA (art/v3/gen_char_paint_maps.py, piksel 1:1, texelFetch): R + górne 4 bity G – czas dotarcia farby
// w pierwszym przejściu (12 bit, ułamek `duration`), dolne 4 bity G – cień włosia (smugi wzdłuż pociągnięcia);
// B + (255 − A) – to samo dla koloru: czas 11 bit i włosie 4 bit.
// Warstwy: grunt (`ground` + płótno) → cały obraz bez koloru (`grisaille`, z rozmytą ilustracją `under_tex`) → kolor;
// świeża farba przez `wet_len` jaśniejsza, ze smugami włosia → koniec: dokładnie ilustracja.
// `tip_*` – końcówka pędzla (ciemne, rozmyte włosie jadące po czole pociągnięcia).
// `fade_only` („Ogranicz ruch”): zwykłe przenikanie z gruntu. Ilustracja świata (filtr liniowy) – poza paletą UI.
shader_type canvas_item;

uniform sampler2D paint_map : filter_nearest, repeat_disable;
uniform sampler2D under_tex : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(1920.0, 1080.0);
uniform float t_sec = 0.0;
uniform float duration = 2.05;
uniform float soft = 0.03;
uniform float wet_len = 0.34;
uniform float wet_gain = 0.95;
uniform bool fade_only = false;
uniform float fade = 1.0;
uniform vec4 ground : source_color = vec4(0.051, 0.047, 0.059, 1.0);
// zamiast gruntu przygaszona poprzednia ilustracja (`over_gain` > 0) – nowa maluje się na starej
uniform sampler2D over_tex : filter_linear, repeat_disable;
uniform float over_gain = 0.0;
uniform vec2 tip_pos = vec2(-9999.0);
uniform vec2 tip_dir = vec2(1.0, 0.0);
uniform float tip_w = 200.0;
uniform float tip_a = 0.0;
uniform float tip_strength = 0.35;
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

float lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 brush_tip(vec2 p, vec3 col) {
	if (tip_a <= 0.0) {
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

// pierwsze przejście: kształty i cienie w neutralnej szarości, trochę zgrubnie i kontrastowo (bez koloru)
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

void fragment() {
	vec4 img = texture(TEXTURE, UV);
	vec3 under = over_gain > 0.0 ? texture(over_tex, UV).rgb * over_gain : ground.rgb;
	if (fade_only) {
		COLOR = vec4(mix(under, img.rgb, clamp(fade, 0.0, 1.0)), 1.0);
	} else if (t_sec >= duration) {
		COLOR = vec4(img.rgb, 1.0);
	} else {
		vec2 p = UV * map_size;
		vec4 m = texelFetch(paint_map, ivec2(clamp(p, vec2(0.0), map_size - 1.0)), 0);
		float g8 = floor(m.g * 255.0 + 0.5);
		float g_hi = floor(g8 / 16.0);
		float t2 = (floor(m.r * 255.0 + 0.5) * 16.0 + g_hi) / 4095.0 * duration;
		float sh = (g8 - g_hi * 16.0) / 15.0;
		// grunt: ciemne płótno z ledwo widocznym splotem
		float weave = vnoise(p * vec2(0.5, 0.05)) * 0.5 + vnoise(p * vec2(0.05, 0.5)) * 0.5;
		vec3 col = under * (0.85 + 0.3 * weave);
		// pierwsze przejście: cały obraz bez koloru; świeża farba – połysk i smugi włosia, na czole najmocniej
		float a2 = smoothstep(t2, t2 + soft, t_sec);
		float wet = a2 * (1.0 - smoothstep(t2, t2 + wet_len, t_sec));
		vec3 base = grisaille(img.rgb, texture(under_tex, UV).rgb);
		base = base * (1.0 + wet * wet_gain * (0.55 + 0.9 * (sh - 0.5))) + wet * 0.03;
		col = mix(col, base, a2);
		// drugie przejście: kolor
		float b8 = floor(m.b * 255.0 + 0.5);
		float a8 = 255.0 - floor(m.a * 255.0 + 0.5);
		float lo = floor(a8 / 16.0);
		float t3 = (b8 * 8.0 + lo) / 2047.0 * duration;
		float sh3 = (a8 - lo * 16.0) / 15.0;
		float a3 = smoothstep(t3, t3 + soft, t_sec);
		float wet3 = a3 * (1.0 - smoothstep(t3, t3 + wet_len, t_sec));
		col = mix(col, wet_color(img.rgb, wet3, sh3), a3);
		col = brush_tip(p, col);
		float fin = smoothstep(duration - 0.22, duration, t_sec);
		COLOR = vec4(mix(col, img.rgb, fin), 1.0);
	}
}
