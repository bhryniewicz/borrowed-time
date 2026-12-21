// Przejście między ilustracjami postaci (wybór postaci, plansza odblokowania – 21.12.2026): czarna mgła.
// Faza 1 (progress 0 → 0,5): kłęby czarnej mgły napływają od brzegów ku środkowi i zakrywają starą ilustrację
// (`old_tex`). Faza 2 (0,5 → 1): mgła rozstępuje się od środka ku brzegom i odsłania nową (TEXTURE). Pole mgły =
// odległość od środka (proporcje ekranu) + fbm szumu dryfującego z postępem; przy froncie lekkie falowanie obrazu.
// `fade_only` („Ogranicz ruch”): zwykłe przenikanie old → new, bez mgły i falowania.
// `dim_old` / `dim_new`: przyciemnienie ilustracji (0 – bez, 1 – czerń; zablokowana postać).
// Ilustracja świata (filtr liniowy) – mgła w `ink` / `void-deep` z alfą (wyjątek ilustracji, nie UI).
shader_type canvas_item;
#include "res://shaders/char_enter_common.gdshaderinc"  // kadr: zoom / breath (domyślnie bez zmian)

uniform sampler2D old_tex : filter_linear_mipmap, repeat_disable;
uniform bool has_old = false;
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform bool fade_only = false;
uniform float dim_old : hint_range(0.0, 1.0) = 0.0;
uniform float dim_new : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 fog_light : source_color = vec4(0.051, 0.047, 0.059, 1.0);
uniform float seed = 0.0;
uniform float aspect = 1.7778;
uniform float soft = 0.16;     // szerokość miękkiej krawędzi mgły (w jednostkach pola)
uniform float reach = 1.45;    // zasięg frontu (pole ~0..1,3)
uniform float warp_px = 0.012; // falowanie obrazu przy froncie (ułamek UV)

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21) + seed);
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

vec4 old_col(vec2 uv) {
	vec4 c = has_old ? texture(old_tex, frame_uv(uv)) : vec4(ink.rgb, 1.0);
	c.rgb = mix(c.rgb, ink.rgb, dim_old);
	return c;
}

vec4 dim_n(vec4 c) {
	c.rgb = mix(c.rgb, ink.rgb, dim_new);
	return c;
}

void fragment() {
	vec2 uv = UV;
	if (fade_only || progress >= 1.0) {
		float t = fade_only ? clamp(progress, 0.0, 1.0) : 1.0;
		COLOR = mix(old_col(uv), dim_n(texture(TEXTURE, frame_uv(uv))), t);
	} else {
		vec2 q = (uv - 0.5) * vec2(aspect, 1.0);
		float r = length(q) / (0.5 * length(vec2(aspect, 1.0)));  // 0 środek … 1 róg
		vec2 drift = vec2(progress * 1.6, -progress * 0.9);
		float n = fbm(q * 3.2 + drift + seed);
		float n2 = fbm(q * 7.0 - drift * 1.7 + 4.0);
		float g = r * 0.72 + n * 0.5 + n2 * 0.12;  // pole mgły ~0..1,3
		float fog;
		bool first = progress < 0.5;
		if (first) {
			float k = progress * 2.0 * reach;           // front od brzegów do środka
			fog = smoothstep(1.3 - k - soft, 1.3 - k + soft, g);
		} else {
			float k = (progress - 0.5) * 2.0 * reach;   // dziura od środka do brzegów
			fog = smoothstep(k - soft, k + soft, g);
		}
		// falowanie obrazu przy froncie mgły (najsilniej, gdzie mgła półprzezroczysta)
		float edge = fog * (1.0 - fog) * 4.0;
		vec2 w = vec2(fbm(q * 5.0 + drift * 3.0) - 0.5, fbm(q * 5.0 + 7.3 - drift * 3.0) - 0.5);
		vec2 uv2 = uv + w * warp_px * edge;
		vec4 base = first ? old_col(uv2) : dim_n(texture(TEXTURE, frame_uv(uv2)));
		// mgła: czerń z jaśniejszymi kłębami (void-deep) na krawędzi
		vec3 fc = mix(ink.rgb, fog_light.rgb, clamp(n2 * edge * 1.5, 0.0, 1.0));
		COLOR = vec4(mix(base.rgb, fc, clamp(fog, 0.0, 1.0)), 1.0);
	}
}
