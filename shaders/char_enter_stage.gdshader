// Wejście postaci na ekranie wyboru (21.12.2026) – warianty a / b / c obok czarnej mgły (char_fog_transition):
// mode 1 (a) – trzy szerokie maźnięcia: mokra farba w kolorze akcentu, zaraz za nią spod włosia wychodzi nowa
//              ilustracja (maska char_enter_brush: R czas, G włosie, B suchy brzeg; `flip` – kierunek ręki);
// mode 2 (b) – nowa ilustracja wjeżdża: zbliżenie 1,08 → 1,0, postać mocniej i z boku niż tło (paralaksa), błysk
//              akcentu za plecami; stara rozchodzi się w mgle;
// mode 3 (c) – cięcie przez czerń w motywie postaci (maska char_enter_motif_<id>: R zasłanianie, G odsłanianie,
//              B rysunek); `cut_shift` > 0 – połówki starej ilustracji rozjeżdżają się wzdłuż cięcia (rzeźnik).
// Kolory akcentu z tokenów Pal (CharEnterFx). Ilustracja świata (filtr liniowy), nie UI.
shader_type canvas_item;
#include "res://shaders/char_enter_common.gdshaderinc"

uniform sampler2D old_tex : filter_linear, repeat_disable;
uniform sampler2D new_tex : filter_linear, repeat_disable;  // = TEXTURE (funkcje nie biorą wbudowanej tekstury)
uniform sampler2D mask : filter_linear, repeat_disable;
uniform bool has_old = false;
uniform int mode = 1;
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform float dim_old : hint_range(0.0, 1.0) = 0.0;
uniform float dim_new : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 fog_light : source_color = vec4(0.051, 0.047, 0.059, 1.0);
uniform vec4 accent : source_color = vec4(0.6, 0.1, 0.1, 1.0);
uniform vec4 accent_dark : source_color = vec4(0.3, 0.05, 0.05, 1.0);
uniform vec4 accent_rim : source_color = vec4(0.9, 0.2, 0.2, 1.0);
uniform float flip = 1.0;       // kierunek wyboru: 1 w prawo, −1 w lewo
uniform float seed = 0.0;
uniform float cut_shift = 0.0;  // ułamek szerokości
uniform float cut_angle = -0.5585;

vec3 old_rgb(vec2 uv) {
	vec3 c = has_old ? texture(old_tex, frame_uv(uv)).rgb : ink.rgb;
	return mix(c, ink.rgb, dim_old);
}

vec3 brush(vec2 uv) {
	vec2 muv = flip > 0.0 ? uv : vec2(1.0 - uv.x, uv.y);
	vec3 m = texture(mask, muv).rgb;
	float t = progress;
	float arrive = m.r * 0.72;
	float grain = e_noise(uv * vec2(900.0, 500.0));
	float lay = smoothstep(arrive, arrive + 0.018, t);
	// spod farby wychodzi obraz: najpierw rzadkie włosie, potem gęste
	float lift = arrive + 0.1 + 0.12 * (m.g - 0.35) + 0.03 * (grain - 0.5) - 0.05 * m.b;
	float show = smoothstep(lift, lift + 0.07, t);
	float lead = 1.0 - smoothstep(0.0, 0.05, t - arrive);  // czoło pociągnięcia – najjaśniejsza, mokra farba
	vec3 paint = mix(accent_dark.rgb, accent.rgb, smoothstep(0.2, 0.85, m.g));
	paint = mix(paint, accent_rim.rgb, lead * smoothstep(0.35, 0.9, m.g) * 0.75);
	paint *= 0.86 + 0.22 * grain;
	vec3 art = mix(texture(new_tex, frame_uv(uv)).rgb, ink.rgb, dim_new);
	float wet = 1.0 - smoothstep(lift, lift + 0.24, t);
	art = art * (1.0 + 0.6 * wet * (m.g - 0.25)) + accent.rgb * wet * 0.1 * m.g;
	return mix(mix(old_rgb(uv) * (1.0 - 0.35 * t), paint, lay), art, show);
}

vec3 walk_in(vec2 uv) {
	float t = progress;
	float e = 1.0 - pow(1.0 - t, 3.0);
	float f = figure_mask(uv);
	// kadr: tło 1,08 → 1, postać dodatkowo bliżej i z boku
	float z = 1.0 + 0.08 * (1.0 - e);
	vec2 q = (uv - vec2(fig.x, 0.62)) / z + vec2(fig.x, 0.62);
	q.x -= flip * (0.012 + 0.045 * f) * (1.0 - e);
	q -= (q - vec2(fig.x, 1.0)) * 0.09 * f * (1.0 - e);
	vec3 art = mix(texture(new_tex, frame_uv(clamp(q, 0.0, 1.0))).rgb, ink.rgb, dim_new);
	// stara: odjeżdża w przeciwną stronę i rozchodzi się w mgle
	vec2 p = uv * vec2(1.7778, 1.0);
	float n = e_fbm(p * 3.0 + vec2(flip * t * 1.4, t * 0.5) + seed);
	float along = flip > 0.0 ? 1.0 - uv.x : uv.x;
	float field = 0.55 * n + 0.45 * along;
	float fog = smoothstep(-0.18, 0.0, t * 2.7 - field);
	float open = smoothstep(-0.2, 0.12, t * 2.1 - 0.42 - field);
	vec2 drift = vec2(flip * 0.03 * t, 0.0) + vec2(n - 0.5) * 0.02 * fog;
	vec3 old = old_rgb(clamp(uv + drift, 0.0, 1.0));
	vec3 mist = mix(ink.rgb, accent_dark.rgb, 0.35 * smoothstep(0.35, 0.8, n)) + fog_light.rgb * n;
	vec3 col = mix(mix(old, mist, fog), art, open);
	// krótki błysk akcentu zza postaci (nie na niej)
	float flash = smoothstep(0.16, 0.3, t) * (1.0 - smoothstep(0.3, 0.8, t));
	float halo = exp(-2.6 * length((uv - fig.xy) * vec2(1.5, 1.0)));
	float lum = dot(art, vec3(0.3, 0.59, 0.11));
	col += accent_rim.rgb * flash * halo * (0.13 + 1.5 * lum) * (1.0 - 0.8 * dim_new);
	return col;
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
	vec3 art = mix(texture(new_tex, frame_uv((uv - 0.5) / (1.0 + 0.04 * (1.0 - tr)) + 0.5)).rgb, ink.rgb, dim_new);
	float edge = exp(-max(tr * 1.02 - m.g, 0.0) * 26.0) * (1.0 - smoothstep(0.7, 1.0, tr));
	art += accent_rim.rgb * edge * 0.6;
	return mix(col, art, open);
}

void fragment() {
	vec3 c;
	if (progress >= 1.0) {
		c = mix(texture(TEXTURE, frame_uv(UV)).rgb, ink.rgb, dim_new);
	} else if (mode == 1) {
		c = brush(UV);
	} else if (mode == 2) {
		c = walk_in(UV);
	} else {
		c = cut(UV);
	}
	COLOR = vec4(c, 1.0);
}
