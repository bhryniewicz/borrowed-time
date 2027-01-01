shader_type canvas_item;
// Intro: wir ssawki – stożek od lejka (UV.x = 0) do demona; trzy płaskie tony jak w macie, bez gradientu połysku.
uniform vec2 box = vec2(800.0, 760.0);
uniform float clock = 0.0;
uniform float power = 0.0;
uniform vec4 deep : source_color;
uniform vec4 mid : source_color;
uniform vec4 lite : source_color;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float a = UV.x, b = (UV.y - 0.5) * box.y;
	float rad = mix(74.0, box.y * 0.48, pow(a, 0.9)), r = b / rad;
	float body = smoothstep(1.0, 0.94, abs(r) + 0.05 * sin(a * 21.0 + clock * 9.0));
	float th = asin(clamp(r, -1.0, 1.0)), v = 0.0;
	for (int k = 0; k < 2; k++) {  // przednia i tylna ściana stożka
		float s = k == 0 ? 1.0 : -1.0, q = th * s + (k == 0 ? 0.0 : 3.1416) + log(a + 0.12) * 4.2 + clock * 10.0;
		vec2 c = vec2(cos(q), sin(q));
		float w = vn(c * 1.7 + vec2(a * 2.2 + clock * 1.1, 3.0)) * 0.65 + 0.35 * vn(c * 3.9 + vec2(a * 5.0 + clock * 2.6, 9.0));
		v = max(v, w * (k == 0 ? 1.0 : 0.82));
	}
	float t1 = smoothstep(0.50, 0.54, v), t2 = smoothstep(0.62, 0.66, v), t3 = smoothstep(0.74, 0.77, v);
	vec3 col = mix(mix(deep.rgb, mid.rgb, t2), lite.rgb, t3);
	float al = (0.16 + 0.34 * t1 + 0.25 * t2 + 0.2 * t3) * body * smoothstep(1.0, 0.55, a) * smoothstep(0.0, 0.03, a);
	COLOR = vec4(col, al * power);
}
