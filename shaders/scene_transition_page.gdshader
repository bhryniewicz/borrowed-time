// Przejścia biurowe (SceneTransition3D: stamp, drawer, lift). Ekran gry (żywy, z tego, co już narysowano pod spodem) leży
// na kartce w scenie wyrenderowanej w three.js: kolor = scena + cień × ekran(macierz · piksel). Taśmy: `scene_tex` – scena
// z czarną kartką, `shade_tex` – ile widać ekranu razem z cieniem. Macierze liczy skrypt co klatkę gry (60 kl./s).
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_tex : filter_linear, repeat_disable;
uniform sampler2D shade_tex : filter_linear, repeat_disable;
// Ostre klatki 1920×1080 (uderzenie, zakrycie): lewa połowa – scena, prawa – cień; `still` < 0 = zwykła taśma.
uniform sampler2D still_tex : filter_linear, repeat_disable;
uniform float still = -1.0;
uniform float still_count = 2.0;
uniform vec2 grid = vec2(6.0, 6.0);
uniform vec2 frame_px = vec2(960.0, 540.0);
uniform float frame = 0.0;
// Część klatki 16:9 widoczna w oknie i światło sceny (0 = ekran 1:1, bez kadrowania i cienia).
uniform vec2 cover = vec2(1.0);
uniform float lit = 0.0;
// Piksel → miejsce na ekranie: początek i koniec migawki (rozmycie ruchu); `warp` – piksel → piksel klatki taśmy.
uniform mat3 page_a;
uniform mat3 page_b;
uniform mat3 warp;
uniform vec2 shake = vec2(0.0);
uniform float gain = 1.0;

const int TAPS = 12;

vec3 page(vec2 p) {
	vec2 sc = mix(cover, vec2(1.0), lit);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < TAPS; i++) {
		float t = (float(i) + 0.5) / float(TAPS);
		vec3 h = mix(page_a * vec3(p, 1.0), page_b * vec3(p, 1.0), t);
		vec2 uv = (h.xy / h.z - 0.5) / sc + 0.5;
		sum += textureLod(screen_tex, clamp(uv, vec2(0.001), vec2(0.999)), 0.0).rgb;
	}
	return sum / float(TAPS);
}

void fragment() {
	vec2 p = (UV - 0.5) * cover + 0.5 - shake;
	vec3 s;
	vec3 k;
	if (still >= 0.0) {
		vec2 q = clamp(p, vec2(0.0005), vec2(0.9995));
		vec2 at = vec2(q.x * 0.5, (q.y + still) / still_count);
		s = textureLod(still_tex, at, 0.0).rgb;
		k = textureLod(still_tex, at + vec2(0.5, 0.0), 0.0).rgb;
	} else {
		vec3 w = warp * vec3(p, 1.0);
		vec2 q = clamp(w.xy / w.z, 0.5 / frame_px, 1.0 - 0.5 / frame_px);
		vec2 at = (vec2(mod(frame, grid.x), floor(frame / grid.x)) + q) / grid;
		s = textureLod(scene_tex, at, 0.0).rgb;
		k = textureLod(shade_tex, at, 0.0).rgb;
	}
	// zapis stratny: prawie biały = pełny ekran, prawie czarny = zakryty
	k = clamp((k - 0.012) / 0.976, 0.0, 1.0);
	COLOR = vec4((s + k * page(p)) * gain, 1.0);
}
