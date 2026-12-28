// „Żywa” ilustracja postaci (nakładka na CharArtStage): dwie warstwy mgły płynące w różnym tempie,
// żar / pył unoszący się w kolorze postaci i migotanie ognia (czerwienie / zielenie / błękity samej ilustracji).
// Mieszanie z alfą przemnożoną: mgła zakrywa, żar i ogień dodają światło. `amount` – siła mgły i pyłu, `fire` – migotania (0 w trakcie
// malowania), `wind` – przesunięcie pyłu i mgły podmuchem przy zmianie postaci.
shader_type canvas_item;
render_mode blend_premul_alpha;
#include "res://shaders/char_enter_common.gdshaderinc"

uniform sampler2D art_tex : filter_linear, repeat_disable;
uniform float clock = 0.0;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float fire : hint_range(0.0, 1.0) = 1.0;
uniform float wind = 0.0;
uniform vec4 mist : source_color = vec4(0.294, 0.29, 0.353, 1.0);
uniform vec4 ember : source_color = vec4(0.937, 0.1, 0.1, 1.0);

// Gaz z lufy (tylko postać z wpisem CharEnterFx.GAS): wylot xy, długość smugi (UV), droga kłębu (UV; 0 = wyłączone).
uniform vec4 gas = vec4(0.0);

// Namalowany gaz ilustracji płynie od wylotu: dwa przesunięcia tego samego obrazu na zmianę (bez skoku pętli).
// rgb – barwa, a – krycie (tylko zieleń smugi; mury i postać zostają).
vec4 gas_flow(vec2 q) {
	vec2 v = q - gas.xy;
	float far = -v.x / gas.z;
	float room = smoothstep(0.0, 0.05, far) * (1.0 - smoothstep(0.85, 1.1, far))
			* (1.0 - smoothstep(0.6, 1.0, abs(v.y) / (0.035 + 0.27 * smoothstep(0.0, 0.6, far))));
	if (room <= 0.0) {
		return vec4(0.0);
	}
	float n = e_noise(q * vec2(16.0, 9.0) * 0.6 + 3.0);
	float wave = e_noise(q * vec2(16.0, 9.0) * 0.9 + vec2(clock * 0.5, 0.0)) - 0.5;
	vec2 dir = normalize(v * vec2(1.0, 0.6)) + vec2(0.0, wave * 0.7);
	vec2 way = dir * min(gas.w, length(v) * 0.8);  // droga krótsza niż odległość od wylotu – nie wciąga lufy
	float t = clock * 0.4 + n;
	float f1 = fract(t);
	float f2 = fract(t + 0.5);
	vec3 c = mix(texture(art_tex, q - way * (f1 - 0.5)).rgb, texture(art_tex, q - way * (f2 - 0.5)).rgb,
			abs(2.0 * f1 - 1.0));
	c *= 0.72 + 0.6 * e_fbm(vec2(v.x * 26.0 + clock * 1.5, v.y * 20.0));  // jaśniejsze i ciemniejsze kłęby lecą z lufy
	return vec4(c, room * smoothstep(-0.05, 0.0, c.g - c.b) * step(c.r, c.g + 0.04));
}

float embers(vec2 uv, float cell, float speed, float s) {
	vec2 p = uv * vec2(1.7778, 1.0) * cell;
	p.y += clock * speed;
	p.x += wind * cell + 0.35 * sin(clock * 0.5 + p.y * 0.7 + s);
	vec2 id = floor(p);
	float h = e_hash(id + s);
	vec2 c = vec2(0.25 + 0.5 * e_hash(id + s + 3.7), 0.25 + 0.5 * e_hash(id + s + 9.1));
	float r = mix(0.018, 0.05, e_hash(id + s + 5.3));
	float d = length(fract(p) - c);
	float tw = 0.55 + 0.45 * sin(clock * (2.0 + 3.0 * h) + h * 40.0);
	return step(0.62, h) * tw * (smoothstep(r, r * 0.3, d) + 0.18 * smoothstep(r * 5.0, 0.0, d));
}

// Migotanie ognia: każda komórka ma własny rytm, między komórkami przejście płynne (bez krawędzi kwadratów).
float flicker(vec2 q) {
	vec2 c = floor(q - 0.5);
	vec2 f = smoothstep(0.0, 1.0, q - 0.5 - c);
	float t = clock * 5.0;
	return mix(mix(e_noise(vec2(t, e_hash(c) * 60.0)), e_noise(vec2(t, e_hash(c + vec2(1.0, 0.0)) * 60.0)), f.x),
			mix(e_noise(vec2(t, e_hash(c + vec2(0.0, 1.0)) * 60.0)), e_noise(vec2(t, e_hash(c + 1.0) * 60.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv * vec2(1.7778, 1.0);
	vec2 g = p + vec2(wind * 0.4, 0.0);
	float n1 = e_fbm(g * vec2(1.6, 2.6) + vec2(clock * 0.05, clock * 0.012));
	float n2 = e_fbm(g * vec2(2.7, 4.2) + vec2(-clock * 0.085, clock * 0.02) + 5.0);
	float low = smoothstep(0.35, 1.0, uv.y);
	float fog = smoothstep(0.42, 0.85, n1) * (0.1 + 0.32 * low) + smoothstep(0.45, 0.85, n2) * 0.26 * low;
	fog *= amount;
	vec3 light = ember.rgb * (embers(uv, 7.0, 0.42, 1.0) * 0.8 + embers(uv, 12.0, 0.6, 17.0) * 0.5);
	light *= smoothstep(0.02, 0.4, uv.y);
	vec3 a = texture(art_tex, frame_uv(uv)).rgb;
	float hot = max(max(a.r - max(a.g, a.b), a.g - max(a.r, a.b)), a.b - max(a.r, a.g));
	float fl = flicker(p * 5.0) - 0.35;
	light += a * smoothstep(0.08, 0.3, hot) * max(fl, 0.0) * 0.9 * fire;
	vec4 g_gas = gas.w > 0.0 ? gas_flow(frame_uv(uv)) : vec4(0.0);
	g_gas.a *= fire * (1.0 - fog);
	COLOR = vec4(mist.rgb * 0.55 * fog + g_gas.rgb * g_gas.a + light * amount, fog + g_gas.a);
}
