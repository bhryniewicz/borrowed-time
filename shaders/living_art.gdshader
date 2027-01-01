// Ożywiona ilustracja (scripts/ui/living_art.gd): ten sam obraz, tylko poruszony. Przy `amount` = 0 piksele są bez
// zmian. Każdy ruch to całkowita liczba obrotów na pętlę `loop` (0…1), więc pętla nie ma szwu.
// `plate` to ilustracja bez ruchomych części postaci – te rysują living_art_layer.gdshader i living_art_smoke.gd.
// Mapy robi generator danej ilustracji (art/v3/living_art/), liczby: balance.json → ui.living_art i data/living_art/.
shader_type canvas_item;

uniform sampler2D plate : filter_linear, repeat_disable;
uniform sampler2D depth_map : filter_linear, repeat_disable; // głębia, rytm (0 oddech, 0.5 kołysanie, 1 płomień), świecące pole
uniform sampler2D move_map : filter_linear, repeat_disable; // RG przesunięcie, B faza
uniform sampler2D light_map : filter_linear, repeat_disable; // mgła płynąca w górę, mgła płynąca w bok, poświata tła
uniform sampler2D fog : filter_linear, repeat_enable;
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform vec2 air_at = vec2(0.0); // px ilustracji: stąd barwa pary i bąbelków
uniform float loop = 0.0;
uniform float loop_s = 60.0;
uniform float amount = 0.0;
uniform vec2 look = vec2(0.0); // przesunięcie najbliższych miejsc (px)
uniform float push = 0.0;
uniform float breath_px = 1.8;
uniform float breath_s = 5.0;
uniform float sway_px = 1.5;
uniform float sway_s = 12.0;
uniform float flame_px = 4.0;
uniform float flame_s = 0.9;
uniform vec2 flow_up = vec2(1.0, -1.0); // mgła R: rozrzut w bok, bieg w pionie
uniform vec2 flow_side = vec2(1.0, -0.35); // mgła G
uniform float flow_px = 40.0;
uniform float flow_s = 8.0;
uniform float mist = 0.35;
uniform float mist_back = 0.3;
uniform float glow = 0.08;
uniform float glow_s = 6.0;
uniform float shafts = 0.16;
uniform float bubbles = 0.3;
uniform vec2 hit_at = vec2(0.0); // px ilustracji: miejsce uderzenia
uniform float hit_age = -1.0; // s od uderzenia, < 0 = jeszcze nie
uniform float flash = 0.0;
uniform float flash_px = 150.0;
uniform float ripple_px = 0.0;
uniform vec4 lights[8]; // x, y, promień, moc w tej chwili (liczy living_art.gd)
uniform vec4 light_tint[8]; // rgb, a: 0 = barwa pary, 1 = własna, 2 = z obrazu
uniform vec2 light_kind[8]; // siła poświaty, rozjaśnianie samego źródła

const float EDGE = 60.0; // px: przy brzegu obraz stoi, żeby nie odsłonić pustego
const float ZERO = 128.0 / 255.0;
const float CELL = 64.0;

float turns(float every) {
	return max(1.0, round(loop_s / every));
}

