shader_type canvas_item;
// Trzy portale ekranu „Co dalej?” (scripts/ui/route/room_portals.gd) na ilustracji autora: w środku płynie malowana
// mgła (obraz lekko się wygina, na nim miękkie kłęby), poświata oddycha, mgła wypływa na stopnie. Wskazany portal
// jaśnieje (lit), inne przygasają (dim), nieużywany jest zgaszony (off). `enter` 0…1: kadr wchodzi w portal `focus`.
// Barwy wyłącznie z samej ilustracji (`heart` – jasne miejsce portalu). W wektorach: x, y, z = lewy, środkowy, prawy.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D near_map : filter_linear, repeat_disable;
uniform vec2 heart[3];
uniform vec2 focus = vec2(0.5);
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform vec3 lit = vec3(0.0);
uniform vec3 dim = vec3(0.0);
uniform vec3 off = vec3(0.0);
uniform vec3 chosen = vec3(0.0);
uniform vec3 pulse = vec3(0.0);
uniform float clock = 0.0;
uniform float mist = 0.5;
uniform float warp_px = 15.0;
uniform float rim_px = 26.0; // tak szeroki malowany brzeg stoi
uniform float zoom = 1.0;
uniform float flood = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return soft_noise(p) * 0.6 + soft_noise(p * 2.1 + 7.3) * 0.3 + soft_noise(p * 4.3 + 3.1) * 0.1;
}

// Średnia z kilku miejsc wokół `at` (TEXTURE nie może być argumentem funkcji).
#define HEART(at) ((texture(TEXTURE, at).rgb + texture(TEXTURE, at + vec2(0.009, 0.0)).rgb \
	+ texture(TEXTURE, at - vec2(0.009, 0.0)).rgb + texture(TEXTURE, at - vec2(0.0, 0.015)).rgb) * 0.25)

void fragment() {
	vec2 uv = focus + (UV - focus) / zoom;
	vec3 inside = texture(mask, uv).rgb;
	vec3 around = texture(near_map, uv).rgb;
	// kłęby: wolno w górę, zawijane drugą chmurą
	vec2 p = uv * art_px / 95.0;
	vec2 roll = vec2(cloud(p * 0.7 + vec2(0.0, clock * 0.11)), cloud(p * 0.7 + vec2(5.2, clock * 0.09 + 1.7)));
	float n = cloud(p * vec2(1.0, 0.75) + roll * 1.1 + vec2(sin(clock * 0.13) * 0.3, clock * 0.2));
	float wisp = smoothstep(0.26, 0.8, n);
	// obraz wygina się tylko głęboko w środku, więc malowany brzeg stoi
	vec2 rim = vec2(rim_px) / art_px;
	vec3 core = min(min(texture(mask, uv + vec2(rim.x, 0.0)).rgb, texture(mask, uv - vec2(rim.x, 0.0)).rgb),
		min(texture(mask, uv + vec2(0.0, rim.y)).rgb, texture(mask, uv - vec2(0.0, rim.y)).rgb));
	float deep = smoothstep(0.0, 1.0, max(core.r, max(core.g, core.b)));
	vec3 col = texture(TEXTURE, uv + (roll - 0.5) * 2.0 * warp_px * deep / art_px).rgb;
	vec3 flooded = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		vec3 tint = HEART(heart[i]);
		float in_i = inside[i];
		float halo = pow(around[i], 3.5) * (1.0 - in_i);
		float on = 1.0 - off[i];
		float low = smoothstep(-0.02, 0.12, uv.y - heart[i].y);
		col *= 1.0 + in_i * on * (mix(-0.24, 0.3, wisp) * mist * 1.6 + pulse[i] + lit[i] * 0.32);
		col += tint * on * in_i * wisp * mist * (0.26 + 0.25 * lit[i]);
		col += tint * on * halo * (0.05 + pulse[i] * 0.5 + lit[i] * 0.26);
		col += tint * on * halo * low * wisp * mist * (0.3 + 0.35 * lit[i]);
		float zone = clamp(in_i + pow(around[i], 1.6) * (1.0 - in_i), 0.0, 1.0);
		col *= 1.0 - dim[i] * zone;
		float grey = dot(col, vec3(0.3, 0.5, 0.2));
		col = mix(col, vec3(grey) * mix(0.5, 0.14, in_i), off[i] * zone);
		flooded += chosen[i] * tint * mix(0.72, 1.18, wisp);
	}
	COLOR = vec4(mix(col, flooded, flood), 1.0);
}
