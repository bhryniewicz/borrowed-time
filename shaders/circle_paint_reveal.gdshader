// Malowanie mini artu Kręgu (CircleUnlockScreen, 21.12.2026) – uproszczona kopia char_paint_reveal: jedno przejście
// od razu w kolorze (bez podmalówki i laserunku). Mapa `paint_map` (art/v3/gen_circle_arts.py, texelFetch 1:1):
// R + górne 4 bity G – czas dotarcia farby (12 bit, ułamek `duration`), dolne 4 bity G – cień włosia.
// `fade_only` („Ogranicz ruch”): zwykłe przenikanie z gruntu. Ilustracja świata – poza paletą UI.
shader_type canvas_item;

uniform sampler2D paint_map : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(1120.0, 630.0);
uniform float t_sec = 0.0;
uniform float duration = 2.0;
uniform float soft = 0.04;
uniform float wet_len = 0.34;
uniform float wet_gain = 0.5;
uniform bool fade_only = false;
uniform float fade = 1.0;
uniform vec4 ground : source_color = vec4(0.051, 0.047, 0.059, 1.0);
uniform vec2 tip_pos = vec2(-9999.0);
uniform vec2 tip_dir = vec2(1.0, 0.0);
uniform float tip_w = 200.0;
uniform float tip_a = 0.0;
uniform float tip_strength = 0.45;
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

// ciemne, rozmyte włosie za czołem pociągnięcia i miękki cień ręki
vec3 brush_tip(vec2 p, vec3 col) {
	if (tip_a <= 0.0) {
		return col;
	}
	vec2 d = p - tip_pos;
	float a = dot(d, tip_dir) / tip_w;
	float c = dot(d, vec2(-tip_dir.y, tip_dir.x)) / (tip_w * 0.5);
	float half_w = mix(0.92, 0.5, clamp(-a / 0.6, 0.0, 1.0));
	float len = 0.25 + 0.4 * vnoise(vec2(c * 26.0, 0.5));
	float body = smoothstep(0.03, -0.03, a) * smoothstep(-len - 0.12, -len, a);
	body *= smoothstep(half_w, half_w * 0.6, abs(c));
	float hair = smoothstep(0.25, 0.75, vnoise(vec2(c * 40.0, a * 3.0)));
	float shadow = smoothstep(1.1, 0.0, length(vec2(a + 0.55, c - 0.25) * vec2(0.9, 1.2)));
	return mix(col, tip_col.rgb, clamp(body * (0.25 + 0.5 * hair) + shadow * 0.22, 0.0, 0.75) * tip_a * tip_strength);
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
		float t0 = (floor(m.r * 255.0 + 0.5) * 16.0 + g_hi) / 4095.0 * duration;
		float sh = (g8 - g_hi * 16.0) / 15.0;
		float weave = vnoise(p * vec2(0.5, 0.05)) * 0.5 + vnoise(p * vec2(0.05, 0.5)) * 0.5;
		vec3 col = ground.rgb * (0.85 + 0.3 * weave);
		float a = smoothstep(t0, t0 + soft, t_sec);
		float wet = a * (1.0 - smoothstep(t0, t0 + wet_len, t_sec));
		vec3 paint = img.rgb * (1.0 + wet * wet_gain * (0.55 + 0.9 * (sh - 0.5))) + wet * 0.035 * vec3(0.85, 0.8, 0.95);
		col = brush_tip(p, mix(col, paint, a));
		COLOR = vec4(mix(col, img.rgb, smoothstep(duration - 0.22, duration, t_sec)), 1.0);
	}
}
