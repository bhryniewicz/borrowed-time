// Wygrane v2 – dym / pył z przewijanego szumu (prostokąt; kształt = miękka elipsa). Barwy z uniformów (tokeny Pal).
shader_type canvas_item;

uniform vec4 c_a : source_color;
uniform vec4 c_b : source_color;
uniform float t = 0.0;          // czas pokazu (s) – deterministyczny, z osi pociągnięcia
uniform float amount = 0.0;
uniform float rise = 0.06;      // przesuw szumu w górę (UV/s)
uniform float scale = 3.0;
uniform float seed = 0.0;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.02 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = UV * vec2(scale * 2.0, scale) + vec2(seed, seed * 0.37);
	float n = fbm(p + vec2(t * 0.05, t * rise * scale));
	float n2 = fbm(p * 0.6 - vec2(t * 0.03, t * rise * 0.5 * scale));
	float d = smoothstep(0.35, 0.85, n * 0.6 + n2 * 0.5);
	vec2 c = (UV - 0.5) * 2.0;
	float mask = clamp(1.0 - dot(c, c), 0.0, 1.0);
	mask *= mask;
	vec3 col = mix(c_b.rgb, c_a.rgb, smoothstep(0.3, 0.9, n));
	COLOR = vec4(col, d * mask * amount * COLOR.a);
}
