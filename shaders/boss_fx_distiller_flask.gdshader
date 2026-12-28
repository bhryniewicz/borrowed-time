// Kolba Głównego destylatora (scripts/ui/boss_fx/distiller.gd): płyn do poziomu `level` na malowanym szkle. Na postaci
// `map` mówi, który punkt szkła widać w pikselu (R, G) i co je zasłania (A); przy pasku i nad głową mapy nie ma i kolba
// stoi na wprost. Wrzenie, blask i pęknięcia to też stan umiejętności. `still` = „Ogranicz ruch”.
shader_type canvas_item;

uniform sampler2D glass : source_color, filter_linear_mipmap, repeat_disable;  // dwie klatki: puste, pełne
uniform sampler2D map : filter_linear, repeat_disable;
uniform vec4 cell = vec4(0.0);  // wycinek mapy: róg i rozmiar 0–1; rozmiar 0 = bez mapy
uniform float level : hint_range(0.0, 1.0) = 0.0;
uniform float boil : hint_range(0.0, 1.0) = 0.0;
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform float time_s = 0.0;
uniform bool still = false;
uniform vec4 pale : source_color = vec4(0.80, 0.92, 0.72, 1.0);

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

float bubbles(vec2 p, float t) {
	float b = 0.0;
	for (int k = 0; k < 3; k++) {
		float s = 2.4 + float(k) * 1.5;
		vec2 q = vec2(p.x * s + float(k) * 3.7, p.y * s * 0.7 - t * (1.6 + float(k) * 0.7));
		vec2 id = floor(q);
		vec2 c = vec2(0.5 + 0.3 * sin(t * 3.0 + hash(id) * 6.3), 0.5);
		float r = 0.16 + 0.24 * hash(id + 7.0);
		float d = length(fract(q) - c);
		b = max(b, step(0.62, hash(id + 3.0)) * smoothstep(r, r - 0.12, d) * (0.35 + 0.65 * smoothstep(r - 0.2, r - 0.04, d)));
	}
	return b;
}

void fragment() {
	vec2 e = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);  // y w górę
	float a = 1.0;
	if (cell.z > 0.0) {
		vec4 m = textureLod(map, cell.xy + UV * cell.zw, 0.0);
		e = m.rg * 2.0 - 1.0;
		a = m.a;
	}
	float t = still ? 0.0 : time_s;
	vec2 g = vec2(e.x, -e.y) * 0.5 / 1.04 + 0.5;
	vec4 empty = texture(glass, vec2(g.x * 0.5, g.y));
	vec4 full = texture(glass, vec2(g.x * 0.5 + 0.5, g.y));
	float top = mix(-0.78, 0.82, level);
	float amp = 0.018 + 0.05 * boil;
	float line = top + amp * sin(e.x * 6.0 + t * 4.0) + amp * 0.6 * sin(e.x * 11.0 - t * 6.5);
	float wet = step(0.001, level) * smoothstep(line + 0.03, line - 0.03, e.y);
	vec3 c = mix(empty.rgb, full.rgb, wet);
	// tafla: spłaszczona elipsa na wysokości płynu
	float w = sqrt(max(1.0 - top * top, 0.03));
	float d = length(vec2(e.x / w, (e.y - line) / 0.13));
	float open = step(0.001, level);
	c = mix(c, pale.rgb * 0.42, open * smoothstep(1.0, 0.9, d) * 0.75);
	c += pale.rgb * open * smoothstep(0.22, 0.0, abs(d - 0.97)) * (e.y < line ? 0.55 : 0.2) * (0.6 + 0.5 * vnoise(e * 7.0));
	if (boil > 0.0) {
		c += pale.rgb * wet * bubbles(e, t) * boil * 0.42 * smoothstep(1.0, 0.7, length(e));
		c *= 1.0 + boil * wet * (0.18 + 0.14 * sin(t * 7.0));
	}
	c = mix(c, c * 1.35 + pale.rgb * 0.22, glow);
	if (crack > 0.0) {
		vec2 k = e - vec2(0.1, 0.05);
		float r = length(k);
		float ray = abs(fract(atan(k.y, k.x) * 1.12 + 0.9 * vnoise(k * 2.6 + 5.0) + 0.25 * vnoise(k * 9.0)) - 0.5) * r;
		float net = abs(vnoise(k * 4.2 + 9.0) - 0.5) * 0.35;
		float cut = smoothstep(0.045, 0.012, min(ray, net + 0.02)) * step(r, crack * 1.5);
		c = mix(c, vec3(0.05, 0.06, 0.06), smoothstep(0.09, 0.03, min(ray, net + 0.05)) * step(r, crack * 1.5) * 0.55);
		c = mix(c, pale.rgb, cut * 0.9);
	}
	float edge = cell.z > 0.0 ? 1.0 : max(empty.a, full.a);
	COLOR = vec4(c, a * edge * COLOR.a);
}
