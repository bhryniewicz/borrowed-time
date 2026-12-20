// Snop światła podświetlający towar / komorę przy najechaniu (SpotLight, 20.12.2026 – autor: „jak lasery, tylko
// mniejsza wersja, taka ala podświetlająca”; sklep biały, Alembik zielony). Charakter jak tab_light / summon_beam:
// stożek z góry rozszerzający się w dół, miękki płaszcz + jaśniejszy rdzeń, smugi spływające w dół, ziarno pyłu,
// plama na dole (to, co oświetla). Kolor tylko z tokenów (uniform `tint`, np. Pal.BONE / Pal.GRACE). Addytywnie.
// `power` 0 = nic, 1 = pełny snop (najechanie); spoczynek = mała wartość ustawiana przez SpotLight.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 tint : source_color = vec4(0.953, 0.847, 0.847, 1.0);
uniform float t = 0.0;            // czas (s); stały przy „Ogranicz ruch”
uniform float power = 1.0;        // jasność 0..1
uniform vec2 px_size = vec2(200.0, 400.0);
uniform float top_half = 18.0;    // pół-szerokość źródła u góry (px)
uniform float bot_half = 110.0;   // pół-szerokość snopu na dole (px)
uniform float pool_y = 0.86;      // środek plamy światła (ułamek wysokości)
uniform float pool_rx = 0.42;     // promień plamy w poziomie (ułamek szerokości)
uniform float pool_ry = 0.08;     // promień plamy w pionie (ułamek wysokości)

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = UV * px_size;
	float cx = px_size.x * 0.5;
	float y = UV.y;
	float half_w = mix(top_half, bot_half, y);
	float ax = abs(p.x - cx) / max(half_w, 1.0);     // 0 oś … 1 brzeg stożka
	// płaszcz i rdzeń; oddech na falowaniu krawędzi
	float wob = 1.0 + 0.05 * sin(t * 4.0 + y * 8.0);
	float mantle = (1.0 - smoothstep(0.15, 1.0 * wob, ax)) * 0.55;
	float core = exp(-(ax * ax) / 0.045) * 0.55;
	// zanik: jasno u źródła, słabnie ku dołowi, miękko wygaszony na samej górze
	float fall = smoothstep(0.0, 0.08, y) * mix(1.0, 0.45, y);
	// smugi spływające w dół i ziarno pyłu
	float st = vnoise(vec2((p.x - cx) / 6.0, p.y / 26.0 - t * 1.8));
	float streak = 0.75 + 0.45 * smoothstep(0.3, 0.95, st);
	float dust = step(0.985, hash(floor(p / 3.0) + floor(t * 6.0))) * (1.0 - smoothstep(0.3, 1.0, ax)) * 0.5;
	float beam = (mantle + core) * fall * streak + dust * fall;
	// plama światła na dole (oświetlana rzecz / półka)
	vec2 d = vec2((UV.x - 0.5) / pool_rx, (y - pool_y) / pool_ry);
	float pool = exp(-dot(d, d) * 1.6) * 0.5;
	float a = clamp((beam + pool) * power, 0.0, 1.0);
	COLOR = vec4(tint.rgb, a);  // blend_add: dst + rgb × a
}
