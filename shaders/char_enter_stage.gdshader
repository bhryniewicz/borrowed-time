// Zmiana postaci na ekranie wyboru (23.12.2026): nowa ilustracja jest malowana na starej szerokimi pociągnięciami od
// strony, w którą idzie wybór (`dir` 1 – następna: farba wchodzi z prawej, −1 – poprzednia: z lewej). Trzy odcinki:
// farba w kolorze postaci kryje ekran (stara ilustracja jest przed czołem rozmazywana i spychana), rysunek motywu
// postaci (maska char_enter_motif_<id>, kanał B) stoi cały przez chwilę, potem w tę samą stronę odsłania się nowy obraz –
// mokry i jaśniejszy, zaraz schnie.
// Własny ruch pędzla postaci (`kind`, `angle`, `bands`…, CharEnterFx.BRUSH): 0 – pociągnięcia pod kątem, 1 – po tarczy
// zegara (w prawo / w lewo), 2 – wachlarz kart, 3 – jeden zamach tasaka po łuku, krew rozchodzi się od cięcia plamami
// i mgiełką (maska char_enter_blood_butcher: R – droga krwi, G – gęstość). „Ogranicz ruch” używa char_fog_transition (przenikanie).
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
uniform vec4 accent_dark : source_color = vec4(0.3, 0.05, 0.05, 1.0);
uniform vec4 accent_rim : source_color = vec4(0.9, 0.2, 0.2, 1.0);
uniform float dir = 1.0;
uniform int kind = 0;
uniform float angle = 0.0;    // nachylenie pociągnięć (rad; 0 – poziome, PI/2 – z góry na dół)
uniform float bands = 5.0;    // liczba pociągnięć
uniform float stagger = 0.3;  // opóźnienie ostatniego pociągnięcia (część przejścia)
uniform float drawing = 1.0;  // siła rysunku motywu w farbie
uniform float fill = 0.0;     // wypełnienie znaku motywu
uniform float cover_end = 0.34;  // koniec krycia farbą (ułamek przejścia)
uniform float open_at = 0.62;    // początek odsłaniania obrazu
uniform float rough = 0.16;   // poszarpanie czoła farby

const float ASPECT = 1.7778;
const float COVER_MAX = 1.12;  // ostatni włosek farby (arrival.x) z zapasem
const float THICK = 0.0022;    // pogrubienie kreski motywu (ułamek szerokości)
const float DRY = 0.3;   // tyle schnie
const float SLIDE = 0.03;  // dojazd nowego kadru (ułamek szerokości)
const vec2 CLOCK = vec2(0.68, 0.42);  // środek tarczy w motywie zegarmistrza (UV)
const vec2 FAN = vec2(0.62, 1.75);    // oś wachlarza kart (UV, pod ekranem)
const float FAN_HALF = 0.95;          // połowa rozwarcia wachlarza (rad)
const vec2 CUT = vec2(-0.55, 1.25);   // środek łuku tasaka (od środka ekranu, w wysokościach ekranu)
const float SWING = 0.3;              // część krycia, w której ostrze przelatuje łuk

vec3 old_rgb(vec2 uv) {
	return has_old ? texture(old_tex, frame_uv(clamp(uv, 0.0, 1.0))).rgb : ink.rgb;
}

// xy – kierunek pociągnięcia (przestrzeń z proporcją), z – droga wzdłuż 0…1, w – pozycja w poprzek 0…1
vec4 stroke(vec2 uv) {
	vec2 q = (uv - 0.5) * vec2(ASPECT, 1.0);
	if (kind == 1) {
		vec2 d = (uv - CLOCK) * vec2(ASPECT, 1.0);
		float ragged = (e_noise(vec2(length(d) * 60.0, 1.0)) - 0.5) * 0.03;  // początek pociągnięcia nie jest linią
		float a = fract(atan(d.x, -d.y) * dir / TAU + ragged + 1.0);
		a = mix(a, floor(a * 24.0) / 24.0, 0.15);  // skok po kreskach tarczy
		return vec4(normalize(vec2(-d.y, d.x) + 1e-5) * dir, a, clamp(length(d) / 1.35, 0.0, 1.0));
	}
	if (kind == 2) {
		vec2 d = (uv - FAN) * vec2(ASPECT, 1.0);
		float a = atan(d.x, -d.y) / FAN_HALF * 0.5 + 0.5;
		return vec4(normalize(d), clamp((length(d) - 0.7) / 1.3, 0.0, 1.0), clamp(dir > 0.0 ? 1.0 - a : a, 0.0, 1.0));
	}
	if (kind == 3) {
		vec2 d = q - CUT;
		float a = clamp((atan(d.x, -d.y) + 0.35) / 1.6, 0.0, 1.0);
		return vec4(normalize(vec2(-d.y, d.x)) * -dir, dir > 0.0 ? 1.0 - a : a, 0.0);
	}
	vec2 t = vec2(-dir * cos(angle), sin(angle));
	vec2 c = vec2(dir * sin(angle), cos(angle));
	float l = abs(t.x) * ASPECT + abs(t.y);
	float w = abs(c.x) * ASPECT + abs(c.y);
	float across = dot(q, c) / w + 0.5;
	// strome pociągnięcia układają się od strony wyboru
	return vec4(t, dot(q, t) / l + 0.5, sin(angle) > 0.9 ? 1.0 - across : across);
}

