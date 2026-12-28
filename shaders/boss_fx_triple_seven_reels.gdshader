// Trzy bębny automatu bossa 7 (scripts/ui/boss_fx/triple_seven.gd): świecący czerwony papier na walcu, symbole ze
// wspólnego paska (3 jeden pod drugim), każdy bęben ma własny obrót i rozmycie. Barwy z ilustracji bossa.
shader_type canvas_item;

uniform sampler2D strip : filter_linear_mipmap, repeat_disable;
uniform vec3 turn = vec3(0.0);  // symbol w środku okna: 0 moneta, 1 młot, 2 siódemka; ułamki w ruchu
uniform vec3 blur = vec3(0.0);  // rozmycie w symbolach
uniform float heat = 0.0;       // 0–1, wynik coraz bliżej
uniform float dead = 0.0;       // 1 = wynik unieważniony
uniform vec4 paper : source_color = vec4(0.62, 0.07, 0.11, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.34, 0.27, 1.0);
const vec3 MID = vec3(0.153, 0.5, 0.847);
const float HALF = 0.158;

vec4 symbol(vec2 at) {
	float row = mod(floor(at.y), 3.0);
	return textureLod(strip, vec2(at.x, (row + clamp(fract(at.y), 0.02, 0.98)) / 3.0), 0.6);
}

void fragment() {
	int i = UV.x < 0.327 ? 0 : (UV.x < 0.673 ? 1 : 2);
	float x = (UV.x - MID[i]) / HALF * 0.5 + 0.5;
	float v = UV.y * 2.0 - 1.0;
	float round_v = asin(clamp(v * 0.96, -1.0, 1.0)) / 1.5708;
	vec4 s = vec4(0.0);
	for (int k = 0; k < 7; k++) {
		s += symbol(vec2(x, round_v * 1.12 + 0.5 + turn[i] + blur[i] * (float(k) - 3.0) / 3.0)) / 7.0;
	}
	float shade = sqrt(max(0.0, 1.0 - v * v * 0.93));
	float rim = smoothstep(0.0, 0.09, x) * smoothstep(1.0, 0.91, x);
	vec3 base = mix(paper.rgb, ember.rgb, 0.10 + 0.38 * heat * exp(-v * v * 3.0) + 0.08 * sin(UV.x * 61.0) * sin(UV.y * 23.0));
	vec3 col = mix(base, s.rgb / max(s.a, 0.01), s.a) * (0.18 + 0.86 * shade) * (0.45 + 0.55 * rim);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.45, 0.25))) * vec3(0.72, 0.68, 0.76), dead);
	COLOR = vec4(col, COLOR.a);
}
