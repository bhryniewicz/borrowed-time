// Fala dźwięku dzwonu (scripts/ui/boss_fx/bell_bailiff.gd): malowany krąg na posadzce (elipsa 2:1), postrzępiony jak
// pociągnięcie pędzla, za nim dwa cieńsze; `core` – miękkie światło w środku. Światło dodaje się do obrazu.
// Barwy są z ilustracji bossa (fiolet szaty, róż sztandaru), nie z palety UI.
shader_type canvas_item;
render_mode blend_add;

uniform float u = 0.0;      // promień czoła 0–1
uniform float power = 1.0;  // siła kręgów
uniform float core = 0.0;   // siła światła w środku
uniform float seed = 0.0;
uniform vec4 cold : source_color = vec4(0.27, 0.19, 0.40, 1.0);
uniform vec4 warm : source_color = vec4(0.56, 0.38, 0.46, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 w = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), w.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), w.x), w.y);
}

float ring(vec2 p, float at, float w, float k) {
	float r = length(p);
	vec2 d = p / max(r, 0.001);
	float rough = vnoise(d * 5.0 + seed + k) - 0.5 + (vnoise(d * 17.0 + r * 9.0 + k) - 0.5) * 0.5;
	float e = abs(r + rough * 0.075 - at);
	float dry = smoothstep(0.20, 0.75, vnoise(d * 9.0 + vec2(r * 22.0, seed + k * 3.0)) + 0.12);
	return at > 0.02 ? smoothstep(w, w * 0.15, e) * dry : 0.0;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float fade = power * (1.0 - smoothstep(0.55, 1.0, u));
	float a = ring(p, u * 0.92, 0.055, 0.0);
	float b = ring(p, u * 0.92 - 0.11, 0.032, 4.0) * 0.6;
	float c = ring(p, u * 0.92 - 0.20, 0.022, 9.0) * 0.4;
	float veil = smoothstep(u * 0.92, 0.0, length(p)) * step(length(p), u * 0.92) * 0.10;
	float light = pow(max(0.0, 1.0 - length(p)), 2.0) * (0.75 + 0.5 * vnoise(p * 6.0 + seed));
	vec3 col = mix(cold.rgb, warm.rgb, a * a) * (a + b + c + veil) * fade + mix(cold.rgb, warm.rgb, light) * light * core;
	COLOR = vec4(col, 1.0);
}
