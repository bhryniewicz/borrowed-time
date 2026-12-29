// Figura bossa z dymu (29.12.2026, pole `smoke` wpisu figury w data/assets.json, scripts/ui/boss_figure.gd). Taśma niesie
// gęstość w kanale alfa: krycie 1 = lity atrybut (zegar, zębatki, szpony) rysowany bez zmian, mniejsze = dym.
// Dym: płynne przejście do następnej klatki taśmy i wolne falowanie między klatkami, potem siatka `grain` px, kilka progów
// krycia i tonu z drobną kratką na granicach (jak shaders/boss_mist.gdshader) – sala prześwituje, bez miękkiego rozmycia.
// Jasność, błysk i okna jak w shaders/creature.gdshader; konturu nie ma. Czas z węzła – „Ogranicz ruch” podaje 0.
shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float gain = 1.0;
uniform float gamma = 1.0;
uniform vec4 windows[4];  // x, y, rx, ry w px węzła; rx 0 = brak
uniform float window_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float t = 0.0;
uniform float blend : hint_range(0.0, 1.0) = 0.0;  // droga do następnej klatki taśmy
uniform float grain = 2.0;  // px węzła na ziarno dymu
uniform float steps = 6.0;  // progi krycia
uniform float dense = 1.0;  // mnożnik krycia dymu
uniform float tones = 12.0;  // progi jasności
uniform float warp_px = 3.0;  // falowanie brzegów między klatkami
uniform float warp_speed = 0.9;
uniform float rise = 26.0;  // px/s, z jaką fala idzie w górę

varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float bayer(vec2 c) {
	ivec2 i = ivec2(mod(c, 4.0));
	const float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i.y * 4 + i.x] + 0.5) / 16.0;
}

float solid(float a) {
	return smoothstep(0.95, 0.99, a);
}

// Próbka dymu w klatce atlasu; lite piksele i sąsiednie klatki się nie liczą. Makro, bo TEXTURE nie może być argumentem.
#define SMOKE_AT(uv, region, own) smoke_of(textureLod(TEXTURE, clamp(uv, (region).xy + half_px, \
	(region).xy + (region).zw - half_px), 0.0), textureLod(TEXTURE, own, 0.0))

vec4 smoke_of(vec4 c, vec4 own) {
	if (solid(c.a) > 0.0) {  // zafalowało w atrybut: zostaje własne miejsce
		c = own;
	}
	c.a *= 1.0 - solid(c.a);
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	vec2 px = fwidth(UV) / max(fwidth(at), vec2(0.0001));  // UV na px węzła
	vec2 cell = floor(at / grain);
	vec2 mid = (cell + 0.5) * grain;
	vec2 q = mid / 46.0 + vec2(0.0, t * rise / 46.0);
	vec2 wave = vec2(vn(q + vec2(t * warp_speed * 0.3, 3.7)), vn(q + vec2(17.1, t * warp_speed * 0.2))) - 0.5;
	wave += 0.5 * (vec2(vn(q * 2.3 + 5.0), vn(q * 2.3 + 31.0)) - 0.5);
	vec2 uv = UV + (mid - at + wave * 2.0 * warp_px) * px;
	vec2 half_px = 0.5 * TEXTURE_PIXEL_SIZE;
	vec4 s = SMOKE_AT(uv, REGION_RECT, UV);
	if (blend > 0.0) {
		vec2 shift = vec2(REGION_RECT.z, 0.0);  // taśma = klatki obok siebie; po ostatniej pierwsza
		if (REGION_RECT.x + REGION_RECT.z * 1.5 > 1.0) {
			shift.x = -REGION_RECT.x;
		}
		vec4 next = SMOKE_AT(uv + shift, REGION_RECT + vec4(shift, 0.0, 0.0), UV + shift);
		s = mix(s, next.a > 0.0 || s.a < 0.3 ? next : s, blend);
	}
	float a = floor(min(s.a * dense, 0.97) * steps + bayer(cell)) / steps;
	vec3 c = pow(s.rgb / max(s.a, 0.004), vec3(gamma)) * gain;
	float lum = max(max(c.r, c.g), c.b);
	c *= max(floor(lum * tones + bayer(cell + vec2(2.0, 1.0))) / tones, 0.04) / max(lum, 0.02);
	float hard = solid(own.a);
	vec3 body = mix(c, pow(own.rgb, vec3(gamma)) * gain, hard);
	float alpha = mix(min(a, 1.0), 1.0, hard);
	for (int i = 0; i < 4; i++) {
		vec4 w = windows[i];
		if (w.z > 0.0) {
			alpha *= mix(window_alpha, 1.0, smoothstep(0.55, 1.0, length((at - w.xy) / w.zw)));
		}
	}
	vec3 flash = mix(flash_color.rgb * clamp(lum * 2.4, 0.0, 1.0), flash_color.rgb, hard);  // dym rozjaśnia się od błysku, ale zostaje dymem
	COLOR = vec4(mix(body, flash, amount * mix(0.6, 1.0, hard)), alpha * COLOR.a);
}
