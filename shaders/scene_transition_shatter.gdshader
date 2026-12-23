// Pęknięcie (SceneTransition3D, „shatter”): stary ekran (`old_tex`, zrzut w pełnej ostrości) leży na licach brył
// kryształu wyliczonych w three.js. Taśmy: `light` – boki, odbicia i rysy (na czerni), `ids` – numer bryły widocznej
// licem (0 pusto, 255 bok/tył), `xf` – macierze ekran → UV (kolumny po 1 texelu RGBAF: x = bryła × 3, y = klatka).
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform sampler2D light : filter_linear, repeat_disable;
uniform sampler2D ids : filter_nearest, repeat_disable;
uniform sampler2D xf : filter_nearest, repeat_disable;
uniform sampler2D old_tex : filter_linear, repeat_disable;
uniform vec2 grid = vec2(4.0, 9.0);
uniform vec2 frame_px = vec2(960.0, 540.0);
uniform float frame = 0.0;
uniform vec2 cover = vec2(1.0);
// Zabarwienie lic w locie (rośnie) – obraz „zastyga” w krysztale.
uniform vec4 tint : source_color = vec4(0.6, 0.45, 0.8, 1.0);
uniform float tint_k : hint_range(0.0, 1.0) = 0.0;

// Kolor i krycie jednego texela mapy brył, policzone dokładnie dla punktu `p` (0..1 klatki).
vec4 shard(ivec2 t, vec2 p, ivec2 org, int f) {
	t = clamp(t, ivec2(0), ivec2(frame_px) - 1);
	int id = int(texelFetch(ids, org + t, 0).r * 255.0 + 0.5);
	if (id == 0) {
		return vec4(0.0);
	}
	if (id == 255) {
		return vec4(0.0, 0.0, 0.0, 1.0);
	}
	int x = (id - 1) * 3;
	vec3 h = texelFetch(xf, ivec2(x, f), 0).xyz * p.x + texelFetch(xf, ivec2(x + 1, f), 0).xyz * p.y
			+ texelFetch(xf, ivec2(x + 2, f), 0).xyz;
	vec2 uv = (h.xy / h.z - 0.5) / cover + 0.5;
	vec3 c = textureLod(old_tex, clamp(uv, 0.0, 1.0), 0.0).rgb;
	return vec4(mix(c, (c * 0.75 + 0.06) * tint.rgb * 1.5, tint_k), 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * cover + 0.5;
	int f = int(frame + 0.001);
	ivec2 org = ivec2(f % int(grid.x), f / int(grid.x)) * ivec2(frame_px);
	// krawędzie brył wygładzone: średnia ważona z 4 texeli mapy numerów
	vec2 q = p * frame_px - 0.5;
	ivec2 b = ivec2(floor(q));
	vec2 w = smoothstep(0.0, 1.0, fract(q));
	vec4 c = mix(mix(shard(b, p, org, f), shard(b + ivec2(1, 0), p, org, f), w.x),
			mix(shard(b + ivec2(0, 1), p, org, f), shard(b + ivec2(1, 1), p, org, f), w.x), w.y);
	vec2 l = clamp(p * frame_px, vec2(0.5), frame_px - 0.5) + vec2(org);
	COLOR = vec4(c.rgb + textureLod(light, l / (grid * frame_px), 0.0).rgb, c.a);
}
