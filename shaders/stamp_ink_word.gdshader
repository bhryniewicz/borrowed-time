// Słowo i linie wbite w odcisk stempla (BonusStampInk): maska z gry (napis z tr(), biel = guma) dostaje nierówny brzeg
// gumy, tusz zebrany na krawędziach oraz ton, przetarcia i ubytki z arkusza farby (`ink`) – te same co reszta odcisku.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D ink : filter_linear, repeat_disable;
uniform vec2 size_px = vec2(960.0, 474.0);  // jednostki pliku odcisku
uniform vec4 tint = vec4(1.0);  // mnożnik tuszu i krycie całości
uniform vec4 hot_color : source_color = vec4(1.0);
uniform float hot = 0.0;  // rozżarzenie napisu (akcent)

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float n2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y) - 0.5;
}

void fragment() {
	vec2 px = 1.0 / size_px;
	vec2 p = UV * size_px;
	vec2 d = vec2(n2(p / 30.0 + 11.0) + n2(p / 150.0 + 5.0), n2(p / 30.0 + 47.0) + n2(p / 150.0 + 23.0)) * 4.2;
	d.x *= 0.35;  // w poziomie słabiej – kreski po obu stronach napisu mają zostać równe
	vec2 uv = UV + d * px;
	float m = texture(TEXTURE, uv).r;
	float core = 0.0;  // rozmyta maska – środek kreski
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5235988;
		core += texture(TEXTURE, uv + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 8.0 : 4.5) * px).r / 12.0;
	}
	float edge = clamp(m - core, 0.0, 1.0);
	vec4 k = texture(ink, UV);
	vec3 rgb = (k.rgb - edge * 0.26 * vec3(1.0, 0.2, 0.2)) * tint.rgb;
	float cover = 1.0 - (1.0 - k.a) * 0.72;  // litery odbite ciut mocniej niż ramka (czytelność)
	COLOR = vec4(mix(rgb, hot_color.rgb, hot), cover * m * tint.a);
}
