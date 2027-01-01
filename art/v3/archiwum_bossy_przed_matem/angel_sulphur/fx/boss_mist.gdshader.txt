// Mgiełka wokół bossa (29.12.2026, scripts/ui/boss_mist.gd): rzadkie kłęby z szumu wykrzywionego szumem i kilka obłoków
// krążących wokół postaci – z tyłu wyższych, z przodu (`front`) tylko przy podstawie. Siatka `grain` px przypięta do
// posadzki i kilka progów krycia z rastrem na granicach: siada obok twardych pikseli figury, tło przeświecuje.
// Szum w części (`trail`) należy do sali, więc mgła zostaje za idącym bossem; `lag` odchyla ją tym mocniej, im wyżej.
shader_type canvas_item;

const int PUFFS = 6;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 c_shade : source_color; // rzadkie brzegi: mrok postaci
uniform vec4 c_body : source_color; // kłąb
uniform vec4 c_light : source_color; // grzbiet kłębu od góry
uniform vec2 size_px = vec2(400.0);
uniform vec2 feet = vec2(200.0, 380.0); // stopy w kadrze
uniform vec2 reach = vec2(200.0, 300.0); // połowa szerokości i wysokość mgły
uniform vec2 origin = vec2(0.0); // stopy na sali
uniform vec2 lag = vec2(0.0);
uniform float t = 0.0;
uniform float alpha : hint_range(0.0, 1.0) = 0.4;
uniform float density : hint_range(0.0, 1.0) = 0.5;
uniform float base = 1.0; // siła kałuży mgły przy stopach
uniform float puff_px = 230.0; // px jednego kafla szumu
uniform float rise = 14.0; // px/s w górę
uniform float spin = 0.25; // rad/s obłoków
uniform float trail : hint_range(0.0, 1.0) = 0.6;
uniform float grain = 3.0;
uniform float steps = 5.0;
uniform float tint : hint_range(0.0, 1.0) = 0.5; // ile barwy kłębu, reszta mrok
uniform float shade_fill : hint_range(0.0, 1.0) = 0.4; // mrok między kłębami
uniform float thick : hint_range(0.0, 1.0) = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0; // rozwiewanie po śmierci
uniform bool front = false;

float n1(vec2 p) {
	return textureLod(noise, p, 0.0).r;
}

float bayer(vec2 c) {
	ivec2 i = ivec2(mod(c, 4.0));
	const float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i.y * 4 + i.x] + 0.5) / 16.0;
}

float cloud(vec2 p) {
	vec2 w = vec2(n1(p * 0.5 + vec2(t * 0.011, 0.31)), n1(p * 0.5 + vec2(0.67, -t * 0.009))) - 0.5;
	p += w * 0.38;
	return n1(p) * 0.78 + n1(p * 2.3 + w * 0.7) * 0.22;
}

void fragment() {
	vec2 cell = floor((UV * size_px - feet + origin) / grain);
	vec2 at = (cell + 0.5) * grain - origin; // od stóp, y w górę ujemne
	float h = clamp(-at.y / reach.y, 0.0, 1.0);
	vec2 q = at - lag * mix(0.25, 1.0, h);
	q /= 1.0 + gone * 0.35; // po śmierci rozchodzi się na boki
	h = -q.y / reach.y;

	// gdzie wolno być mgle
	float column = 1.0 - smoothstep(0.5, 1.0, length(vec2(q.x / (reach.x * mix(1.0, 0.72, clamp(h, 0.0, 1.0))), (h - 0.4) / 0.62)));
	float pool = 1.0 - smoothstep(0.2, 1.0, length(vec2(q.x / reach.x, (q.y + reach.y * 0.03) / (reach.y * 0.19))));
	float puffs = 0.0;
	for (int i = 0; i < PUFFS; i++) {
		float k = float(i);
		float a = TAU * k / float(PUFFS) + t * spin * (0.8 + 0.12 * k);
		float life = fract(k * 0.37 + t * rise / reach.y);
		vec2 c = vec2(cos(a) * reach.x * 0.66, -reach.y * (0.04 + 0.78 * life) + sin(a) * reach.y * 0.05);
		float r = reach.x * (0.24 + 0.24 * life);
		float side = front ? smoothstep(-0.1, 0.5, sin(a)) : 1.0 - 0.6 * smoothstep(0.0, 0.6, sin(a));
		puffs += side * sin(PI * life) * (1.0 - smoothstep(0.1, 1.0, length((q - c) / vec2(r * 1.25, r))));
	}
	float where = max(column * 0.72, pool * base) + min(puffs, 1.0) * 0.5 * smoothstep(0.0, 0.3, column);
	if (front) { // przed postacią tylko dół
		where = pool * 0.9 * base + min(puffs, 1.0) * 0.35;
		where *= 1.0 - smoothstep(0.06, 0.26, h);
	}
	vec2 rim = min(UV, 1.0 - UV) * size_px;
	where *= smoothstep(0.0, 24.0, min(rim.x, rim.y)); // nic nie ucina krawędź kadru

	vec2 p = (at + origin * trail) / puff_px;
	p += vec2(t * spin * (front ? -0.09 : 0.09), t * rise / puff_px + (front ? 0.43 : 0.0));
	float n = cloud(p);
	float lit = clamp((n - cloud(p + vec2(0.015, -0.06))) * 2.6 + 0.35, 0.0, 1.0);
	where = clamp(where, 0.0, 1.0);
	float full = where * (0.55 + 0.45 * density + 0.2 * thick) * (1.0 - 0.8 * gone * gone); // brzeg się strzępi, a nie blednie
	float cut = mix(0.68, 0.3 - 0.3 * density, full);
	float m = clamp((n - cut) / 0.42, 0.0, 1.0) * smoothstep(0.0, 0.35, where) * (1.0 - gone * gone);
	float dusk = clamp((n1(p * 0.6 + vec2(0.41, t * 0.012)) - 0.28) / 0.4, 0.0, 1.0) * where * (1.0 - gone * gone);
	float hue_at = m; // barwa tylko w gęstych kłębach, między nimi mrok postaci
	m = max(m, dusk * shade_fill);
	m = floor(m * steps + bayer(cell)) / steps;

	float veins = smoothstep(0.38, 0.62, n1(p * 0.8 + vec2(0.2, 0.55))); // barwa płynie innym rytmem niż gęstość
	float hue = clamp(tint * (0.35 + veins * 0.9 + thick * 0.4), 0.0, 1.0) * smoothstep(0.05, 0.45, hue_at);
	hue = floor(hue * 4.0 + bayer(cell + 2.0)) / 4.0;
	vec3 col = mix(c_shade.rgb, mix(c_body.rgb, c_light.rgb, floor(lit * 3.0 + 0.5) / 3.0), hue);
	COLOR = vec4(col, min(m, 1.0) * alpha * COLOR.a);
}