// x – chwila dotarcia farby 0…~1, y – włosie 0…1, z – brzeg pociągnięcia 0…1
vec3 arrival(vec4 s, vec2 uv) {
	if (kind == 3) {
		vec2 m = texture(mask, uv).rg;
		return vec3(0.02 + SWING * s.z + (1.0 - SWING) * m.r, m.g, 0.0);
	}
	float wob = (e_noise(vec2(s.z * 3.0, s.w * 7.0)) - 0.5) * (kind == 2 ? 0.0 : 0.5);
	float b = clamp(s.w * bands + wob, 0.0, bands - 0.001);
	float idx = floor(b);
	float f = abs(fract(b) * 2.0 - 1.0);
	float hair = e_noise(vec2(s.w * 150.0, s.z * 5.0 + idx * 9.0));
	float tuft = e_noise(vec2(s.w * 26.0 + idx * 3.0, s.z * 3.0));
	float late = idx / max(1.0, bands - 1.0) * stagger + 0.05 * e_hash(vec2(idx, 4.0));
	float a = late + s.z * (0.95 - stagger - rough) + rough * (0.6 * tuft + 0.4 * hair) + 0.05 * f * f * f;
	return vec3(a, mix(hair, tuft, 0.62), f);
}

// rysunek motywu pogrubiony do czytelnej kreski; `fill` – wypełniony środek (krzyż pokutnika: R = 1, G = 0)
float motif_at(vec2 uv) {
	float b = texture(mask, uv).b;
	if (kind == 3) {
		return b * drawing;  // krople bez pogrubiania – kopie robiłyby wokół nich kropkowane obwódki
	}
	for (int k = 0; k < 8; k++) {
		float a = float(k) * TAU / 8.0;
		b = max(b, texture(mask, uv + vec2(cos(a), sin(a) * ASPECT) * THICK).b * 0.85);
	}
	vec3 m = texture(mask, uv).rgb;
	return clamp(max(b * drawing, fill * smoothstep(0.9, 0.98, m.r) * smoothstep(0.1, 0.03, m.g) * 0.8), 0.0, 1.0);
}

vec3 painted(vec2 uv) {
	vec4 s = stroke(uv);
	vec3 r = arrival(s, uv);
	float cover = clamp(progress / cover_end, 0.0, 1.0);
	float t = (1.0 - pow(1.0 - cover, 1.3)) * COVER_MAX;
	float since = t - r.x;  // > 0 – farba już jest
	vec2 along = s.xy / vec2(ASPECT, 1.0);
	// stara ilustracja: spychana i rozmazana tuż przed czołem, przygaszona
	float near = exp(-max(-since, 0.0) * 9.0);
	vec3 col = old_rgb(uv - along * near * (0.05 + 0.07 * r.y) * smoothstep(0.0, 0.1, t));
	col *= 1.0 - 0.45 * near * smoothstep(0.0, 0.1, t);
	// pas farby: smugi włosia, jasne czoło; po położeniu ciemnieje, a rysunek motywu się rozżarza
	float set_k = smoothstep(cover_end * 0.6, cover_end * 1.15, progress);
	float motif = motif_at(uv);
	float pigment = 0.72 + 0.5 * e_fbm(uv * vec2(ASPECT, 1.0) * 7.0);  // farba kładzie się nierówno
	vec3 paint = mix(accent_dark.rgb, accent.rgb, smoothstep(0.3, 0.95, r.y)) * (0.6 + 0.35 * r.y) * pigment;
	paint *= (1.0 - 0.35 * r.z * r.z * r.z) * (1.0 - 0.4 * set_k);
	paint = mix(paint, accent_rim.rgb, exp(-max(since, 0.0) * 34.0) * 0.55 * r.y);
	paint = mix(paint, accent_rim.rgb * (0.8 + 0.3 * set_k) * (0.55 + 0.3 * pigment + 0.25 * r.y), motif * (0.7 + 0.3 * set_k));
	col = mix(col, paint, smoothstep(0.0, 0.012, since));
	// obraz: dojeżdża w stronę ruchu, mokry – jaśniejszy, z resztką koloru w smugach
	float open = clamp((progress - open_at) / (1.0 - open_at), 0.0, 1.0);
	float at = open * (1.35 - 0.35 * open) * (COVER_MAX + DRY) - r.x;
	float ease = pow(1.0 - open, 2.5);
	vec2 frame = (uv - 0.5) / (1.0 + 2.0 * SLIDE * ease) + 0.5 - vec2(dir * SLIDE * ease * 0.9, 0.0);
	vec3 art = texture(new_tex, frame_uv(clamp(frame, 0.0, 1.0))).rgb;
	float wet = 1.0 - smoothstep(0.0, DRY, at);
	art *= 1.0 + wet * (0.3 + 0.7 * r.y);
	art += accent.rgb * wet * wet * (0.1 + 0.3 * r.y * r.y + 0.35 * motif);
	return mix(col, art, smoothstep(0.0, 0.05, at));
}

void fragment() {
	COLOR = vec4(progress >= 1.0 ? texture(TEXTURE, frame_uv(UV)).rgb : painted(UV), 1.0);
}
