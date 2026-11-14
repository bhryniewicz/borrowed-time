// Tło ekranu startowego (Z16, D211) – warstwa nad ilustracją Piwnicy v3: rozmycie (mipmapy ekranu + 9 próbek),
// przyciemnienie do `void`, czerwony fad od dołu (`blood`) i zielona poświata Dusz z Zsypu (`grace`, siła z
// uniformu `glow` – puls liczy skrypt; „Ogranicz ruch” = stała wartość). Traktowane jak ilustracja v3 (D175):
// przejścia tonalne dozwolone tylko tu, w tle – UI nad nim zostaje płaskie. Kolory podaje skrypt z Pal.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_lod = 2.6;
uniform float blur_px = 7.0;
uniform float dim = 0.42;
uniform vec4 void_col : source_color;
uniform vec4 fade_col : source_color;
uniform float fade_h = 0.5;
uniform float fade_a = 0.55;
uniform vec4 glow_col : source_color;
uniform vec2 glow_pos = vec2(0.1, 0.18);
uniform vec2 glow_r = vec2(0.22, 0.38);
uniform float glow = 0.3;

void fragment() {
	vec2 st = SCREEN_PIXEL_SIZE * blur_px;
	vec3 c = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			c += textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * st, blur_lod).rgb;
		}
	}
	c /= 9.0;
	c = mix(c, void_col.rgb, dim);
	float f = smoothstep(1.0 - fade_h, 1.0, UV.y);
	c = mix(c, fade_col.rgb, f * fade_a);
	vec2 d = (UV - glow_pos) / glow_r;
	float g = clamp(1.0 - length(d), 0.0, 1.0);
	c += glow_col.rgb * g * g * glow;
	COLOR = vec4(c, 1.0);
}
