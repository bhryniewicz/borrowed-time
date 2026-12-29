// Kolba Głównego destylatora (scripts/ui/boss_fx/distiller.gd): wywar do poziomu `level`, płaskie plamy i twarde piksele
// jak na taśmach postaci (29.12.2026). Na postaci `map` mówi, który punkt szkła widać w pikselu (R, G – z przechyłem
// płynu z tej klatki) i czy nic go nie zasłania (A); szkło, strugę i bąble maluje taśma, tu dochodzi tylko wywar, pęknięcia
// i blask. Przy pasku i nad głową mapy nie ma: cała kolba na wprost. `still` = „Ogranicz ruch”.
shader_type canvas_item;

const vec2 GRID = vec2(56.0, 75.0);  // piksele taśmy na promień szkła

uniform sampler2D glass : source_color, filter_linear_mipmap, repeat_disable;  // dwie klatki: puste, pełne
uniform sampler2D map : filter_nearest, repeat_disable;
uniform vec4 cell = vec4(0.0);  // wycinek mapy: róg i rozmiar 0–1; rozmiar 0 = bez mapy
uniform float level : hint_range(0.0, 1.0) = 0.0;
uniform float boil : hint_range(0.0, 1.0) = 0.0;
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform float time_s = 0.0;
uniform bool still = false;
uniform vec4 pale : source_color = vec4(0.81, 0.97, 0.76, 1.0);  // barwy wywaru: data/boss_fx/distiller.json (color)
uniform vec4 murk : source_color = vec4(0.05, 0.10, 0.05, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 w = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), w.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), w.x), w.y);
}

/** Bąble: 1 – brzeg, 0,5 – środek. */
float bubbles(vec2 p, float t) {
	float b = 0.0;
	for (int k = 0; k < 3; k++) {
		float s = 2.6 + float(k) * 1.5;
		vec2 q = vec2(p.x * s + float(k) * 3.7, p.y * s * 0.8 - t * (1.6 + float(k) * 0.7));
		vec2 id = floor(q);
		float d = length(fract(q) - vec2(0.5 + 0.3 * sin(t * 3.0 + hash(id) * 6.3), 0.5));
		float r = 0.15 + 0.2 * hash(id + 7.0);
		b = max(b, step(0.6, hash(id + 3.0)) * step(d, r) * (d > r * 0.6 ? 1.0 : 0.5));
	}
	return b;
}

void fragment() {
	vec2 e = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);  // y w górę
	float a = 1.0;
	bool body = cell.z > 0.0;
	if (body) {
		vec4 m = textureLod(map, cell.xy + UV * cell.zw, 0.0);
		e = m.rg * 2.0 - 1.0;
		a = step(0.5, m.a);
	}
	e = (floor(e * GRID) + 0.5) / GRID;
	float t = still ? 0.0 : floor(time_s * 12.0) / 12.0;
	vec2 g = vec2(e.x, -e.y) * 0.5 / 1.04 + 0.5;
	vec4 empty = textureLod(glass, vec2(g.x * 0.5, g.y), 0.0);
	vec2 h = body ? (g - 0.5) * min(1.0, 0.9 / max(length(e), 0.01)) + 0.5 : g;  // przechył wychodzi poza szkło: brzeg bez obrysu
	vec4 full = textureLod(glass, vec2(h.x * 0.5 + 0.5, h.y), 0.0);
	float top = mix(-0.60, 0.84, level);
	float line = top + (0.012 + 0.045 * boil) * (sin(e.x * 6.0 + t * 4.0) + 0.6 * sin(e.x * 11.0 - t * 6.5));
	bool wet = level > 0.001 && e.y < line;
	vec3 c = wet ? full.rgb : empty.rgb;
	float ink = wet ? 1.0 : 0.0;  // na postaci tylko to, co dochodzi do malowanego szkła
	float inside = sqrt(max(1.0 - e.y * e.y, 0.0)) - abs(e.x);
	if (level > 0.001 && inside > 0.05 && abs(e.y - line) < 0.028) {  // lustro
		c = pale.rgb * (e.y > line ? 0.72 : 1.0);
		ink = 1.0;
	} else if (wet && e.y > line - 0.11 && vnoise(e * 6.0 + 3.0) > 0.42) {
		c = mix(c, pale.rgb, 0.4);
	}
	if (boil > 0.0 && wet) {
		float b = bubbles(e, t) * boil;
		c = b > 0.7 ? pale.rgb : b > 0.3 ? c * 0.72 : c * (1.0 + 0.12 * step(0.0, sin(t * 7.0)));
	}
	if (glow > 0.0) {
		c = mix(c, c * 1.3 + pale.rgb * 0.2, glow);
	}
	if (crack > 0.0) {  // promienie od środka, jak na taśmie śmierci
		vec2 k = e - vec2(0.1, 0.05);
		float r = length(k);
		float ray = abs(fract(atan(k.y, k.x) * 1.75 + 0.55 * vnoise(k * 2.6 + 5.0)) - 0.5) * r;
		float cut = min(ray, abs(vnoise(k * 4.2 + 9.0) - 0.5) * 0.35 + 0.012);
		if (r < crack * 1.5 && cut < 0.034) {
			c = cut < 0.017 ? pale.rgb : murk.rgb;
			ink = 1.0;
		}
	}
	COLOR = vec4(c, (body ? a * ink : max(empty.a, full.a)) * COLOR.a);
}
