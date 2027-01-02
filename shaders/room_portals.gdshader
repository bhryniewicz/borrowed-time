shader_type canvas_item;
// Zalanie kadru barwą portalu przy wejściu w niego na „Co dalej?” (scripts/ui/route/room_portals.gd): `flood` 0…1.
// Barwa tylko z ilustracji: `heart` – jasne miejsce portalu (ułamki obrazu).

uniform sampler2D art : filter_linear, repeat_disable;
uniform vec2 heart = vec2(0.5);
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform float clock = 0.0;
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

void fragment() {
	vec3 tint = vec3(0.0);
	for (int k = -1; k <= 1; k++) {
		tint += texture(art, heart + vec2(0.009 * float(k), 0.0)).rgb / 3.0;
	}
	COLOR = vec4(tint * mix(0.72, 1.18, smoothstep(0.26, 0.8, rising(UV * art_px))), flood);
}
