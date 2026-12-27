// Stwór i boss na sali (27.12.2026): podbite tony ciała, kontur światła od tyłu z miękką poświatą (wyrzut poza sylwetkę,
// mocniejszy od góry), błysk trafienia / odcień dymu i okna, przez które widać stwory idące za bossem.
// Liczby: data/balance.json → ui.creature_look (scripts/ui/creature_look.gd). Bez czasu – „Ogranicz ruch” nic nie zmienia.
// Kontur mieści się w kadrze taśmy; sąsiednie klatki atlasu odcina REGION_RECT.
shader_type canvas_item;

const int DIRS = 8;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float gain = 1.0;  // jasność ciała
uniform float gamma = 1.0;  // < 1 podnosi półcienie, czerń obrysu zostaje
uniform vec4 rim_color : source_color = vec4(1.0);
uniform float rim_px = 2.0;
uniform float rim_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float rim_low : hint_range(0.0, 1.0) = 0.5;  // część siły konturu od dołu
uniform float halo_px = 7.0;
uniform float halo_alpha : hint_range(0.0, 1.0) = 0.0;
uniform vec4 windows[4];  // x, y, rx, ry w px węzła; rx 0 = brak
uniform float window_alpha : hint_range(0.0, 1.0) = 1.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

// Krycie sylwetki w punkcie; poza kadrem klatki 0. Makro, bo TEXTURE nie może być argumentem funkcji.
#define COVER(uv) (texture(TEXTURE, clamp(uv, REGION_RECT.xy, REGION_RECT.xy + REGION_RECT.zw)).a * inside(uv, REGION_RECT))

float inside(vec2 uv, vec4 region) {
	vec2 k = step(region.xy, uv) * step(uv, region.xy + region.zw);
	return k.x * k.y;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 px = fwidth(UV) / max(fwidth(at), vec2(0.0001));  // UV na px węzła
	float near = 0.0;
	float far = 0.0;
	float below = 0.0;  // sylwetka leży pod tym pikselem = krawędź od góry
	for (int i = 0; i < DIRS; i++) {
		float a = TAU * float(i) / float(DIRS);
		vec2 d = vec2(cos(a), sin(a));
		float n = COVER(UV + d * rim_px * px);
		near += n;
		below += n * d.y;
		far += COVER(UV + d * halo_px * px) + COVER(UV + d * halo_px * 0.5 * px);
	}
	float light = mix(rim_low, 1.0, smoothstep(-1.2, 1.2, below));
	float rim = max(min(near / float(DIRS) * 2.0, 1.0) * rim_alpha, far / float(DIRS * 2) * halo_alpha) * light;
	vec3 body = pow(t.rgb, vec3(gamma)) * gain;
	float alpha = t.a + rim * (1.0 - t.a);
	vec3 c = (body * t.a + rim_color.rgb * rim * (1.0 - t.a)) / max(alpha, 0.001);
	c = mix(c, flash_color.rgb, amount);
	for (int i = 0; i < 4; i++) {
		vec4 w = windows[i];
		if (w.z > 0.0) {
			alpha *= mix(window_alpha, 1.0, smoothstep(0.55, 1.0, length((at - w.xy) / w.zw)));
		}
	}
	COLOR = vec4(c, alpha);
}
