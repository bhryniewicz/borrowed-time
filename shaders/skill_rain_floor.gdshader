// Kałuże krwi na posadzce pod Maszynami: rosną z szumu, mają wypukły brzeg, kręgi od kropli i odbijają ścianę (gotowy
// obraz sceny nad nimi). ash = 1: matowe zaspy popiołu.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 rect_px = vec2(1401.0, 1080.0);  // rysowany prostokąt (px ekranu)
uniform vec2 screen_px = vec2(1920.0, 1080.0);
uniform float top_y = 0.0;
uniform float amount = 0.0;   // 0…1: ile posadzki zalane
uniform float rain = 0.0;     // kręgi
uniform float time_s = 0.0;
uniform float ash = 0.0;
uniform float seed = 0.0;
uniform vec4 c_deep : source_color;
uniform vec4 c_blood : source_color;
uniform vec4 c_hot : source_color;
uniform vec4 c_bone : source_color;
uniform vec4 c_soot : source_color;
uniform vec4 c_grey : source_color;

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

float level(vec2 q) {
	return fbm(q + seed) * 0.75 + fbm(q * 2.6 + seed * 2.0) * 0.25;
}

// krąg po kropli: jedna na kratkę, co chwilę w innym miejscu; zwraca nachylenie
vec2 ring(vec2 p, float cell, float rate, float sd) {
	vec2 id = floor(p / cell);
	float t = time_s * rate + hash(id + sd) * 7.0;
	float n = floor(t);
	float k = fract(t);
	vec2 mid = (0.3 + 0.4 * vec2(hash(id + n + sd), hash(id + n * 1.7 + sd + 4.0))) * cell;
	vec2 d = fract(p / cell) * cell - mid;
	float r = length(d);
	float w = (r - k * cell * 0.30) / 4.5;
	return d / max(r, 1.0) * sin(w * 1.6) * exp(-w * w * 0.5) * (1.0 - k) * step(hash(id - n), 0.75);
}

void fragment() {
	vec2 p = UV * rect_px;
	float y = p.y - top_y;
	float floor_m = smoothstep(385.0, 450.0, y);
	vec2 s = p * vec2(1.0, 1.9);
	vec2 q = s / 250.0;
	float h = level(q);
	float th = mix(0.86, 0.455, amount);
	float d = h - th + (floor_m - 1.0) * 0.4;
	if (d <= 0.0 || amount <= 0.0) {
		discard;
	}
	float e = 0.012;
	vec2 grad = vec2(level(q + vec2(e, 0.0)) - h, level(q + vec2(0.0, e)) - h) / e;
	if (ash > 0.5) {
		float lump = fbm(p / 9.0) * 0.6 + fbm(p / 34.0) * 0.6;
		vec3 a = mix(c_soot.rgb, c_grey.rgb, smoothstep(0.45, 0.95, lump) * 0.7);
		COLOR = vec4(a, smoothstep(0.0, 0.10, d) * 0.9);
	} else {
		float lip = 1.0 - smoothstep(0.0, 0.035, d);  // wypukły brzeg
		vec2 n = -grad * lip * 0.55;
		n += (ring(s, 74.0, 1.9, 2.0) + ring(s + 37.0, 118.0, 1.5, 8.0)) * rain * 0.55;
		n += (vec2(vn(s / 19.0 + time_s * 1.7), vn(s / 19.0 - time_s * 1.9)) - 0.5) * 0.22;
		vec2 up = vec2(p.x + n.x * 46.0, top_y + 395.0 - (y - 395.0) * 0.62 + n.y * 70.0);  // lustro ściany
		vec3 ref = textureLod(screen_tex, clamp(up / screen_px, vec2(0.0), vec2(1.0)), 0.0).rgb;
		float depth = smoothstep(0.0, 0.16, d);
		vec3 col = mix(c_blood.rgb * 0.46, c_deep.rgb * 0.42, depth);
		float shine = max(dot(ref, vec3(0.33)) - 0.07, 0.0);
		col += (shine * vec3(3.2, 0.75, 0.70) + ref * vec3(0.55, 0.12, 0.12)) * (0.35 + 0.65 * depth);
		float lit = dot(n, vec2(-0.55, -0.83));
		col += c_hot.rgb * clamp(lit, 0.0, 1.0) * 0.55 + c_bone.rgb * smoothstep(0.32, 0.62, lit) * 0.75;
		col *= 1.0 - 0.35 * clamp(-lit, 0.0, 1.0);
		COLOR = vec4(col, smoothstep(0.0, 0.007, d) * 0.97);
	}
}
