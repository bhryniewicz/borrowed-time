// Tusz stempla: nierówny docisk i wyszczerbione brzegi (szum w układzie pieczątki, kostka 3 px).
shader_type canvas_item;
render_mode unshaded;

uniform float wear = 0.5;
varying vec2 at_px;

void vertex() {
	at_px = VERTEX;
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
	for (int i = 0; i < 5; i++) {
		v += a * vn(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 3.7;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 q = floor(at_px / 3.0);
	float ink = fbm(q / 26.0 + 5.0) * 0.75 + hash(q) * 0.30;
	COLOR.a *= mix(0.16, 1.0, smoothstep(wear - 0.09, wear + 0.02, ink));
}
