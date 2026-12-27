// Poświata gotowej umiejętności (scripts/ui/battle_skill_slots.gd): światło wnęki z panelu (każdy wariant ma swój
// kształt i barwę) przemalowane na kolor umiejętności. Kolor i siła = modulacja rysunku, `core` = najjaśniejsze miejsce.
shader_type canvas_item;

uniform vec4 core : source_color = vec4(1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = max(t.r, max(t.g, t.b));
	vec3 c = tint.rgb * smoothstep(0.0, 0.7, l);
	COLOR = vec4(mix(c, core.rgb, 0.7 * smoothstep(0.7, 1.0, l)), t.a * tint.a);
}
