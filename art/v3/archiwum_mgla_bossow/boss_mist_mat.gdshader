// Matowa mgiełka wokół bossa (1.01.2027): te same pola i ruch co boss_mist.gdshader, ale bez szumu i rastra – okrągłe
// kłęby zlane w jedną chmurę, trzy płaskie tony i jeden kontur. Włącza ją pole `mat` w sekcji `mist` bossa.
// c_shade = kontur, c_body = środek, c_light = światło; cień liczony z nich. `grain`, `steps`, `shade_fill`, `trail` bez skutku.
shader_type canvas_item;

const int PUFFS = 15;

uniform vec4 c_shade : source_color;
uniform vec4 c_body : source_color;
uniform vec4 c_light : source_color;
uniform vec2 size_px = vec2(400.0);
uniform vec2 feet = vec2(200.0, 380.0);
uniform vec2 reach = vec2(200.0, 300.0);
uniform vec2 lag = vec2(0.0);
uniform float t = 0.0;
uniform float alpha : hint_range(0.0, 1.0) = 0.4;
uniform float density : hint_range(0.0, 1.0) = 0.5;
uniform float base = 1.0;
uniform float rise = 14.0;
uniform float spin = 0.25;
uniform float tint : hint_range(0.0, 1.0) = 0.5;
uniform float line_px = 3.0;
uniform float thick : hint_range(0.0, 1.0) = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform bool front = false;

float h1(float k) {
	return fract(sin(k * 12.9898) * 43758.5453);
}

// Odległość od brzegu chmury: ujemna w środku.
float cloud(vec2 p) {
	float d = 1e4;
	for (int i = 0; i < PUFFS; i++) {
		float k = float(i) + (front ? 31.0 : 0.0);
		float life = fract(h1(k) + t * rise / reach.y * (0.65 + 0.5 * h1(k + 7.0)) * (front ? 1.6 : 1.0));
		float a = TAU * float(i) * 0.381966 + t * spin;
		float up = front ? 0.02 + 0.12 * life : 0.03 + 0.85 * life;
		float wide = front ? 0.8 : 0.72 - 0.25 * life;
		vec2 c = vec2(cos(a) * reach.x * wide, -reach.y * up + (front ? 0.02 : 0.05) * sin(a) * reach.y);
		c += lag * mix(0.25, 1.0, clamp(-c.y / reach.y, 0.0, 1.0));
		c *= 1.0 + gone * 0.35;
		float r = reach.x * (front ? 0.1 : 0.17) * (0.75 + 0.6 * h1(k + 3.0)) * (0.7 + 0.3 * density + 0.25 * thick);
		r *= smoothstep(0.0, 0.22, life) * (1.0 - smoothstep(0.5, 1.0, life)) * mix(1.0, base, front ? 1.0 : 0.0);
		r *= 1.0 - gone;
		d = min(d, r < line_px ? 1e4 : length(p - c) - r);
	}
	return d;
}

void fragment() {
	vec2 p = UV * size_px - feet;
	float d = cloud(p);
	vec3 body = mix(c_shade.rgb, c_body.rgb, tint);
	vec3 col = body;
	float s = reach.x * 0.05;
	col = mix(col, mix(c_shade.rgb, body, 0.6), smoothstep(-0.8, 0.8, cloud(p + vec2(0.55, 1.0) * s)));
	col = mix(col, mix(body, c_light.rgb, tint), smoothstep(-0.8, 0.8, cloud(p - vec2(0.6, 1.0) * s * 0.8)));
	float rim = smoothstep(-0.8, 0.8, d);
	col = mix(col, c_shade.rgb, rim);
	COLOR = vec4(col, (1.0 - smoothstep(line_px - 0.8, line_px + 0.8, d)) * mix(alpha, min(1.0, alpha * 1.25), rim) * COLOR.a);
}
