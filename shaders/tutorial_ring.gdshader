// Obrys flamastrem (samouczek, 27.12.2026): z gotowej pętli widać tylko tę część, którą flamaster już narysował.
// Punkt kreski = najbliższy punkt ścieżki `path` z manifestu (px klatki).
shader_type canvas_item;

const int N = 48;
uniform vec2 path[N];
uniform vec2 cell = vec2(260.0, 220.0); // rozmiar klatki
uniform float frames = 10.0;
uniform float done = 1.0; // 0…1 długości kreski
uniform vec4 ink : source_color = vec4(1.0);

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float show = 1.0;
	if (done < 1.0) {
		vec2 p = vec2(fract(UV.x * frames), UV.y) * cell;
		float best = 1e9;
		float at = 0.0;
		for (int i = 0; i < N - 1; i++) {
			vec2 d = path[i + 1] - path[i];
			float k = clamp(dot(p - path[i], d) / max(dot(d, d), 0.001), 0.0, 1.0);
			float r = distance(p, path[i] + d * k);
			if (r < best) {
				best = r;
				at = (float(i) + k) / float(N - 1);
			}
		}
		show = 1.0 - smoothstep(done - 0.004, done + 0.004, at);
	}
	COLOR = vec4(ink.rgb * t.rgb, ink.a * t.a * show);
}
