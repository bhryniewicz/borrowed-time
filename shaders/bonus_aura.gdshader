// Tło wejścia w bonus na polu gry: przed uderzeniem – smugi ściągane do środka i rosnący cień stempla; po nim – pętla:
// snopy światła spod odcisku, dym nisko nad posadzką, ciemna plama pod tuszem (czytelność). Barwy z palety.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform vec2 rect_px = vec2(1401.0, 1080.0);
uniform vec2 center_px = vec2(700.0, 470.0);
uniform vec2 box = vec2(4.3, 2.12);  // połowa odcisku (100 px = 1)
uniform float tilt = 0.0;  // obrót odcisku (rad)
uniform float roundness = 0.0;  // 1 – koło (pieczęć)
uniform float time = 0.0;
uniform float charge = 0.0;  // 0…1 przed uderzeniem
uniform float shadow = 0.0;  // 0…1 cień spadającego stempla
uniform float core = 0.0;  // 0…1 światło w szczelinach pieczęci
uniform float power = 0.0;  // pętla po wybuchu
uniform float scorch = 0.0;  // plama pod odciskiem
uniform vec4 c_dark : source_color;
uniform vec4 c_violet : source_color;
uniform vec4 c_scab : source_color;
uniform vec4 c_blood : source_color;
uniform vec4 c_alarm : source_color;
uniform vec4 c_bone : source_color;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float n2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return (n2(p) * 0.5 + n2(p * 2.03 + 7.1) * 0.27 + n2(p * 4.1 + 3.3) * 0.15 + n2(p * 8.3) * 0.08);
}

float sdf(vec2 p) {
	vec2 q = abs(p) - box;
	return mix(length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0), length(p) - box.x, roundness);
}

void fragment() {
	vec2 p = (UV * rect_px - center_px) / 100.0;
	float l = length(p);
	vec2 dir = p / max(l, 0.001);
	float ct = cos(tilt);
	float st = sin(tilt);
	float d = sdf(vec2(ct * p.x + st * p.y, ct * p.y - st * p.x));
	float brush = fbm(p * vec2(1.7, 2.3) + 4.0) - 0.5;  // nierówny brzeg pędzla
	// --- snopy: dwa wachlarze obracają się przeciwnie
	mat2 r1 = mat2(vec2(cos(time * 0.05), sin(time * 0.05)), vec2(-sin(time * 0.05), cos(time * 0.05)));
	vec2 a1 = r1 * dir;
	vec2 a2 = dir * r1;
	float fan = n2(a1 * 5.5 + 13.0) * 0.42 + n2(a2 * 15.0 + 41.0) * 0.36 + n2(a1 * 37.0 + 77.0) * 0.22;
	float beam = smoothstep(0.46, 0.78, fan + brush * 0.08);
	float breath = 0.90 + 0.10 * sin(time * 2.1);
	float reach = (2.2 + 11.0 * fan * fan) * breath;
	float heat = (beam * 0.62 + 0.05) * smoothstep(0.15, 1.1, d + brush * 0.6) * pow(smoothstep(reach, 0.0, d), 1.5) * power;
	heat += 0.17 * exp(-abs(d - 0.45) * 1.9) * power * breath;  // żar na brzegu odcisku
	// --- przed uderzeniem: smugi biegną do środka, coraz szybciej
	float cell = atan(p.y, p.x) / TAU * 150.0;
	float id = floor(cell);
	float ph = fract(h2(vec2(id, 3.0)) + charge * (1.3 + h2(vec2(id, 5.0))));
	float head = mix(8.5, 0.6, ph * ph);
	float streak = smoothstep(0.5, 0.0, abs(fract(cell) - 0.5) * (1.0 + 14.0 / max(l, 0.5) * 0.15) * 1.6)
		* smoothstep(head, head + 0.05, l) * smoothstep(head + 0.5 + 2.6 * ph, head, l);
	heat += streak * step(0.62, h2(vec2(id, 9.0))) * smoothstep(0.0, 0.25, charge) * 0.8 * step(power, 0.0);
	heat += core * 2.6 * smoothstep(0.35, -0.5, d) + core * 0.9 * exp(-max(d, 0.0) * 1.1);
	// --- cień stempla: rośnie i twardnieje
	float sd = d + (1.0 - shadow) * 1.6 + brush * (1.6 - 1.2 * shadow);
	float soft = 2.6 - 2.2 * shadow;
	float dark = smoothstep(soft, -soft * 0.6, sd) * smoothstep(0.0, 0.35, shadow) * 0.95;
	heat += exp(-max(sd, 0.0) * 1.3) * (1.0 - dark) * pow(shadow, 3.0) * 0.30;
	dark = max(dark, scorch * smoothstep(1.5, -0.1, d + brush * 1.6) * 0.92);
	// --- dym nisko
	float s = fbm(vec2(p.x * 0.45 - time * 0.12, p.y * 0.8 + time * 0.07) + fbm(p * 0.5 + time * 0.05) * 1.3);
	float sm = smoothstep(0.42, 0.75, s) * smoothstep(-1.0, 3.6, p.y) * power * smoothstep(-0.2, 1.2, d);
	vec3 smoke = mix(c_violet.rgb, c_scab.rgb, smoothstep(0.5, 0.0, abs(p.x) * 0.09 + (p.y - 3.0) * 0.12));
	vec3 fire = mix(c_scab.rgb * smoothstep(0.0, 0.16, heat), c_blood.rgb, smoothstep(0.12, 0.42, heat));
	fire = mix(fire, c_alarm.rgb, smoothstep(0.42, 0.9, heat));
	fire = mix(fire, c_bone.rgb, smoothstep(1.0, 1.9, heat));
	float fa = smoothstep(0.0, 0.7, heat);
	vec3 col = c_dark.rgb * dark;
	float a = dark;
	col = mix(col, smoke, sm * 0.38);
	a = mix(a, 1.0, sm * 0.38);
	col = col * (1.0 - fa) + fire * mix(0.8, 1.0, fa);
	COLOR = vec4(min(col, vec3(1.0)), clamp(a * (1.0 - fa) + fa, 0.0, 1.0)) * COLOR.a;
}
