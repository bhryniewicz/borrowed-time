// Przedmiot pierwszego planu (TabBackdrop.Prop – CanvasGroup): odróżnia rzecz od miękkiego tła-pomieszczenia.
// Na sylwetce grupy (wszystkie dzieci razem): lekkie podbicie kontrastu (`lift`), światło krawędzi od strony lampy
// (`rim_*`, kierunek `rim_dir` – domyślnie lewa-góra), obrys `outline_px` w kolorze `outline_color` (void) i twardy
// cień rzucony `drop_px` w prawo-dół (`drop_color`). Kolory podaje skrypt z tokenów Pal; px ekranu × `px_scale`.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 outline_color : source_color = vec4(0.106, 0.102, 0.114, 1.0);
uniform float outline_px = 3.0;
uniform vec4 rim_color : source_color = vec4(1.0);
uniform float rim_px = 3.0;
uniform float rim_alpha : hint_range(0.0, 1.0) = 0.5;
uniform vec2 rim_dir = vec2(-0.7071, -0.7071);
uniform vec4 drop_color : source_color = vec4(0.0, 0.0, 0.0, 0.5);
uniform vec2 drop_px = vec2(8.0, 8.0);
uniform float lift = 0.12;
uniform float px_scale = 1.0;

float a_at(vec2 uv) {
	return textureLod(screen_texture, uv, 0.0).a;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * px_scale;
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	c.rgb = clamp((c.rgb - 0.5) * (1.0 + lift) + 0.5, 0.0, 1.0);
	if (rim_px > 0.0 && c.a > 0.0) {
		float toward = a_at(SCREEN_UV + normalize(rim_dir) * rim_px * px);
		float edge = clamp(c.a - toward, 0.0, 1.0);
		c.rgb = mix(c.rgb, rim_color.rgb, edge * rim_alpha);
	}
	float o = 0.0;
	if (outline_px > 0.0) {
		for (int i = 0; i < 12; i++) {
			float ang = float(i) * 0.5235988;
			vec2 d = vec2(cos(ang), sin(ang));
			o = max(o, a_at(SCREEN_UV + d * outline_px * px));
			o = max(o, a_at(SCREEN_UV + d * outline_px * 0.5 * px));
		}
	}
	float dr = 0.0;
	if (drop_color.a > 0.0) {
		dr = a_at(SCREEN_UV - drop_px * px) * drop_color.a;
	}
	// cień pod obrysem, obrys pod rzeczą
	float ua = o + dr * (1.0 - o);
	vec3 urgb = ua > 0.0 ? (outline_color.rgb * o + drop_color.rgb * dr * (1.0 - o)) / ua : vec3(0.0);
	float fa = c.a + ua * (1.0 - c.a);
	vec3 frgb = fa > 0.0 ? (c.rgb * c.a + urgb * ua * (1.0 - c.a)) / fa : vec3(0.0);
	COLOR = vec4(frgb, fa);
}