float wave(float every, float phase) {
	return sin(TAU * (loop * turns(every) + phase));
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Bąbelki w kolumnach: każda ma własne tempo (całe komórki na pętlę), bąbelek lekko się chwieje.
float bubble(vec2 px, float size, float seed) {
	float col = floor(px.x / size);
	float a = hash(vec2(col, seed));
	float rows = 24.0;
	float y = px.y / size + a * 9.0 + loop * rows * (1.0 + step(0.6, a));
	vec2 id = vec2(col, mod(floor(y), rows)) + seed * 31.0;
	float b = hash(id);
	float r = mix(1.2, 3.8, pow(hash(id + 5.3), 2.0));
	vec2 at = vec2(0.2 + 0.6 * b + 0.07 * wave(2.3, b), 0.2 + 0.6 * hash(id + 9.1));
	float d = length((vec2(fract(px.x / size), fract(y)) - at) * size);
	float ring = (1.0 - smoothstep(r - 0.8, r + 1.0, d)) * (0.55 + 0.45 * smoothstep(0.0, r, d));
	return step(0.84, hash(id + 2.7)) * (0.4 + 0.6 * b) * ring;
}

void fragment() {
	vec2 px = UV * art_px;
	vec3 air = textureLod(plate, air_at / art_px, 0.0).rgb;
	vec3 dm = texture(depth_map, UV).rgb;
	vec3 mm = texture(move_map, UV).rgb;
	vec3 lm = texture(light_map, UV).rgb;

	// przesunięcia: paralaksa, oddech, kołysanie, płomień
	vec2 off = look * (dm.r - 0.4) + (px - art_px * 0.5) * push * dm.r;
	float inhale = 0.5 + 0.5 * wave(breath_s, -mm.b);
	float hose = 0.7 * wave(sway_s, -mm.b) + 0.3 * wave(sway_s * 0.55, mm.b);
	float force = mix(breath_px * inhale, sway_px * hose, smoothstep(0.1, 0.4, dm.g));
	force = mix(force, flame_px * (0.5 * wave(flame_s, -mm.b) + 0.3 * wave(flame_s * 0.47, mm.b)
			+ 0.2 * wave(flame_s * 0.21, -mm.b * 2.0)), smoothstep(0.6, 0.9, dm.g));
	off += (mm.rg - ZERO) * 2.0 * force;
	// uderzenie: krąg idzie po świecącym polu
	vec2 away = px - hit_at;
	float far = length(away);
	float ring = exp(-pow((far - hit_age * 620.0) / 70.0, 2.0)) * exp(-hit_age * 2.6) * step(0.0, hit_age);
	off += away / max(far, 1.0) * ring * ripple_px * dm.b;
	vec2 rim = min(px, art_px - px);
	off *= smoothstep(0.0, EDGE, rim.x) * smoothstep(0.0, EDGE, rim.y) * amount;
	vec2 at = UV - off / art_px;
	vec3 still = texture(plate, UV).rgb;
	vec3 art = texture(plate, at).rgb;

	// mgła namalowana na obrazie płynie: dwie próbki na przemian, zmiana próbki wypada, gdy jej nie widać
	float flow = max(lm.r, lm.g);
	vec2 q = px / 1080.0;
	vec2 swirl = texture(fog, q * vec2(0.9, 1.4) + vec2(0.0, loop)).rg;
	float side = texture(fog, q * vec2(1.3, 0.8) + vec2(loop, 0.37)).r;
	float p = fract(loop * turns(flow_s) + swirl.x * 0.5);
	vec2 run = lm.r > lm.g ? flow_up : flow_side;
	vec2 dir = vec2((side - 0.5) * run.x, run.y) * flow_px * flow * amount / art_px;
	vec3 a = texture(plate, at - dir * (p - 0.5)).rgb;
	vec3 b = texture(plate, at - dir * (fract(p + 0.5) - 0.5)).rgb;
	vec3 col = mix(art, mix(b, a, 1.0 - abs(p * 2.0 - 1.0)), smoothstep(0.0, 0.25, flow));

	// kłęby: jaśniej i ciemniej na przemian, średnio zero
	float n1 = texture(fog, q * vec2(1.1, 1.0) + vec2(0.2, loop * 2.0)).r;
	float n2 = texture(fog, q * vec2(1.7, 1.6) + vec2(-loop, loop * 3.0 + 0.4)).r;
	float n3 = texture(fog, q * vec2(0.55, 0.9) + vec2(-loop, 0.6)).r;
	float haze = n1 + n2 - 1.0;
	col *= 1.0 + haze * mist * max(lm.r, dm.b * 0.45);
	col += air * (n3 - 0.5) * mist_back * lm.b * 0.35;
	col *= 1.0 + (n3 + side - 1.0) * mist_back * lm.b;
	col *= 1.0 + glow * dm.b * (0.7 * wave(glow_s, 0.0) + 0.3 * wave(glow_s * 0.41, 0.3));

	// snopy światła w tle
	float ray = texture(fog, vec2(q.x * 1.6 - q.y * 0.06 + loop, 0.83)).r - 0.5;
	col *= 1.0 + ray * shafts * lm.b * (1.0 - 0.4 * UV.y);

	vec2 src = at * art_px;
	for (int i = 0; i < 8; i++) {
		vec4 s = lights[i];
		if (s.z > 0.0) {
			vec4 tint = light_tint[i];
			vec3 hue = tint.a < 0.5 ? air : tint.a < 1.5 ? tint.rgb : textureLod(plate, s.xy / art_px, 0.0).rgb;
			float d = length(src - s.xy) / s.z;
			col *= 1.0 + s.w * light_kind[i].y * (1.0 - smoothstep(0.9, 1.7, d));
			col += hue * max(s.w, 0.0) * light_kind[i].x * exp(-d * 0.9);
		}
	}

	// bąbelki w szkle
	float drops = bubble(px + look * 0.5, CELL, 1.0) + 0.6 * bubble(px + look * 0.2 + 29.0, CELL * 0.7, 2.0);
	col += air * drops * bubbles * dm.b;
	col += air * flash * (0.3 * dm.b + 0.42 * exp(-pow(far / flash_px, 2.0)));
	col += (hash(px) - 0.5) / 255.0; // ciemne przejścia nie mają pasków
	COLOR.rgb = mix(still, col, smoothstep(0.0, 1.0, amount));
}
