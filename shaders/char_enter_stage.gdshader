// Wejście postaci na ekranie wyboru (wybór autora 21.12.2026): cięcie przez czerń w motywie postaci – maska
// char_enter_motif_<id>: R zasłanianie, G odsłanianie, B rysunek; `cut_shift` > 0 – połówki starej ilustracji
// rozjeżdżają się wzdłuż cięcia (rzeźnik). „Ogranicz ruch” używa zamiast tego char_fog_transition (przenikanie).
// Kolory akcentu z tokenów Pal (CharEnterFx). Ilustracja świata (filtr liniowy), nie UI.
shader_type canvas_item;
#include "res://shaders/char_enter_common.gdshaderinc"

uniform sampler2D old_tex : filter_linear, repeat_disable;
uniform sampler2D new_tex : filter_linear, repeat_disable;  // = TEXTURE (funkcje nie biorą wbudowanej tekstury)
uniform sampler2D mask : filter_linear, repeat_disable;
uniform bool has_old = false;
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 accent : source_color = vec4(0.6, 0.1, 0.1, 1.0);
uniform vec4 accent_rim : source_color = vec4(0.9, 0.2, 0.2, 1.0);
uniform float cut_shift = 0.0;  // ułamek szerokości
uniform float cut_angle = -0.5585;

vec3 old_rgb(vec2 uv) {
	return has_old ? texture(old_tex, frame_uv(uv)).rgb : ink.rgb;
}

vec3 cut(vec2 uv) {
	vec3 m = texture(mask, uv).rgb;
	float tc = clamp(progress / 0.42, 0.0, 1.0);
	float tr = clamp((progress - 0.46) / 0.54, 0.0, 1.0);
	tc = tc * (1.55 - 0.55 * tc);  // ostry start, lekkie wyhamowanie
	tr = tr * tr * (3.0 - 2.0 * tr) * 0.5 + tr * 0.5;
	float cover = smoothstep(m.r - 0.006, m.r + 0.006, tc * 1.02 - 0.006);
	float open = smoothstep(m.g - 0.006, m.g + 0.006, tr * 1.02 - 0.006);
	// stara ilustracja: połówki rozjeżdżają się wzdłuż cięcia
	vec2 dir = vec2(cos(cut_angle), sin(cut_angle) * 1.7778);
	vec2 rel = (uv - 0.5) * vec2(1.7778, 1.0);
	float side = sign(dot(rel, vec2(-sin(cut_angle), cos(cut_angle))));
	vec3 col = old_rgb(clamp(uv + dir * side * cut_shift * tc, 0.0, 1.0));
	col += accent_rim.rgb * exp(-max(m.r - tc, 0.0) * 40.0) * 0.4 * step(0.001, tc);
	// czerń z rysunkiem motywu, który rozjarza się i gaśnie
	float glow = smoothstep(0.0, 0.2, tc) * (1.0 - smoothstep(0.35, 0.95, tr));
	vec3 dark = ink.rgb + mix(accent.rgb, accent_rim.rgb, m.b) * m.b * glow;
	dark += accent.rgb * exp(-max(tc - m.r, 0.0) * 22.0) * 0.5 * (1.0 - tr) * step(tc, 0.999);
	col = mix(col, dark, cover);
	vec3 art = texture(new_tex, frame_uv((uv - 0.5) / (1.0 + 0.04 * (1.0 - tr)) + 0.5)).rgb;
	float edge = exp(-max(tr * 1.02 - m.g, 0.0) * 26.0) * (1.0 - smoothstep(0.7, 1.0, tr));
	art += accent_rim.rgb * edge * 0.6;
	return mix(col, art, open);
}

void fragment() {
	vec3 c;
	if (progress >= 1.0) {
		c = texture(TEXTURE, frame_uv(UV)).rgb;
	} else {
		c = cut(UV);
	}
	COLOR = vec4(c, 1.0);
}
