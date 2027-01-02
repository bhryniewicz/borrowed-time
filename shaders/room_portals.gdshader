shader_type canvas_item;
// Nakładka na ożywione tło „Co dalej?” (scripts/ui/route/room_portals.gd): w każdym portalu wolno kręci się wir mgły
// (wszystkie tak samo), a przy wejściu w portal `chosen` cały kadr zalewa jego barwa (`flood` 0…1). Resztę ruchu daje
// LivingArt. Barwy tylko z ilustracji (`heart` – jasne miejsce portalu). Wektory: lewy, środkowy, prawy portal.
// Wynik przemnożony przez krycie: rgb dokłada światło, a przyciemnia to, co pod spodem.
render_mode blend_premul_alpha;

uniform sampler2D art : filter_linear, repeat_disable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 heart[3];
uniform vec4 whirl[3]; // środek wiru i półosie w pikselach ilustracji
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform vec3 chosen = vec3(0.0);
uniform float clock = 0.0;
uniform float mist = 0.5;
uniform float turn_s = 26.0; // jeden obrót wiru
uniform float arms = 2.2; // jak mocno skręcone są ramiona wiru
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

// Kłęby idące wolno w górę, zawijane drugą chmurą.
float rising(vec2 px) {
	vec2 p = px / 95.0;
	vec2 roll = vec2(cloud(p * 0.7 + vec2(0.0, clock * 0.11)), cloud(p * 0.7 + vec2(5.2, clock * 0.09 + 1.7)));
	return cloud(p * vec2(1.0, 0.75) + roll * 1.1 + vec2(sin(clock * 0.13) * 0.3, clock * 0.2));
}

// Wir: chmura w układzie, który się obraca i skręca ku środkowi.
float spiral(vec2 px, vec4 w, float seed) {
	vec2 d = (px - w.xy) / w.zw;
	float r = length(d);
	float a = clock * TAU / turn_s + arms * log(r + 0.25);
	d = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * d;
	return cloud(d * 2.1 + seed + vec2(0.0, clock * 0.03));
}

vec3 heart_of(int i) {
	vec3 sum = vec3(0.0);
	for (int k = -1; k <= 1; k++) {
		sum += texture(art, heart[i] + vec2(0.009 * float(k), 0.0)).rgb;
	}
	return sum / 3.0;
}

void fragment() {
	vec2 px = UV * art_px;
	vec3 inside = texture(mask, UV).rgb;
	vec3 add = vec3(0.0);
	vec3 flooded = vec3(0.0);
	float cover = 0.0;
	float up = inside.r + inside.g + inside.b + flood > 0.002 ? rising(px) : 0.0;
	float flat_wisp = smoothstep(0.26, 0.8, up);
	for (int i = 0; i < 3; i++) {
		if (inside[i] + chosen[i] > 0.002) {
			vec3 tint = heart_of(i);
			float w = smoothstep(0.3, 0.72, mix(up, spiral(px, whirl[i], float(i) * 9.7), 0.68));
			add += tint * inside[i] * w * mist * 0.5;
			cover += inside[i] * (1.0 - w) * mist * 0.62;
			flooded += chosen[i] * tint * mix(0.72, 1.18, flat_wisp);
		}
	}
	COLOR = vec4(mix(add, flooded, flood), mix(cover, 1.0, flood));
}
