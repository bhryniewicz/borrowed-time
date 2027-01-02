// Dym za bossem (2.01.2027, scripts/ui/boss_mist.gd): kłęby liczone w skrypcie, zlane w jedną chmurę – trzy płaskie
// tony i jeden kontur, bez szumu i rastra. Każdy kłąb ma na boku mniejszy; z wiekiem odsuwają się od siebie i bledną.
shader_type canvas_item;

const int MAX = 40;

uniform vec4 c_shade : source_color; // kontur
uniform vec4 c_body : source_color; // środek; cień liczony z nich dwóch
uniform vec4 c_light : source_color;
uniform vec2 size_px = vec2(400.0);
uniform vec2 feet = vec2(200.0, 380.0); // stopy bossa w kadrze
uniform vec4 puffs[MAX]; // x, y od stóp, promień, wiek 0–1
uniform float alpha : hint_range(0.0, 1.0) = 0.7;
uniform float line_px = 3.0;
uniform float tone_px = 12.0; // szerokość pasa światła i cienia
uniform float fade_from : hint_range(0.0, 1.0) = 0.6; // od tego wieku kłąb blednie
uniform float gone : hint_range(0.0, 1.0) = 0.0;

float h1(float k) {
	return fract(sin(k * 12.9898) * 43758.5453);
}

// x – odległość od brzegu dymu (ujemna w środku), y – krycie najmocniejszego kłębu w tym miejscu.
vec2 cloud(vec2 p) {
	float d = 1e4;
	float a = 0.0;
	for (int i = 0; i < MAX; i++) {
		vec4 b = puffs[i];
		if (b.z < line_px) {
			continue;
		}
		float turn = h1(float(i)) * TAU;
		vec2 side = vec2(cos(turn), 0.7 * sin(turn)) * b.z * mix(0.75, 1.25, b.w);
		float e = min(length(p - b.xy) - b.z, length(p - b.xy - side) - b.z * 0.62);
		d = min(d, e);
		a = max(a, (1.0 - smoothstep(fade_from, 1.0, b.w)) * (1.0 - smoothstep(line_px - 0.8, line_px + 0.8, e)));
	}
	return vec2(d, a);
}

void fragment() {
	vec2 p = UV * size_px - feet;
	vec2 c = cloud(p);
	if (c.y <= 0.0) {
		COLOR = vec4(0.0);
	} else {
		float dark = smoothstep(-0.8, 0.8, cloud(p + vec2(0.55, 1.0) * tone_px).x);
		float lit = smoothstep(-0.8, 0.8, cloud(p - vec2(0.42, 0.7) * tone_px).x);
		vec3 col = mix(c_body.rgb, mix(c_shade.rgb, c_body.rgb, 0.5), dark);
		col = mix(col, c_light.rgb, lit);
		col = mix(col, c_shade.rgb, smoothstep(-0.8, 0.8, c.x));
		COLOR = vec4(col, c.y * alpha * (1.0 - gone) * COLOR.a);
	}
}
