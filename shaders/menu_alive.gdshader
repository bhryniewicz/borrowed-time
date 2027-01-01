// Tło menu głównego „na żywo” (MenuBackdrop): ta sama ilustracja, poruszona jak żywa scena. Przy `amount` = 0 obraz jest
// bez zmian. Kadr w ruchu jest odrobinę bliżej (`over`), więc może płynąć (`pan`) bez odsłaniania brzegów. Każdy ruch to całkowita liczba obrotów na pętlę `loop` (0…1), więc pętla nie ma szwu.
// Mapy: art/v3/menu_anim/gen_menu_masks.py. Liczby: balance.json → ui.menu_anim.
shader_type canvas_item;

const int PARTS = 15;

uniform sampler2D depth_map : filter_linear, repeat_disable; // głębia, faza świecy, język płomienia
uniform sampler2D sway_map : filter_linear, repeat_disable; // tkaniny, oddech, faza
uniform sampler2D light_map : filter_linear, repeat_disable; // świece, okna, mgła
uniform sampler2D fog : filter_linear, repeat_enable;
uniform sampler2D plate : filter_linear, repeat_disable; // ta sama ilustracja z tłem domalowanym pod częściami
uniform sampler2D parts : filter_linear, repeat_disable; // wycięte części: koło, głowy, ręce z papierami
uniform vec4 part_box[PARTS]; // miejsce na ilustracji: x, y, szer., wys. (px)
uniform vec4 part_at[PARTS]; // róg w atlasie x, y; oś obrotu x, y (px)
uniform vec4 part_pose[PARTS]; // cos i sin obrotu, przesunięcie x, y (px)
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
uniform vec2 pan = vec2(0.0); // przesunięcie całego kadru (px)
uniform float over = 0.0; // zapas kadru (ułamek)
uniform vec4 flames[4]; // knot świecy x, y (px), wielkość, faza
uniform float flame_h = 34.0; // wysokość dorysowanego języka ognia (px)
uniform float flame_lit = 0.75; // jasność języka ognia
uniform float halo = 0.2; // pulsująca poświata świec
uniform float beam = 0.1; // smugi światła z okien
uniform float gust = 0.0; // podmuch: −1…1, kładzie płomienie i tkaniny
uniform vec2 dim_lamp = vec2(-1.0, 0.0); // która świeca mruga, jak mocno
uniform vec2 sheet_at = vec2(0.0); // lecąca kartka: środek (px)
uniform vec4 sheet_axes = vec4(1.0, 0.0, 0.0, 1.0); // jej boki (px)
uniform float sheet_a = 0.0;
uniform vec4 quiet = vec4(0.0); // napisy menu (px ekranu: środek, pół rozmiaru) – tu nic nie lata
uniform vec4 quiet_logo = vec4(0.0); // tak samo znak firmy (kurz)
uniform vec3 gold : source_color = vec3(0.78, 0.62, 0.32);

const vec2 ART = vec2(1920.0, 1080.0);
const float EDGE = 70.0; // px: przy brzegu obraz stoi, żeby nie odsłonić pustego
const vec3 AIR = vec3(0.075, 0.085, 0.09);
const float CELL = 76.0;
const vec3 BEAM = vec3(0.34, 0.62, 0.38);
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
	return step(0.3, hash(id + 3.1)) * lit * 0.45 * (1.0 - smoothstep(0.0, 3.5 + 3.5 * b * b, r));
}

// smuga z okna: równoległobok w dół w prawo, rozmyty coraz mocniej, z cieniami szprosów
float shaft(vec2 p, float x0, float x1, float y0, float cross_) {
	float down = (p.y - y0) / 620.0;
	float u = (p.x - (p.y - y0) * 0.62 - x0) / (x1 - x0);
	float soft = 0.12 + 0.35 * clamp(down, 0.0, 1.0);
	float bar = 1.0 - cross_ * exp(-pow((u - 0.45) / (0.08 + 0.14 * clamp(down, 0.0, 1.0)), 2.0));
	return smoothstep(-soft, soft, u) * (1.0 - smoothstep(1.0 - soft, 1.0 + soft, u)) * bar
		* smoothstep(-0.25, 0.25, down) * (1.0 - smoothstep(0.35, 1.0, down));
}

