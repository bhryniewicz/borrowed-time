// Ektoplazma w rurach maszyny destylacji (AlembicDistillPipes), szkło, kształtki i poświata na murze. Osie rur liczone
// wprost (px panelu, te same co `pipes` w art/v3/three/alembik_beben/parts.js): `d` = droga do bębna, płyn zawsze płynie
// do d = 0. Wzór to szum bez okresu (nic się nie powtarza), kilka warstw o różnej prędkości. Mapa `flow_map`: płyn
// w herbie (A = 1 nad y 180) i zanikanie poświaty; `metal`: malowane kształtki, łapią zielone światło płynu.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform sampler2D flow_map : filter_nearest, repeat_disable;
uniform sampler2D metal : filter_linear_mipmap, repeat_disable;
uniform vec4 deep : source_color = vec4(0.05, 0.05, 0.06, 1.0);  // Pal.VOID_DEEP
uniform vec4 dark : source_color = vec4(0.31, 0.47, 0.32, 1.0);  // Pal.GRACE_DARK
uniform vec4 light : source_color = vec4(0.44, 0.69, 0.44, 1.0);  // Pal.GRACE
uniform vec4 pale : source_color = vec4(0.95, 0.85, 0.85, 1.0);  // Pal.BONE
uniform vec4 wall : source_color = vec4(0.29, 0.29, 0.35, 1.0);  // Pal.ASH_LIGHT
uniform float flow = 0.0;    // przebyta droga płynu (px)
uniform float clock = 0.0;   // czas falowania (s); „Ogranicz ruch” – stoi
uniform float rush = 0.0;    // 0 – spokój, 1 – pełny bieg bębna
uniform float power = 1.0;   // 0 – rury zgasły
uniform float heat = 0.0;    // błysk wygranej / pęd bębna
uniform float pulse = -999.0;  // środek fali ciśnienia (d, px)

const vec2 SIZE = vec2(519.0, 956.0);
const float MID = 259.5;
const float PIPE_X = 74.0;
const float INLET_Y = 440.0;
const vec2 BEND = vec2(119.0, 880.0);
const float BEND_R = 45.0;
const vec2 FEED = vec2(188.0, 223.0);
const float TOP_Y = 214.0;
const float R_GLASS = 13.0;
const float R_FLUID = 10.6;
const float CREST_Y = 180.0;
const float PULSE_W = 95.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Najbliższa rura: x = droga do bębna, y = w poprzek (px), z = odległość od osi; `dir` – dokąd rośnie droga, `nrm` – w poprzek.
vec3 locate(vec2 p, out vec2 dir, out vec2 nrm, out float seed) {
	float m = p.x < MID ? 1.0 : -1.0;
	vec2 q = vec2(p.x < MID ? p.x : SIZE.x - p.x, p.y);
	vec3 r;
	if (q.y < BEND.y) {
		r = vec3(abs(q.y - INLET_Y), q.x - PIPE_X, length(vec2(q.x - PIPE_X, max(0.0, TOP_Y - q.y))));
		dir = vec2(0.0, q.y < INLET_Y ? -1.0 : 1.0);
		nrm = vec2(m, 0.0);
	} else if (q.x < BEND.x) {
		vec2 v = q - BEND;
		float l = max(length(v), 0.001);
		r = vec3(BEND.y - INLET_Y + BEND_R * atan(v.y, -v.x), BEND_R - l, abs(BEND_R - l));
		dir = vec2(v.y * m, -v.x) / l;
		nrm = vec2(-v.x * m, -v.y) / l;
	} else {
		r = vec3(BEND.y - INLET_Y + BEND_R * PI * 0.5 + q.x - BEND.x, BEND.y + BEND_R - q.y, abs(BEND.y + BEND_R - q.y));
		dir = vec2(m, 0.0);
		nrm = vec2(0.0, -1.0);
	}
	seed = (p.x < MID ? 0.0 : 37.0) + (q.y < INLET_Y ? 11.0 : 0.0);
	float f = length(vec2(p.x - 259.0, max(0.0, max(FEED.x - p.y, p.y - FEED.y))));
	if (f < r.z) {
		r = vec3(FEED.y - p.y, p.x - 259.0, f);
		dir = vec2(0.0, -1.0);
		nrm = vec2(1.0, 0.0);
		seed = 71.0;
	}
	return r;
}

