// Świetlna trasa stworów (29.12.2026, scripts/ui/roads/path_glow.gd): wzdłuż łamanej płynie świecący dym z jasną nicią,
// a po nim suną groty z ogonem w stronę marszu. Wierzchołki w px prostokąta węzła. `flow` – ile px świat linii już
// przepłynął; wszystko powtarza się co `loop_len`, więc obchód nie ma szwu, a wejście wpływa w niego bez skoku.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

const int MAX_POINTS = 24;

uniform vec2 pts[MAX_POINTS];
uniform float at[MAX_POINTS];
uniform float bend[MAX_POINTS]; // 0 – prosto, 1 – zakręt: grot gaśnie, zanim się na nim złamie
uniform int count = 0;
uniform vec2 rect_px;
uniform float loop_len = 1000.0;
uniform float gap = 150.0; // co ile px grot
uniform float flow = 0.0;
uniform vec4 tint : source_color;
uniform vec4 core : source_color;
uniform float level = 0.0;
uniform float half_w = 34.0; // smuga dymu
uniform float halo_w = 70.0; // poświata na kamieniu
uniform float halo = 0.3;
uniform float thread_w = 2.4;
uniform float arrow_px = 17.0; // pół szerokości grota
uniform float tail = 0.6;
uniform float shade = 0.4; // przyciemnienie posadzki pod światłem
uniform float mouth = 0.0; // rozbieg przy wylocie, px
uniform float join = 0.0; // wygaszenie przy obchodzie, px

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// szum zamknięty w kółko co `period` kratek wzdłuż drogi
float ring_noise(float x, float y, float period) {
	vec2 i = floor(vec2(x, y));
	vec2 f = fract(vec2(x, y));
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, period);
	float b = mod(i.x + 1.0, period);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x),
		mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

float smoke(float u, float v, float cell) {
	float n = max(1.0, round(loop_len / cell));
	float x = u / loop_len * n;
	return ring_noise(x, v / cell * 3.0 + 50.0, n) * 0.65 + ring_noise(x * 2.0, v / cell * 6.5 + 90.0, n * 2.0) * 0.35;
}

// światło jednego miejsca drogi: x – barwa, y – jasny rdzeń, z – krycie; `seg` – początek i koniec
// odcinka (miara drogi) i zakręty na nich
vec3 light_at(float d, float side, float along, vec4 seg) {
	float u = along - flow;

	// dym: brzeg faluje, w środku podłużne pasma
	float wide = smoke(u, side, 120.0);
	float fine = smoke(u + 40.0, side + (wide - 0.5) * 26.0, 54.0);
	float edge = d + (wide - 0.5) * half_w * 0.9;
	float body = 1.0 - smoothstep(half_w * 0.15, half_w, edge);
	float wisps = body * smoothstep(0.38, 0.8, fine);
	float glow = exp(-3.2 * d * d / (halo_w * halo_w)) * (1.0 - smoothstep(halo_w * 0.6, halo_w, d));

	// nić: cienka, lekko się wije
	float sway = (smoke(u + 300.0, 0.0, 90.0) - 0.5) * 9.0;
	float thread = exp(-pow((side - sway) / thread_w, 2.0));

	// grot: zakrzywiony pazur na końcu odcinka `gap`, za nim gasnący ogon
	float hook = d * 0.35 + d * d / arrow_px * 0.75;
	float back = (1.0 - fract((u + hook) / gap)) * gap; // px za czołem
	float tip = along + hook + back;
	float whole = mix(1.0, smoothstep(0.0, arrow_px, tip - arrow_px - seg.x), seg.z)
		* mix(1.0, smoothstep(-2.0, arrow_px * 0.6, seg.y - tip), seg.w);
	float thick = mix(9.0, 2.5, clamp(d / arrow_px, 0.0, 1.0));
	float wing = 1.0 - smoothstep(arrow_px * 0.8, arrow_px, d);
	float head = smoothstep(0.0, 2.5, back) * (1.0 - smoothstep(thick - 2.0, thick + 1.5, back)) * wing * whole;
	float bloom = exp(-pow((back - 4.0) / 11.0, 2.0)) * (1.0 - smoothstep(arrow_px * 0.5, arrow_px * 1.7, d)) * whole;
	float trail = exp(-back / (gap * 0.24)) * (1.0 - smoothstep(0.0, arrow_px * 1.2, d)) * tail;
	trail *= mix(smoothstep(0.0, 26.0, back), 1.0, whole);

	float light = glow * halo + body * 0.16 + wisps * 0.42 + trail * 0.75 + thread * 0.45 + bloom * 0.45;
	float white = clamp(head * 0.92 + thread * (0.18 + trail * 0.7), 0.0, 1.0);
	return vec3(min(light, 1.15), white, max(body * shade, white) + glow * shade * 0.35);
}

void fragment() {
	vec2 p = UV * rect_px;
	// najbliższy odcinek i drugi najbliższy, który z nim nie sąsiaduje (obchód krzyżuje się sam ze sobą)
	vec2 near = vec2(1e6);
	vec2 along = vec2(0.0);
	vec2 side = vec2(0.0);
	ivec2 who = ivec2(-9);
	for (int i = 1; i < count; i++) {
		vec2 a = pts[i - 1];
		vec2 ab = pts[i] - a;
		float len = max(length(ab), 0.001);
		vec2 dir = ab / len;
		float t = clamp(dot(p - a, dir), 0.0, len);
		float d = distance(p, a + dir * t);
		float s = dot(p - a, vec2(-dir.y, dir.x)) < 0.0 ? -d : d;
		if (d < near.x) {
			if (abs(i - who.x) > 1) {
				near.y = near.x;
				along.y = along.x;
				side.y = side.x;
				who.y = who.x;
			}
			near.x = d;
			along.x = at[i - 1] + t;
			side.x = s;
			who.x = i;
		} else if (d < near.y && abs(i - who.x) > 1) {
			near.y = d;
			along.y = at[i - 1] + t;
			side.y = s;
			who.y = i;
		}
	}
	if (near.x > halo_w) {
		discard;
	}
	int w = who.x;
	vec3 l = light_at(near.x, side.x, along.x, vec4(at[w - 1], at[w], bend[w - 1], bend[w]));
	w = who.y;
	if (near.y < halo_w && w > 0 && abs(w - who.x) > 1 && abs(w - who.x) < count - 2) {
		l = max(l, light_at(near.y, side.y, along.y, vec4(at[w - 1], at[w], bend[w - 1], bend[w])));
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
