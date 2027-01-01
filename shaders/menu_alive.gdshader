// Tło menu głównego „na żywo” (MenuBackdrop): ta sama ilustracja, tylko lekko poruszona. Przy `amount` = 0 obraz jest
// bez zmian. Każdy ruch to całkowita liczba obrotów na pętlę `loop` (0…1), więc pętla nie ma szwu.
// Mapy: art/v3/menu_anim/gen_menu_masks.py. Liczby: balance.json → ui.menu_anim.
shader_type canvas_item;

uniform sampler2D depth_map : filter_linear, repeat_disable; // głębia, faza świecy, język płomienia
uniform sampler2D sway_map : filter_linear, repeat_disable; // tkaniny, oddech, faza
uniform sampler2D light_map : filter_linear, repeat_disable; // świece, okna, mgła
uniform sampler2D fog : filter_linear, repeat_enable;
uniform float loop = 0.0;
uniform float loop_s = 120.0;
uniform float amount = 0.0;
uniform vec2 look = vec2(0.0); // przesunięcie najbliższych miejsc (px)
uniform float push = 0.0; // o tyle rosną najbliższe miejsca
uniform float sway_px = 4.0;
uniform float sway_s = 7.5;
uniform vec2 clerk_px = vec2(1.2, 2.4);
uniform float clerk_s = 5.0;
uniform float flame_px = 2.0;
uniform float candle = 0.22;
uniform float window_light = 0.16;
uniform float mist = 0.3;
uniform float dust = 0.1;
uniform float vignette = 0.05;

const vec2 ART = vec2(1920.0, 1080.0);
const float EDGE = 70.0; // px: przy brzegu obraz stoi, żeby nie odsłonić pustego
const vec3 AIR = vec3(0.075, 0.085, 0.09);
const float CELL = 84.0;
const float CELLS = 16.0;

// sinus o okresie ok. `every` s, zaokrąglonym do całości w pętli
float wave(float every, float phase) {
	return sin(TAU * (loop * max(1.0, round(loop_s / every)) + phase));
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float speck(vec2 px, float size, float seed) {
	vec2 g = px / size + vec2(0.0, loop * CELLS);
	vec2 id = mod(floor(g), CELLS) + seed * 37.0;
	float a = hash(id);
	float b = hash(id + 7.7);
	vec2 at = vec2(a, b) * 0.5 + 0.25 + 0.16 * vec2(wave(11.0, a), wave(8.0, b));
	float r = length(fract(g) - at) * size;
	float lit = max(0.0, 0.35 + 0.65 * wave(5.0 + 4.0 * a, b));
	return step(0.45, hash(id + 3.1)) * lit * (1.0 - smoothstep(0.5, 1.2 + 1.3 * b, r));
}

void fragment() {
	vec2 px = UV * ART;
	vec3 dm = texture(depth_map, UV).rgb;
	vec3 sm = texture(sway_map, UV).rgb;
	vec3 lm = texture(light_map, UV).rgb;

	vec2 off = look * (dm.r - 0.3) + (px - ART * 0.5) * push * dm.r;
	off.x += sm.r * sway_px * (0.7 * wave(sway_s, -sm.b) + 0.3 * wave(sway_s * 0.43, -sm.b * 1.7));
	off += sm.g * clerk_px * vec2(wave(clerk_s * 2.7, sm.b), 0.5 + 0.5 * wave(clerk_s, sm.b)) * vec2(1.0, -1.0);
	off.x += dm.b * flame_px * (0.6 * wave(1.1, dm.g) + 0.4 * wave(0.47, dm.g * 3.0));
	off.y -= dm.b * flame_px * (0.5 + 0.5 * wave(0.71, dm.g * 2.0));
	vec2 rim = min(px, ART - px);
	off *= smoothstep(0.0, EDGE, rim.x) * smoothstep(0.0, EDGE, rim.y) * amount;
	vec3 art = texture(TEXTURE, UV - off / ART).rgb;
	vec3 col = art;

	// mgła: dwie warstwy w przeciwne strony, średnio zero – ilustracja się nie rozjaśnia
	vec2 q = px / 1080.0;
	float n1 = texture(fog, q * vec2(0.5, 0.8) + vec2(loop, 0.1)).r;
	float n2 = texture(fog, q * vec2(0.8, 1.1) + vec2(-loop, loop + 0.45)).r;
	float haze = n1 + n2 - 1.0;
	col += (col + AIR) * haze * mist * lm.b;

	// okna: za szybą przesuwa się chmura, światło powoli oddycha
	float cloud = texture(fog, q * vec2(0.9, 0.5) + vec2(-loop * 2.0, 0.3)).r - 0.5;
	col *= 1.0 + lm.g * window_light * (cloud * 1.3 + 0.45 * wave(9.0, 0.0));

	// świece: każda miga własnym rytmem, poświata razem z nią
	float f = 0.4 * wave(1.9, dm.g) + 0.3 * wave(0.83, dm.g * 2.0) + 0.3 * wave(0.37, dm.g * 5.0);
	f *= 0.65 + 0.35 * wave(6.0, dm.g * 4.0);
	float red = clamp((art.r - max(art.g, art.b)) * 6.0, 0.0, 1.0);
	col.r *= 1.0 + lm.r * red * candle * f;
	col.gb *= 1.0 + lm.r * red * candle * 0.5 * f;

	// kurz widać tylko w świetle
	float top = max(art.r, max(art.g, art.b));
	float motes = speck(px + look * 1.5, CELL, 1.0) + 0.7 * speck(px + look * 2.5 + 31.0, CELL * 1.5, 2.0);
	col += art / max(top, 0.05) * motes * dust * (lm.g + 0.8 * lm.r);

	vec2 c = UV - 0.5;
	col *= 1.0 - vignette * smoothstep(0.1, 0.5, dot(c, c)) * (0.5 + 0.5 * wave(12.0, 0.25));
	col += (hash(px) - 0.5) / 255.0; // ciemne przejścia nie mają pasków
	COLOR.rgb = mix(art, col, amount);
}
