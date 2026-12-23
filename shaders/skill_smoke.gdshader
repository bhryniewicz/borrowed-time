// Dym nad miejscem uderzenia. Kanały rysowania: R = wiek 0…1, G = ziarno, B = podświetlenie wyładowaniem, A = siła.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 c_smoke : source_color;
uniform vec4 c_lit : source_color;
varying vec4 k;

void vertex() {
	k = COLOR;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vn(p);
		p = p * 2.03 + 3.7;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float up = 1.0 - UV.y;  // 0 przy posadzce
	vec2 q = vec2(UV.x * 2.2, UV.y * 3.2 + k.r * 2.6) + k.g * 47.0;
	float sway = (fbm(q * 0.7) - 0.47) * 0.75 * up;
	float w = mix(0.10, 0.42, up) * (0.7 + 0.5 * k.r);
	float x = (UV.x - 0.5 + sway) / w;
	float body = exp(-x * x * 2.2);
	float reach = smoothstep(0.0, 0.18, 0.25 + k.r * 1.3 - up) * smoothstep(0.0, 0.07, up) * smoothstep(1.0, 0.72, up);
	float n = smoothstep(0.30, 0.72, fbm(q * 1.6 + vec2(sway * 3.0, 0.0)));
	float a = body * reach * n * k.a * smoothstep(0.0, 0.10, k.r) * pow(1.0 - k.r, 1.3);
	COLOR = vec4(mix(c_smoke.rgb, c_lit.rgb, clamp(k.b * (1.0 - up * 0.6), 0.0, 1.0)), a);
}
