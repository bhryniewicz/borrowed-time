// CanvasGroup z wyciętym prostokątem: przez otwór kabiny windy widać grę pod spodem (floor_transition.gd).
// (Dziecko z `blend_disabled` psuło mieszanie wszystkiemu, co rysuje się po nim – renderer zgodności, Godot 4.7.)
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 hole;  // x0, y0, x1, y1 w SCREEN_UV

void fragment() {
	vec4 c = textureLod(screen_tex, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	vec2 in_hole = step(hole.xy, SCREEN_UV) * step(SCREEN_UV, hole.zw);
	COLOR *= vec4(c.rgb, c.a * (1.0 - in_hole.x * in_hole.y));
}
