// Scenka przed salą bossa (BossSplash): ilustracja autora na cały ekran. Obrazu nie zmienia – tylko go przybliża,
// przesuwa bliższe miejsca mocniej od dalszych (mapa `depth`) i puszcza przed nim i za postacią mgłę w barwie samej
// ilustracji. `art` bywa ożywiona (LivingArt w SubViewport, bez mipmap), barwa mgły idzie zawsze z pliku `still`. `mist` 0…1 zalewa ekran mgłą (wejście i wyjście), `light` 0…1 wygasza do `dark`.
shader_type canvas_item;

uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D still : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : filter_linear, repeat_disable;
uniform sampler2D fog : filter_linear, repeat_enable;
uniform vec2 size_px = vec2(1920.0, 1080.0);
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform float zoom = 1.06;
uniform float push = 0.0; // o tyle mocniej rosną najbliższe miejsca
uniform vec2 look = vec2(0.0); // przesunięcie najbliższych miejsc (px)
uniform float t = 0.0;
uniform float mist = 0.0;
uniform float light = 1.0;
uniform float breath = 0.0; // oddech świateł
uniform vec4 dark : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * size_px;
	vec2 full = art_px * max(size_px.x / art_px.x, size_px.y / art_px.y);
	float d = texture(depth, p / (full * zoom) + 0.5).r;
	vec2 at = (p - look * (d - 0.3)) / (full * (zoom + push * d)) + 0.5;
	vec3 col = texture(art, at).rgb;
	float hot = smoothstep(0.28, 0.6, max(col.r, max(col.g, col.b)));
	col *= 1.0 + breath * hot;

	vec2 q = p / 1080.0;
	float far = texture(fog, q * vec2(0.52, 0.8) + vec2(t * 0.008, 0.1)).r;
	float near = texture(fog, q * vec2(0.36, 0.7) + vec2(-t * 0.017, 0.45 + t * 0.003)).r;
	float low = smoothstep(0.35, 1.0, UV.y);
	float veil = smoothstep(0.45, 1.0, far) * 0.4 * (1.0 - d);
	veil = max(veil, smoothstep(0.35, 0.95, near) * (0.08 + 0.62 * low));
	float flood = smoothstep(0.0, 0.45, mist * 1.45 - (1.0 - mix(far, near, 0.5)));
	veil = max(veil, flood);
	float wisp = texture(fog, q * 1.1 + vec2(t * 0.02, 0.7)).r;
	float curl = texture(fog, q * 0.8 + vec2(0.3, t * 0.02)).r;
	// barwa powietrza: rozmyta ilustracja skręcona kłębami, żeby w pełnej mgle nie było widać siatki pomniejszenia
	vec2 swirl = at + (vec2(wisp, curl) - 0.5) * vec2(0.2, 0.3);
	vec3 air = textureLod(still, swirl, 5.0).rgb * 0.6 + textureLod(still, swirl.yx * vec2(-0.1, 0.1) + swirl, 7.0).rgb * 0.65;
	air = (air + 0.015) * (0.6 + 0.85 * mix(near, wisp, 0.5));
	col = mix(col, air, clamp(veil, 0.0, 1.0));
	COLOR = vec4(mix(dark.rgb, col, light), COLOR.a);
}
