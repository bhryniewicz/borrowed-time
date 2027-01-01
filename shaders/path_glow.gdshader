// Świetlna trasa stworów (29.12.2026, scripts/ui/roads/path_glow.gd): cienka neonowa nić wzdłuż drogi stworów i miękka
// poświata na kamieniu. Kierunek marszu pokazuje samo mienienie: dwie warstwy fal jasności płyną wzdłuż drogi, drobna
// dwa razy szybciej. Punkty w px węzła; siatkę kratek daje
// road_strip.gd, UV to miejsce w px, a kolor wierzchołka – dwa zakresy odcinków, które do kratki sięgają. `plain` – sama
// szara linia fali, bez poświaty i ruchu. `flow` – ile px fale już przepłynęły; wszystko powtarza się co
// `loop_len`, więc obchód nie ma szwu, a wejście wpływa w niego bez skoku.
// `sharp` – droga kanciasta: bierze najjaśniejsze z bliskich odcinków, więc na narożu światło się nie dodaje ani nie
// rwie; wejście odejmuje to, co w tym miejscu daje już obchód (`rim`), i dochodzi do niego pełną nicią.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

const int MAX_POINTS = 256;

uniform vec4 pts[MAX_POINTS]; // x, y, przebyta droga, siła poświaty (gaśnie, gdy wejście zbliża się do obchodu)
uniform int count = 0;
uniform int rim = 0; // ile odcinków sąsiedniej wstęgi leży w `pts` za punktem `count` (pary końców)
uniform bool sharp = false;
uniform bool plain = false;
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
vec3 light_at(float d, float along, float glow) {
	float wave = smoothstep(0.15, 0.85, ring_noise(along - flow, wave_px, 7.0));
	float spark = smoothstep(0.2, 0.9, ring_noise(along - flow * 2.0, spark_px, 31.0));
	float gleam = wave * 0.6 + spark * (0.15 + wave * 0.25);
	float lit = 1.0 + shimmer * (gleam * 2.0 - 1.0); // średnio ok. 1

	float thread = clamp(core_w * 0.5 + 0.5 - d, 0.0, 1.0) * min(lit, 1.4);
	float fade = 1.0 - smoothstep(halo_w * 0.5, halo_w, d);
	float close = exp(-d / near_w) * near * lit;
	float wide = exp(-3.5 * d * d / (halo_w * halo_w)) * halo * mix(1.0, lit, 0.6);
	float light = (close + wide) * fade * glow;
	float white = clamp(thread * 0.8, 0.0, 1.0);
	return vec3(light, white, max(light * shade, white));
}

varying flat vec4 spans;

void vertex() {
	spans = COLOR;
}

// odległość między dwoma miejscami drogi, także przez szew obchodu
float apart(float a, float b) {
	return abs(mod(a - b + loop_len * 0.5, loop_len) - loop_len * 0.5);
}

// kanciasta: światło albo krycie farby (`plain`, w x) od jednego odcinka
vec3 segment_at(vec2 p, vec4 a, vec4 b, float from) {
	vec4 ab = b - a;
	float t = clamp(dot(p - a.xy, ab.xy) / max(dot(ab.xy, ab.xy), 0.0001), 0.0, 1.0);
	float d = distance(p, a.xy + ab.xy * t);
	if (plain) {
		return vec3(clamp(core_w * 0.5 + 0.5 - d, 0.0, 1.0), 0.0, 0.0);
	}
	if (d > halo_w) {
		return vec3(0.0);
	}
	float along = a.z + ab.z * t;
	return light_at(d, along, 1.0) * (mouth > 0.0 ? smoothstep(0.0, mouth, along - from) : 1.0);
}

vec3 sharp_at(vec2 p, int first, int total, ivec4 r) {
	vec3 mine = vec3(0.0);
	for (int j = 0; j < total; j++) {
		int i = j < first ? r.x + j : r.z + j - first;
		mine = max(mine, segment_at(p, pts[i - 1], pts[i], pts[0].z));
	}
	vec3 theirs = vec3(0.0);
	for (int j = 0; j < rim; j++) {
		theirs = max(theirs, segment_at(p, pts[count + j * 2], pts[count + j * 2 + 1], -1e6));
	}
	return max(mine - theirs, vec3(0.0));
}

void fragment() {
	vec2 p = UV - 0.5; // nić leży na środku piksela: prosta ma 1 px, nie dwa półjasne
	ivec4 r = ivec4(round(spans));
	int first = r.y - r.x + 1;
	int total = min(first + max(r.w - r.z + 1, 0), count);
	vec3 edgy = sharp ? sharp_at(p, first, total, r) : vec3(0.0);
	// najbliższe miejsce i drugie, dalekie od niego po drodze (obchód krzyżuje się sam ze sobą): d², droga, poświata
	vec3 best = vec3(1e9, 0.0, 0.0);
	vec3 other = vec3(1e9, 0.0, 0.0);
	for (int j = 0; j < (sharp ? 0 : total); j++) {
		int i = j < first ? r.x + j : r.z + j - first;
		vec4 a = pts[i - 1];
		vec4 ab = pts[i] - a;
		vec2 ap = p - a.xy;
		float t = clamp(dot(ap, ab.xy) / max(dot(ab.xy, ab.xy), 0.0001), 0.0, 1.0);
		vec2 off = ap - ab.xy * t;
		vec3 here = vec3(dot(off, off), a.z + ab.z * t, a.w + ab.w * t);
		if (here.x < best.x) {
			if (apart(here.y, best.y) > halo_w * 2.0) {
				other = best;
			}
			best = here;
		} else if (here.x < other.x && apart(here.y, best.y) > halo_w * 2.0) {
			other = here;
		}
	}
	float d = sqrt(best.x);
	if (plain) {
		COLOR = vec4(tint.rgb, 1.0) * (sharp ? edgy.x : clamp(core_w * 0.5 + 0.5 - d, 0.0, 1.0)) * tint.a * level;
	} else {
		if (!sharp && d > halo_w) {
			discard;
		}
		vec3 l = sharp ? edgy : light_at(d, best.y, best.z);
		if (other.x < halo_w * halo_w) {
			l = max(l, light_at(sqrt(other.x), other.y, other.z));
		}
		float ends = 1.0;
		if (mouth > 0.0 && !sharp) {
			ends *= smoothstep(0.0, mouth, best.y - pts[0].z);
		}
		if (join > 0.0) {
			ends *= smoothstep(0.0, join, pts[count - 1].z - best.y);
		}
		float power = level * ends;
		vec3 c = tint.rgb * l.x * (1.0 - l.y * 0.65) + core.rgb * l.y;
		COLOR = vec4(c * power, clamp(l.z, 0.0, 1.0) * power);
	}
}
