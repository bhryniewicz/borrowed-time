// Stwór i boss na sali (29.12.2026): podbite tony ciała, ciemny kontur tuszem wokół sylwetki, za nim cienka jasna krawędź
// (mocniejsza od góry) i słaba poświata; błysk trafienia / odcień dymu tylko na ciele – kontur zostaje ciemny. Okna, przez
// które widać stwory idące za bossem, gaszą całość. Liczby: data/balance.json → ui.creature_look i ui.creature_outline
// (scripts/ui/creature_look.gd). Bez czasu – „Ogranicz ruch” nic nie zmienia.
// Kontur mieści się w kadrze taśmy; sąsiednie klatki atlasu odcina REGION_RECT.
shader_type canvas_item;

const int DIRS = 8;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float gain = 1.0;  // jasność ciała
uniform float gamma = 1.0;  // < 1 podnosi półcienie, czerń obrysu zostaje
uniform bool outline = false;
uniform vec4 line_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float line_px = 2.0;
uniform float line_alpha : hint_range(0.0, 1.0) = 1.0;
uniform vec4 edge_color : source_color = vec4(1.0);
uniform float edge_px = 1.0;  // za konturem
uniform float edge_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float edge_low : hint_range(0.0, 1.0) = 0.5;  // część siły jasnej krawędzi od dołu
uniform float halo_px = 7.0;
uniform float halo_alpha : hint_range(0.0, 1.0) = 0.0;
uniform vec4 windows[4];  // x, y, rx, ry w px węzła; rx 0 = brak
uniform float window_alpha : hint_range(0.0, 1.0) = 1.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

// Krycie sylwetki w punkcie; poza kadrem klatki 0. Makro, bo TEXTURE nie może być argumentem funkcji; jawne pochodne,
// bo próbki są za warunkiem.
#define COVER(uv) (textureGrad(TEXTURE, clamp(uv, REGION_RECT.xy, REGION_RECT.xy + REGION_RECT.zw), gx, gy).a \
	* inside(uv, REGION_RECT))

float inside(vec2 uv, vec4 region) {
	vec2 k = step(region.xy, uv) * step(uv, region.xy + region.zw);
	return k.x * k.y;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 px = fwidth(UV) / max(fwidth(at), vec2(0.0001));  // UV na px węzła
	vec2 gx = dFdx(UV);
	vec2 gy = dFdy(UV);
	vec3 body = mix(pow(t.rgb, vec3(gamma)) * gain, flash_color.rgb, amount);
	vec4 back = vec4(0.0);  // kontur, krawędź i poświata pod ciałem (kolor już przemnożony)
	if (outline && t.a < 0.99) {  // pełne ciało zasłania kontur
		float line = 0.0;
		float edge = 0.0;
		float below = 0.0;  // sylwetka leży pod tym pikselem = krawędź od góry
		float far = 0.0;
		for (int i = 0; i < DIRS; i++) {
			float a = TAU * float(i) / float(DIRS);
			vec2 d = vec2(cos(a), sin(a));
			line += COVER(UV + d * line_px * px);
			float n = COVER(UV + d * (line_px + edge_px) * px);
			edge += n;
			below += n * d.y;
			far += COVER(UV + d * halo_px * px);
		}
		float up = mix(edge_low, 1.0, smoothstep(-1.2, 1.2, below));
		float light = max(min(edge * 0.5, 1.0) * edge_alpha, (edge + far) / float(DIRS * 2) * halo_alpha) * up;
		float ink = min(line * 0.5, 1.0) * line_alpha;  // jedna z ośmiu próbek = brzeg linii, stąd wygładzenie
		back = vec4(line_color.rgb * ink + edge_color.rgb * light * (1.0 - ink), ink + light * (1.0 - ink));
	}
	float alpha = t.a + back.a * (1.0 - t.a);
	vec3 c = (body * t.a + back.rgb * (1.0 - t.a)) / max(alpha, 0.001);
	for (int i = 0; i < 4; i++) {
		vec4 w = windows[i];
		if (w.z > 0.0) {
			alpha *= mix(window_alpha, 1.0, smoothstep(0.55, 1.0, length((at - w.xy) / w.zw)));
		}
	}
	COLOR = vec4(c, alpha);
}