// ilustracja z częściami ustawionymi w pozach: sztywny obrót wokół osi, bez rozciągania
vec3 scene(vec2 at) {
	vec3 col = texture(plate, at / ART).rgb;
	vec2 size = vec2(textureSize(parts, 0));
	for (int i = 0; i < PARTS; i++) {
		vec4 pose = part_pose[i];
		vec2 d = at - part_at[i].zw - pose.zw;
		vec2 q = vec2(d.x * pose.x + d.y * pose.y, d.y * pose.x - d.x * pose.y) + part_at[i].zw - part_box[i].xy;
		if (q.x < 0.5 || q.y < 0.5 || q.x > part_box[i].z - 0.5 || q.y > part_box[i].w - 0.5) {
			continue;
		}
		vec4 c = textureLod(parts, (q + part_at[i].xy) / size, 0.0);
		col = mix(col, c.rgb, c.a);
	}
	return col;
}

void fragment() {
	vec2 scr = UV * ART;
	vec2 px = scr + (ART * 0.5 - scr) * over * amount - pan * amount;
	vec2 uv = px / ART;
	vec3 dm = texture(depth_map, uv).rgb;
	vec3 sm = texture(sway_map, uv).rgb;
	vec3 lm = texture(light_map, uv).rgb;

	vec2 off = look * (dm.r - 0.3) + (px - ART * 0.5) * push * dm.r;
	off.x += sm.r * sway_px * (0.7 * wave(sway_s, -sm.b) + 0.3 * wave(sway_s * 0.43, -sm.b * 1.7) + 0.8 * gust);
	off += sm.g * clerk_px * vec2(wave(clerk_s * 2.7, sm.b), 0.5 + 0.5 * wave(clerk_s, sm.b)) * vec2(1.0, -1.0);
	off.x += dm.b * flame_px * (0.6 * wave(1.1, dm.g) + 0.4 * wave(0.47, dm.g * 3.0));
	vec2 rim = min(px, ART - px);
	off *= smoothstep(0.0, EDGE, rim.x) * smoothstep(0.0, EDGE, rim.y) * amount;
	vec2 at = px - off; // to miejsce ilustracji
	vec3 art = scene(at);
	vec3 col = art;
	vec2 away = abs(scr - quiet.xy) - quiet.zw;
	float open_air = smoothstep(0.0, 50.0, max(away.x, away.y));
	away = abs(scr - quiet_logo.xy) - quiet_logo.zw;
	open_air *= smoothstep(0.0, 30.0, max(away.x, away.y));

	// mgła: dwie warstwy w przeciwne strony, kłęby jaśniejsze niż przerwy
	vec2 q = px / 1080.0;
	float n1 = texture(fog, q * vec2(0.5, 0.8) + vec2(-loop * 3.0, 0.1)).r;
	float n2 = texture(fog, q * vec2(0.8, 1.1) + vec2(loop * 2.0, loop + 0.45)).r;
	float haze = n1 + n2 - 0.9;
	haze *= haze < 0.0 ? 0.4 : 1.0; // przerwy nie robią czarnych dziur
	col += (col + AIR) * haze * mist * lm.b;

	// okna: za szybą suną chmury, światło oddycha
	float cloud = texture(fog, q * vec2(0.55, 0.3) + vec2(-loop * 6.0, 0.3)).r - 0.5;
	float sky = 1.0 + window_light * (cloud * 2.2 + 0.35 * wave(9.0, 0.0));
	col *= mix(1.0, max(sky, 0.25), lm.g);

	// smugi z okien kładą się w głąb sali
	float ray = shaft(px, 340.0, 386.0, 300.0, 0.0) + shaft(px, 468.0, 606.0, 300.0, 0.35);
	ray *= max(sky, 0.2);
	ray *= 0.75 + 0.5 * texture(fog, q * vec2(1.2, 0.7) + vec2(loop * 2.0, -loop)).r;
	col += BEAM * ray * beam;

	// świece: każda miga własnym rytmem, poświata razem z nią; ogień to miękka plama bez krawędzi, jak w zamglonej ilustracji
	float f = 0.4 * wave(1.9, dm.g) + 0.3 * wave(0.83, dm.g * 2.0) + 0.3 * wave(0.37, dm.g * 5.0);
	float warm = clamp((art.r - art.b) * 6.0, 0.0, 1.0);
	float lit = 1.0;
	vec3 fire = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 c = flames[i];
		vec2 d = at - c.xy;
		float r2 = dot(d, d);
		if (r2 > 90000.0) {
			continue;
		}
		float beat = 0.45 * wave(1.3, c.w) + 0.3 * wave(0.61, c.w * 3.0) + 0.25 * wave(0.29, c.w * 7.0);
		float out_ = float(i) == dim_lamp.x ? dim_lamp.y : 0.0;
		float h = flame_h * c.z * (1.0 + 0.28 * beat - 0.3 * abs(gust)) * (1.0 - 0.75 * out_);
		float up = -d.y / h;
		float t = clamp(up, 0.0, 1.0);
		float lean = h * (0.16 * wave(1.7, c.w * 2.0) + 0.1 * wave(0.53, c.w - t * 0.5) + 0.3 * gust) * t * sqrt(t);
		float x = (d.x - lean) / (3.0 + h * mix(0.3, 0.2, t));
		float y = (up - 0.38) / 0.42;
		float body = exp(-x * x - y * y * (y > 0.0 ? 0.9 : 1.3));
		float aura = exp(-dot(d + vec2(-lean, h * 0.4), d + vec2(-lean, h * 0.4)) / (h * h * 0.75));
		fire += (gold * (flame_lit * body + 0.3 * aura) + vec3(0.08, 0.09, 0.06) * body * body) * (1.0 - 0.7 * out_);
		float reach = 62.0 * c.z;
		float glow = exp(-r2 / (2.0 * reach * reach)) + 0.6 * exp(-r2 / (2.0 * 400.0 * c.z * c.z));
		col += gold * glow * halo * c.z * (0.5 + 0.75 * beat) * (1.0 - out_);
		lit = min(lit, 1.0 - 0.6 * out_ * exp(-r2 / 20000.0));
	}
	col *= 1.0 + lm.r * warm * candle * f;
	col *= mix(1.0, lit, warm);
	col = 1.0 - (1.0 - clamp(col, 0.0, 1.0)) * (1.0 - min(fire, vec3(0.95)));

	// kurz widać tylko w świetle
	float motes = speck(px + look * 1.5, CELL, 1.0) + speck(px + look * 2.5 + 31.0, CELL * 1.5, 2.0);
	float fine = speck(px + look, CELL * 0.55, 3.0);
	col += (BEAM * (ray * (motes + fine) * 1.6 + motes * lm.g * 0.5) + gold * motes * lm.r) * dust * open_air;

	// kartka w locie: miękka jak reszta obrazu, jaśniejsza w smudze
	vec2 s = px - sheet_at;
	float area = sheet_axes.x * sheet_axes.w - sheet_axes.y * sheet_axes.z;
	area = abs(area) < 40.0 ? 40.0 * (area < 0.0 ? -1.0 : 1.0) : area;
	vec2 k = vec2(s.x * sheet_axes.w - s.y * sheet_axes.z, s.y * sheet_axes.x - s.x * sheet_axes.y) / area;
	k.y += 0.13 * (k.x * k.x - 0.4); // wygięta
	float soft = 0.13;
	vec2 inside = vec2(1.0) - smoothstep(vec2(1.0 - soft), vec2(1.0 + soft), abs(k));
	float face = 0.88 + 0.12 * k.y * sign(area) + 0.08 * k.x;
	vec3 paper = (vec3(0.3, 0.31, 0.3) + BEAM * (ray * 0.5 + lm.g * 0.35) + gold * lm.r * 0.3) * face;
	col = mix(col, paper, inside.x * inside.y * sheet_a * open_air);

	vec2 c2 = UV - 0.5;
	col *= 1.0 - vignette * smoothstep(0.1, 0.5, dot(c2, c2)) * (0.5 + 0.5 * wave(12.0, 0.25));
	col += (hash(scr) - 0.5) / 255.0; // ciemne przejścia nie mają pasków
	COLOR.rgb = mix(texture(TEXTURE, uv).rgb, col, amount);
}
