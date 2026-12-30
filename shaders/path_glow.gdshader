// Świetlna trasa stworów (29.12.2026, scripts/ui/roads/path_glow.gd): cienka neonowa nić wzdłuż łamanej i miękka
// poświata na kamieniu. Kierunek marszu pokazuje samo mienienie: dwie warstwy fal jasności płyną wzdłuż drogi, drobna
// dwa razy szybciej. Wierzchołki w px prostokąta węzła. `flow` – ile px fale już przepłynęły; wszystko powtarza się co
// `loop_len`, więc obchód nie ma szwu, a wejście wpływa w niego bez skoku.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

const int MAX_POINTS = 24;

uniform vec2 pts[MAX_POINTS];
uniform float at[MAX_POINTS];
uniform int count = 0;
uniform vec2 rect_px;
uniform float loop_len = 1000.0;
uniform float flow = 0.0;
uniform vec4 tint : source_color;
uniform vec4 core : source_color;
uniform float level = 0.0;
uniform float core_w = 1.2; // szerokość nici, px
uniform float near_w = 5.0; // zasięg żaru tuż przy nici, px
uniform float near = 0.5;
uniform float halo_w = 44.0; // poświata na kamieniu
uniform float halo = 0.3;
uniform float shade = 0.15; // krycie poświaty (0 – samo dodane światło)
uniform float wave_px = 260.0; // długość fali jasności
uniform float spark_px = 60.0; // długość drobnego iskrzenia
uniform float shimmer = 0.7; // siła mienienia; 0 – świeci równo
uniform float mouth = 0.0; // rozbieg przy wylocie, px
uniform float join = 0.0; // wygaszenie przy obchodzie, px

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// szum 0–1 wzdłuż drogi, zamknięty w kółko co `loop_len`
float ring_noise(float u, float cell, float seed) {
	float n = max(1.0, round(loop_len / cell));
	float x = u / loop_len * n;
	float f = fract(x);
	return mix(hash(vec2(mod(floor(x), n), seed)), hash(vec2(mod(floor(x) + 1.0, n), seed)), f * f * (3.0 - 2.0 * f));
}

// światło jednego miejsca drogi: x – barwa, y – jasna nić, z – krycie
vec3 light_at(float d, float along) {
	float wave = smoothstep(0.15, 0.85, ring_noise(along - flow, wave_px, 7.0));
	float spark = smoothstep(0.2, 0.9, ring_noise(along - flow * 2.0, spark_px, 31.0));
	float gleam = wave * 0.6 + spark * (0.15 + wave * 0.25);
	float lit = 1.0 + shimmer * (gleam * 2.0 - 1.0); // średnio ok. 1

	float thread = clamp(core_w * 0.5 + 0.5 - d, 0.0, 1.0) * min(lit, 1.4);
	float fade = 1.0 - smoothstep(halo_w * 0.5, halo_w, d);
	float close = exp(-d / near_w) * near * lit;
	float wide = exp(-3.5 * d * d / (halo_w * halo_w)) * halo * mix(1.0, lit, 0.6);
	float light = (close + wide) * fade;
	float white = clamp(thread * 0.8, 0.0, 1.0);
	return vec3(light, white, max(light * shade, white));
}

void fragment() {
	vec2 p = UV * rect_px - 0.5; // nić leży na środku piksela: prosta ma 1 px, nie dwa półjasne
	// najbliższy odcinek i drugi najbliższy, który z nim nie sąsiaduje (obchód krzyżuje się sam ze sobą)
	vec2 near_d = vec2(1e6);
	vec2 along = vec2(0.0);
	ivec2 who = ivec2(-9);
	for (int i = 1; i < count; i++) {
		vec2 a = pts[i - 1];
		vec2 ab = pts[i] - a;
		float len = max(length(ab), 0.001);
		vec2 dir = ab / len;
		float t = clamp(dot(p - a, dir), 0.0, len);
		float d = distance(p, a + dir * t);
		if (d < near_d.x) {
			if (abs(i - who.x) > 1) {
				near_d.y = near_d.x;
				along.y = along.x;
				who.y = who.x;
			}
			near_d.x = d;
			along.x = at[i - 1] + t;
			who.x = i;
		} else if (d < near_d.y && abs(i - who.x) > 1) {
			near_d.y = d;
			along.y = at[i - 1] + t;
			who.y = i;
		}
	}
	if (near_d.x > halo_w) {
		discard;
	}
	vec3 l = light_at(near_d.x, along.x);
	int w = who.y;
	if (near_d.y < halo_w && w > 0 && abs(w - who.x) > 1 && abs(w - who.x) < count - 2) {
		l = max(l, light_at(near_d.y, along.y));
	}

	float ends = 1.0;
	if (mouth > 0.0) {
		ends *= smoothstep(0.0, mouth, along.x - at[0]);
	}
	if (join > 0.0) {
		ends *= smoothstep(0.0, join, at[count - 1] - along.x);
	}
	float power = level * ends;
	vec3 c = tint.rgb * l.x * (1.0 - l.y * 0.65) + core.rgb * l.y;
	COLOR = vec4(c * power, clamp(l.z, 0.0, 1.0) * power);
}
