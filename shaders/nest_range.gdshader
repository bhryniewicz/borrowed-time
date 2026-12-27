// Zasięg pułapki przy stawianiu (scripts/ui/nests/place_mode.gd): prostokąt całej posadzki, środek zostaje jasny,
// poza kołem posadzka przygasa, a brzeg to malowana obręcz o nierównej grubości. `radius` 0 = cała sala (samo lekkie
// rozjaśnienie bez koła). Barwy z Pal.
shader_type canvas_item;

uniform vec2 rect_px = vec2(1548.0, 1080.0);
uniform vec2 center_px = vec2(700.0, 700.0);
uniform float radius = 0.0;
uniform vec4 shade : source_color = vec4(0.05, 0.05, 0.06, 1.0);
uniform vec4 rim : source_color = vec4(0.78, 0.62, 0.32, 1.0);
uniform float power = 1.0;     // 0…1 – wejście i zejście
uniform float dim = 0.5;       // przygaszenie poza kołem
uniform float rim_a = 0.6;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = UV * rect_px;
	vec2 d = p - center_px;
	float n = vnoise(p / 34.0) * 0.6 + vnoise(p / 9.0) * 0.4;
	float edge = length(d) - radius;
	float outside = smoothstep(-2.0, 26.0, edge + (n - 0.5) * 12.0) * dim;
	float w = 2.2 + 3.2 * vnoise(d / 60.0 + 7.0);              // pociągnięcie pędzla raz grubsze, raz cieńsze
	float line = smoothstep(w + 1.4, w - 1.4, abs(edge)) * (0.55 + 0.45 * n);
	float glow = exp(-max(-edge, 0.0) / 26.0) * step(edge, 0.0) * 0.22;
	float r = max(line, glow) * rim_a;
	if (radius <= 0.0) {
		outside = 0.0;
		r = 0.0;
	}
	float a = r + outside * (1.0 - r);
	COLOR = vec4(mix(shade.rgb, rim.rgb, r / max(a, 0.001)), a * power);
}
