// Przejścia biurowe (SceneTransition3D: stamp, portcullis). Ekran gry (żywy, z tego, co już narysowano pod spodem) leży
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

// Obrazek na kartce malowany jak ilustracje (autor 24.12.2026): im mocniejsze światło sceny, tym szerszy pędzel.
uniform float brush_px = 0.0;

const int TAPS = 12;
const int SIDES = 6;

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

vec3 page_at(vec2 p, float t) {
	vec3 h = mix(page_a * vec3(p, 1.0), page_b * vec3(p, 1.0), t);
	vec2 uv = (h.xy / h.z - 0.5) / mix(cover, vec2(1.0), lit) + 0.5;
	return textureLod(screen_tex, clamp(uv, vec2(0.001), vec2(0.999)), 0.0).rgb;
}

// Plamy pędzla (Kuwahara): z sześciu wycinków koła wygrywają gładkie – druk się zlewa, granice plam zostają.
vec3 painted(vec2 p) {
	float r = brush_px * smoothstep(0.0, 1.0, lit);
	vec3 num = vec3(0.0);
	float den = 0.0;
	for (int s = 0; s < SIDES; s++) {
		vec3 m = vec3(0.0);
		float sq = 0.0;
		for (int i = 0; i < 8; i++) {
			float d = r * sqrt((float(i) + 0.5) / 8.0);
			float a = (float(s) + fract(float(i) * 0.618 + 0.3) * 1.3 - 0.15) * TAU / float(SIDES);
			vec3 c = page_at(p + vec2(cos(a), sin(a)) * d / vec2(1920.0, 1080.0), fract(float(i) * 0.381966 + 0.2));
			m += c;
			sq += dot(c, c);
		}
		m /= 8.0;
		float w = 1.0 / (0.004 + max(sq / 8.0 - dot(m, m), 0.0));
		w *= w;
		num += m * w;
		den += w;
	}
	return num / den;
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
		// poza kadrem taśmy odbicie, nie rozciągnięty brzeg (smugi przy szybkim ruchu kamery)
		vec2 rim = 3.0 / frame_px;
		vec2 q = rim + (1.0 - abs(1.0 - abs((w.xy / w.z - rim) / (1.0 - 2.0 * rim)))) * (1.0 - 2.0 * rim);
		q = clamp(q, 0.5 / frame_px, 1.0 - 0.5 / frame_px);
		vec2 at = (vec2(mod(frame, grid.x), floor(frame / grid.x)) + q) / grid;
		s = textureLod(scene_tex, at, 0.0).rgb;
		k = textureLod(shade_tex, at, 0.0).rgb;
	}
	// zapis stratny: prawie biały = pełny ekran, prawie czarny = zakryty
	k = clamp((k - 0.012) / 0.976, 0.0, 1.0);
	vec3 on_page = brush_px * lit > 0.5 ? mix(page(p), painted(p), smoothstep(0.0, 0.35, lit)) : page(p);
	// najjaśniejsze miejsca ekranu schodzą do bieli namalowanego papieru
	float bright = smoothstep(0.25, 0.85, dot(on_page, vec3(0.333))) * lit * step(0.5, brush_px);
	on_page *= mix(vec3(1.0), vec3(0.76, 0.69, 0.71), bright);
	COLOR = vec4((s + k * on_page) * gain, 1.0);
}
