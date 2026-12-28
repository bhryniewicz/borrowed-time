// Zegar Pana Nadgodziny na posadzce (scripts/ui/boss_fx/overtime.gd): malowana tarcza rzucona światłem pod bossa
// (elipsa 2:1), wskazówka ze stanu, pole między nią a dwunastą, fala bicia na zewnątrz i kręgi ściągane do środka, gdy
// boss zwalnia. Światło dodaje się do obrazu; barwy z ilustracji bossa, nie z palety UI.
shader_type canvas_item;
render_mode blend_add;

uniform sampler2D dial : filter_linear_mipmap, repeat_disable;
uniform sampler2D hand : filter_linear_mipmap, repeat_disable;
uniform float turn = 0.0;   // 0–1, 1 = dwunasta
uniform float warn = 0.0;   // 0–1, bicie coraz bliżej
uniform float power = 1.0;
uniform float wave = 1.0;   // fala bicia: promień 0–1, 1 = nie ma
uniform float pull = -1.0;  // krąg do środka: faza 0–1, < 0 = nie ma
uniform float reach = 0.62; // promień tarczy w kadrze
uniform vec4 cold : source_color = vec4(0.42, 0.56, 0.96, 1.0);
uniform vec4 pale : source_color = vec4(0.72, 0.84, 1.0, 1.0);
uniform vec4 dusk : source_color = vec4(0.62, 0.36, 0.72, 1.0);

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

vec4 cut(sampler2D t, vec2 q) {
	vec2 uv = q * 0.5 + 0.5;
	vec4 c = textureLod(t, uv, 0.0);
	return any(greaterThan(abs(q), vec2(1.0))) ? vec4(0.0) : c;
}

float ring(vec2 p, float at, float w) {
	float r = length(p);
	vec2 d = p / max(r, 0.001);
	float rough = (vnoise(d * 6.0 + 3.0) - 0.5) * 0.07 + (vnoise(d * 19.0 + r * 8.0) - 0.5) * 0.03;
	float dry = smoothstep(0.15, 0.6, vnoise(d * 12.0 + r * 20.0) + 0.3);
	return smoothstep(w, w * 0.1, abs(r + rough - at)) * dry;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = p / reach;
	float r = length(q);
	float a = turn * TAU;
	vec4 d = cut(dial, q);
	vec2 h = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a));
	vec4 n = cut(hand, h);
	float at = fract(atan(q.x, -q.y) / TAU + 1.0);
	float ahead = step(turn, at) * smoothstep(0.88, 0.82, r) * smoothstep(0.05, 0.3, r);
	float body = max(d.r, max(d.g, d.b)) * d.a;
	float grain = 0.75 + 0.5 * vnoise(p * vec2(9.0, 14.0));
	vec3 col = mix(cold.rgb, pale.rgb, body) * (body * body * 1.05 + body * 0.14);
	col += pale.rgb * n.a * n.b * 0.9;
	col += mix(cold.rgb, dusk.rgb, warn) * ahead * mix(0.05, 0.42, warn);
	col *= power * grain * (0.8 + 0.7 * warn);
	col += cold.rgb * pow(max(0.0, 1.0 - length(p)), 2.0) * 0.16 * power;
	if (wave < 1.0) {
		float k = 1.0 - wave;
		col += pale.rgb * ring(p, wave * 0.94, 0.07) * k * 0.8;
		col += cold.rgb * ring(p, wave * 0.94 - 0.13, 0.04) * k * 0.8;
		col += pale.rgb * d.a * k * k * k * 0.5;
	}
	if (pull >= 0.0) {
		for (int i = 0; i < 2; i++) {
			float s = fract(pull + float(i) * 0.5);
			col += cold.rgb * ring(p, (1.0 - s) * 0.92, 0.035) * sin(s * PI) * 0.8;
		}
	}
	COLOR = vec4(col, 1.0);
}
