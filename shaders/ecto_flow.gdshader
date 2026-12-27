// Ektoplazma w szkle panelu bojowego b (27.12.2026, scripts/ui/battle_panel_b.gd). Maska z pack.py: R – grubość płynu,
// G – numer obszaru × 20 (1 zbiornik, 2–5 wzierniki, 6–12 słoje zaklęć), B – wysokość w obszarze, A – kształt.
// Szum: R smugi, G włókna, B bąble. Twarde stopnie tonów jak w farbie panelu; `t` podaje skrypt (skoki klatek, zero przy
// „Ogranicz ruch”), `level` – ładunek, `fill` – napełnienie słojów, `wisp` – dusze w zbiorniku (x, y, klatka, krycie).
shader_type canvas_item;

uniform sampler2D noise_tex : repeat_enable, filter_nearest;
uniform sampler2D wisp_tex : filter_nearest;
uniform vec2 size_px = vec2(519.0, 812.0);
uniform float t = 0.0;
uniform float level = 0.0;
uniform float fill[7];
uniform vec4 wisp[3];
uniform vec2 center = vec2(259.0, 405.0);
uniform float radius = 9999.0;
uniform vec4 deep : source_color;
uniform vec4 low : source_color;
uniform vec4 mid : source_color;
uniform vec4 high : source_color;

const vec2 TANK = vec2(259.0, 97.0);
const vec2 WISP = vec2(34.0, 46.0);

vec3 tone(float k) {
	k = floor(clamp(k, 0.0, 4.0) * 3.0 + 0.5) / 3.0;
	if (k < 1.0) return mix(deep.rgb * 0.35, deep.rgb, k);
	if (k < 2.0) return mix(deep.rgb, low.rgb, k - 1.0);
	if (k < 3.0) return mix(low.rgb, mid.rgb, k - 2.0);
	return mix(mid.rgb, high.rgb, k - 3.0);
}

vec3 grain(vec2 p) {
	return texture(noise_tex, floor(p) / 256.0).rgb;
}

void fragment() {
	vec4 m = texture(TEXTURE, UV);
	vec2 p = floor(UV * size_px);
	int id = int(floor(m.g * 255.0 / 20.0 + 0.5));
	if (m.a < 0.5 || distance(p, center) > radius) {
		discard;
	}
	float top = level;
	vec3 a;
	vec3 b;
	if (id == 1) {  // obrót w walcu: warstwa z przodu i z tyłu w przeciwne strony
		float u = asin(clamp((p.x - TANK.x) / TANK.y, -1.0, 1.0));
		a = grain(vec2(u * 74.0 + t * 17.0, p.y + sin(u * 2.0 + t * 0.6) * 7.0));
		b = grain(vec2(91.0 - u * 58.0 + t * 11.0, p.y * 0.8 + t * 6.0));
	} else if (id < 6) {
		a = grain(vec2(p.x + float(id) * 47.0, p.y + t * 34.0));
		b = grain(vec2(p.x * 1.3 + float(id) * 23.0 + sin(p.y * 0.08 + t) * 4.0, p.y * 0.7 + t * 21.0));
	} else {
		top = fill[id - 6];
		a = grain(vec2(p.x + sin(p.y * 0.1 + t + float(id)) * 3.0, p.y + t * 9.0));
		b = grain(vec2(p.x + 120.0, p.y * 0.9 + t * 15.0));
	}
	float wave = (sin(p.x * 0.11 + t * 2.1) + sin(p.x * 0.047 - t * 1.3)) * (id == 1 ? 0.011 : 0.018);
	float depth = top <= 0.0 ? -1.0 : top + wave - m.b;
	vec4 col = vec4(0.0);
	float k = 0.3 + m.r * 1.0 + a.r * a.r * 2.3 + b.r * 0.55 + (a.g * 0.75 + b.g * 0.35) * m.r - 0.45;
	k += max(0.0, 0.22 - m.b) * 1.6;
	if (depth > 0.0) {
		col = vec4(tone(k + step(0.72, a.b) * 0.9), 0.94);
		float lip = id == 1 ? 0.014 : 0.03;
		if (depth < lip && m.b < 0.96) {
			col.rgb = high.rgb;
		}
	} else {  // nad płynem: mgła, im bliżej lustra, tym gęstsza
		float fog = a.r * exp(depth * 5.0) * (top > 0.0 ? 0.7 : 0.16);
		col = vec4(tone(k * 0.7), floor(fog * 8.0) / 8.0);
	}
	if (id == 1) {
		for (int i = 0; i < 3; i++) {
			vec2 q = p - floor(wisp[i].xy - WISP * 0.5);
			if (wisp[i].w > 0.0 && q.x >= 0.0 && q.y >= 0.0 && q.x < WISP.x && q.y < WISP.y) {
				vec4 w = texture(wisp_tex, (vec2(q.x + wisp[i].z * WISP.x, q.y) + 0.5) / vec2(WISP.x * 4.0, WISP.y));
				float al = w.a * wisp[i].w;
				col = vec4(mix(col.rgb, w.rgb, al), max(col.a, al));
			}
		}
	}
	COLOR = col;
}
