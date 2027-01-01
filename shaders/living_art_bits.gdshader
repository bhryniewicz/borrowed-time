// Drobiny ożywionej ilustracji (scripts/ui/living_art_bits.gd): kurz, iskry, krople, kartki, popiół.
// COLOR wierzchołków: R jasność, G razy mapa dymu poza polem, B ile świeci (0 kryje, 1 dodaje światło), A krycie.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform sampler2D smoke_map : filter_linear, repeat_disable; // R pełno, G razy `out` źródła
uniform sampler2D plate : filter_linear, repeat_disable;
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform vec2 air_at = vec2(0.0);
uniform vec4 own_air = vec4(0.0);
uniform float flash = 0.0;

varying vec2 at;
varying vec4 tint;

void vertex() {
	at = VERTEX / art_px;
	tint = COLOR;
}

void fragment() {
	vec4 bit = texture(TEXTURE, UV);
	vec3 air = mix(textureLod(plate, air_at / art_px, 0.0).rgb, own_air.rgb, own_air.a);
	vec2 room = texture(smoke_map, at).rg;
	vec3 here = textureLod(plate, at, 0.0).rgb;
	vec3 lit = air * bit.r * tint.r;
	lit = mix(mix(lit, here * bit.r, 0.3), lit, tint.b) + air * flash * 0.35;
	float a = bit.a * tint.a * max(room.r, room.g * tint.g);
	COLOR = vec4(lit * a, a * (1.0 - tint.b));
}
