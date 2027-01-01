// Kłęby dymu ożywionej ilustracji (scripts/ui/living_art_smoke.gd). Barwa z obrazu (`air_at`), COLOR wierzchołków:
// R jasność, G ile wolno poza szkło, A krycie.
shader_type canvas_item;

uniform sampler2D smoke_map : filter_linear, repeat_disable; // R pełno, G razy `out` źródła
uniform sampler2D plate : filter_linear, repeat_disable;
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform vec2 air_at = vec2(0.0);
uniform vec4 own_air = vec4(0.0); // rgb, a = 1: własna barwa zamiast pobranej z obrazu
uniform float flash = 0.0;

varying vec2 at;
varying vec4 tint; // w fragment() COLOR jest już przemnożone przez teksturę

void vertex() {
	at = VERTEX / art_px;
	tint = COLOR;
}

void fragment() {
	vec4 puff = texture(TEXTURE, UV);
	vec3 air = mix(textureLod(plate, air_at / art_px, 0.0).rgb, own_air.rgb, own_air.a);
	vec2 room = texture(smoke_map, at).rg;
	vec3 here = textureLod(plate, at, 0.0).rgb;
	// kłąb: cień spodu i światło wierzchu, zmieszane z barwą miejsca, żeby siedział w obrazie
	vec3 lit = air * mix(0.55, 1.25, smoothstep(0.15, 0.8, puff.r)) * tint.r;
	lit = mix(lit, here * (0.7 + puff.r), 0.4) + air * flash * 0.35;
	COLOR = vec4(lit, puff.a * tint.a * max(room.r, room.g * tint.g));
}
