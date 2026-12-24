// Mokra Maszyna: bryła narysowana jeszcze raz na swoim miejscu, a z niej tylko spływająca krew i blik na krawędziach.
// Alfa rysowania = siła. ash = 1: popiół osiada na górnych krawędziach.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform float time_s = 0.0;
uniform float ash = 0.0;
uniform vec4 c_blood : source_color;
uniform vec4 c_deep : source_color;
uniform vec4 c_shine : source_color;
uniform vec4 c_grey : source_color;
varying float k;
varying vec2 at_px;

void vertex() {
	k = COLOR.a;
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
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 t = texture(TEXTURE, UV);
	vec4 up = texture(TEXTURE, UV - vec2(0.0, px.y));
	vec4 lf = texture(TEXTURE, UV - vec2(px.x, 0.0));
	vec3 w = vec3(0.299, 0.587, 0.114);
	float g = dot(t.rgb, w) * t.a;
	float top = clamp(t.a - up.a, 0.0, 1.0);
	float edge = clamp((g - dot(up.rgb, w) * up.a) * 3.0, 0.0, 1.0) + clamp((g - dot(lf.rgb, w) * lf.a) * 1.5, 0.0, 1.0);
	vec2 q = floor(at_px / 3.0);  // spływa w pikselach świata
	float run = smoothstep(0.50, 0.72, vn(vec2(q.x * 0.55, q.y * 0.09 - time_s * 3.2)) * 0.7 + vn(vec2(q.x * 0.21, 7.0)) * 0.45);
	float sheen = 0.5 + 0.8 * vn(vec2(q.x * 0.4, q.y * 0.25 - time_s * 7.0));
	if (ash > 0.5) {
		float a = clamp(top + edge * 0.35, 0.0, 1.0) * t.a * k;
		COLOR = vec4(c_grey.rgb * a, a);
	} else {
		float a = run * 0.80 * t.a * k;
		vec3 c = mix(c_deep.rgb, c_blood.rgb, 0.35 + 0.65 * clamp(g * 2.0, 0.0, 1.0)) * a;
		c += c_shine.rgb * clamp(edge + top * 0.8, 0.0, 1.2) * sheen * t.a * k * 0.75;
		COLOR = vec4(c, a);
	}
}