// Gęstość ektoplazmy: smugi zawijane wolnym falowaniem, dwie warstwy płyną z różną prędkością.
float density(float d, float a, float seed) {
	float along = d + flow;
	float bend = noise(vec2(along / 74.0, clock * 0.22 + seed)) - 0.5;
	float u = asin(clamp(a, -1.0, 1.0)) * 0.9 + bend * 1.5;  // wzór owija się na walcu
	float stretch = 1.0 + rush * 1.1;
	float wide = noise(vec2(along / (54.0 * stretch), u * 0.9 + seed));
	float wisp = noise(vec2((d + flow * 1.22) / (23.0 * stretch) + wide * 1.3, u * 1.9 + seed * 1.7 + clock * 0.10));
	float fine = noise(vec2((d + flow * 0.86) / (11.0 * stretch) + wisp, u * 3.2 + seed * 2.3 - clock * 0.16));
	return wide * 0.46 + wisp * 0.36 + fine * 0.18;
}

// Długie, nierówne kłęby – tu płyn świeci mocniej.
float plume(float d, float seed) {
	float n = noise(vec2((d + flow * 1.06) / 96.0, seed + 3.0)) * 0.7 + noise(vec2((d + flow * 1.06) / 41.0, seed + 8.0)) * 0.3;
	return smoothstep(0.34, 0.78, n);
}

// Bąbelki: jeden na kratkę o długości `cell`, unoszą się szybciej niż płyn. x = rozjaśnienie, y = przyciemnienie.
vec2 bubbles(float d, float a, float cell, float speed, vec2 radius, float seed, vec2 dir, vec2 nrm) {
	float q = (d + flow * speed) / cell;
	float id = floor(q);
	vec4 h = vec4(hash(vec2(id, seed)), hash(vec2(id, seed + 7.0)), hash(vec2(id, seed + 13.0)), hash(vec2(id, seed + 29.0)));
	if (h.x < 0.42) {
		return vec2(0.0);
	}
	float r = mix(radius.x, radius.y, h.y * h.y);
	float long_k = 1.0 + rush * 0.8;
	float room = 1.0 - (r * long_k + 1.0) / cell * 2.0;
	float side = (h.w - 0.5) * 2.0 * (R_FLUID - r - 2.2) + sin(clock * (0.9 + h.z) + h.w * TAU) * 1.3;
	vec2 o = vec2((q - id - 0.5 - (h.z - 0.5) * room) * cell / long_k, a - side);
	float l = length(o) / r;
	float aa = 0.9 / r;
	float body = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, l);
	vec2 s = (dir * o.x + nrm * o.y) / r;  // na ekranie: światło z lewej-góry
	float glint = 1.0 - smoothstep(0.18, 0.62, length(s + vec2(0.34, 0.38)));
	float rim = smoothstep(0.45, 1.0, l) * body;
	return vec2(glint * body * 0.9 + rim * (0.22 + 0.30 * clamp(dot(s, vec2(0.6, 0.7)), 0.0, 1.0)), body * (1.0 - rim) * 0.20);
}

vec3 ramp(float v) {
	vec3 c = mix(deep.rgb, dark.rgb, smoothstep(-0.12, 0.36, v));
	c = mix(c, light.rgb, smoothstep(0.30, 0.66, v));
	return mix(c, mix(light.rgb, pale.rgb, 0.72), smoothstep(0.66, 1.18, v));
}

// Fala ciśnienia: miękki garb o środku `pulse`.
float wave(float d) {
	float t = (d - pulse) / PULSE_W;
	return exp(-t * t * 2.2);
}

