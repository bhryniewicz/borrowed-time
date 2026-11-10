// Maska ikony węzła drzewa (v3, G3 → E8): ikona-kafel przycięta do kształtu węzła – 0 koło, 1 ośmiokąt (płaski
// bok, `radius` = apotema), 2 romb (`radius` = pół przekątnej), w UV ikony. Krawędź wygładzona (ilustracja v3).
// E8 (wzorzec ScreenScarTree v3): przygaszenie jak filtry SVG wzorca – `sat` (nasycenie) i `mul` (mnożnik kanałów):
// dimO (otwarty) sat 1, mul .62/.58/.6; dimL (zablokowany) sat .1, mul .4/.4/.45; dimP (Pakt zablokowany) sat .5,
// mul .5/.4/.42. Efekty wyrycia na węźle: `flash` (rozbielenie do `flash_color`, błysk po wyryciu), `tint`
// (zalanie kolorem `tint_color` – pęknięcie szwów przy resecie), `wipe` (odsłanianie
// ikony alfą klatki taśmy `scar_tree_carve` – region klatki w `wipe_rect`, UV taśmy). Modulate zachowane.
shader_type canvas_item;

uniform int shape = 0;
uniform float radius = 0.5;
uniform float sat = 1.0;
uniform vec3 mul = vec3(1.0);
uniform float flash = 0.0;
uniform vec3 flash_color = vec3(1.0);
uniform float tint = 0.0;
uniform vec3 tint_color = vec3(1.0, 0.0, 0.0);
uniform bool use_wipe = false;
uniform sampler2D wipe_tex : filter_linear;
uniform vec4 wipe_rect = vec4(0.0, 0.0, 1.0, 1.0);

void fragment() {
	vec4 c = COLOR;  // Godot 4: COLOR = tekstura × modulate (bez ponownego mnożenia – inaczej ikona ciemnieje)
	float g = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	c.rgb = mix(vec3(g), c.rgb, sat) * mul;
	c.rgb = mix(c.rgb, flash_color, clamp(flash, 0.0, 1.0));
	c.rgb = mix(c.rgb, tint_color, clamp(tint, 0.0, 1.0));
	vec2 a = abs(UV - vec2(0.5));
	float d = length(a);
	if (shape == 1) {
		d = max(max(a.x, a.y), (a.x + a.y) * 0.7071);
	} else if (shape == 2) {
		d = a.x + a.y;
	}
	float fw = max(fwidth(d), 0.0005);
	c.a *= 1.0 - smoothstep(radius - fw, radius + fw, d);
	if (use_wipe) {
		c.a *= texture(wipe_tex, wipe_rect.xy + UV * wipe_rect.zw).a;
	}
	COLOR = c;
}