void fragment() {
	vec2 p = UV * SIZE;
	vec4 m = texture(flow_map, UV);
	vec4 iron = texture(metal, UV);
	vec2 dir;
	vec2 nrm;
	float seed;
	vec3 at = locate(p, dir, nrm, seed);
	bool crest = p.y < CREST_Y;
	if (m.a <= 0.0 && iron.a <= 0.0 && at.z > R_GLASS + 1.0) {
		discard;
	}
	float hump = crest ? 0.0 : wave(at.x);
	// ciśnienie: powolna fala biegnąca do bębna
	float press = 0.5 + 0.5 * sin((at.x + flow * 0.8) / 88.0 + sin(clock * 0.5 + seed) * 0.9 + clock * 0.7);
	float swell = plume(at.x, seed);
	float lum = power * (0.62 + 0.20 * swell + 0.14 * press + 0.42 * heat + 0.65 * hump);
	vec4 c = vec4(0.0);

	if (crest && m.b > 0.0 && m.a >= 1.0) {  // płyn w bańkach herbu: powolne kłęby
		vec2 b = p / 17.0;
		float w = noise(b * 0.8 + vec2(clock * 0.13, 5.0 - clock * 0.09));
		float n = noise(b + vec2(w * 1.6, clock * 0.21)) * 0.6 + noise(b * 2.3 + vec2(-w, clock * 0.34 + 9.0)) * 0.4;
		float v = mix(-0.16, n * 0.62 + 0.20 + 0.05 * sin(clock * 1.1) + heat * 0.30, power);
		c = vec4(ramp(v), 1.0);
	} else if (at.z < R_GLASS + 1.0 && (seed > 70.0 ? p.y > FEED.x && p.y < FEED.y : p.y > TOP_Y)) {
		float a = at.y / R_FLUID;
		float fluid = 1.0 - smoothstep(R_FLUID - 0.6, R_FLUID + 0.4, at.z);
		float n = density(at.x, a, seed);
		float core = 1.0 - a * a;
		float v = (n - 0.5) * 1.30 + 0.29 + swell * 0.30 + (press - 0.5) * 0.14 + core * 0.12 + heat * 0.20 + hump * 0.46;
		v = max(v, 0.10 + 0.25 * n);
		vec2 big = bubbles(at.x, at.y, 54.0, 1.16, vec2(2.3, 4.6), seed + 1.0, dir, nrm);
		vec2 small = bubbles(at.x, at.y, 21.0, 1.38, vec2(1.0, 2.1), seed + 2.0, dir, nrm);
		v += big.x * 0.68 + small.x * 0.46 - big.y - small.y * 0.5;
		v = mix(-0.16 + 0.10 * n, v, power);
		vec3 ecto = ramp(v) * (0.62 + 0.38 * sqrt(max(0.0, core)));
		// szkło: ciemna ścianka, brzeg i podłużny blik od lewej-góry
		vec2 side = nrm * at.y / R_GLASS;
		float facing = dot(vec3(side, sqrt(max(0.0, 1.0 - dot(side, side)))), normalize(vec3(-0.55, -0.62, 0.95)));
		vec3 pane = mix(deep.rgb, wall.rgb, smoothstep(0.30, 0.95, facing) * 0.75) + light.rgb * 0.22 * lum;
		vec3 g = mix(pane, ecto, fluid);
		float gloss = smoothstep(0.90, 0.985, facing) * (0.55 + 0.45 * noise(vec2(at.x / 60.0, seed + 40.0)));
		g += pale.rgb * gloss * (0.10 + 0.14 * power);
		g += light.rgb * pow(clamp(-dot(side, vec2(-0.7, -0.7)), 0.0, 1.0), 3.0) * 0.20 * power;
		g *= 1.0 - 0.60 * smoothstep(0.0, 0.8, textureLod(metal, UV - vec2(1.5, 3.0) / SIZE, 3.0).a);  // cień kształtki
		c = vec4(g, 1.0) * (1.0 - smoothstep(R_GLASS - 0.5, R_GLASS + 0.5, at.z));
	}
	// poświata na murze i ramie bębna
	float near = 1.0 - smoothstep(R_FLUID, 54.0, at.z);
	float fall = crest ? m.a * 255.0 / 200.0 : max(min(m.a * 255.0 / 200.0, 1.0), near * near * 0.8);
	vec3 halo = light.rgb * vec3(0.72, 1.12, 0.74) * fall * lum * 0.36;
	c.rgb += halo * (1.0 - c.a);
	// kształtki na wierzchu, podświetlone przez płyn
	vec3 lit = iron.rgb * (vec3(1.0) + light.rgb * vec3(0.7, 1.3, 0.7) * lum * 0.85) + light.rgb * 0.035 * lum;
	COLOR = vec4(mix(c.rgb, lit, iron.a), mix(c.a, 1.0, iron.a));
}
