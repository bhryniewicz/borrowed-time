// Zniszczona pułapka (scripts/ui/machine_damage_fx.gd): kopia bryły nad bryłą – wygaszona, osmalona i popękana wg maski
// `trap_dmg_mask` (R – od ilu osmala, G – od ilu pęka). Kolory (tokeny Pal) ustawia skrypt.
shader_type canvas_item;
render_mode unshaded;

const float SOOT = 0.5;
const float CRACK = 0.62;

uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 rect_size = vec2(120.0);
uniform vec2 mask_side = vec2(1.0, 0.0); // (−1, 1) – odbicie
uniform float ember : hint_range(0.0, 1.0) = 0.0;
uniform vec4 soot_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 crack_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0);

varying vec2 at;

void vertex() {
	at = VERTEX / rect_size;
}

// Próg z gładkim brzegiem: 0 poniżej, 1 powyżej.
float over(float v, float edge) {
	float w = max(fwidth(v), 0.004);
	return smoothstep(edge - w, edge + w, v);
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 m = texture(mask, vec2(at.x * mask_side.x + mask_side.y, at.y)).rg;
	float lum = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float lamp = smoothstep(0.18, 0.45, max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b)));
	vec3 rgb = mix(t.rgb, vec3(lum) * vec3(0.86, 0.80, 0.88), max(lamp, 0.6)); // bez świateł
	float s = mix(0.57, mix(0.35, 0.0, over(m.r, SOOT)), over(m.r, SOOT * 0.55)); // sylwetka ma zostać czytelna
	rgb = mix(rgb, soot_color.rgb, s);
	rgb = mix(crack_color.rgb, rgb, over(m.g, CRACK));
	rgb = mix(mix(crack_color.rgb, ember_color.rgb, ember), rgb, over(m.g, CRACK * 0.62));
	COLOR = vec4(rgb, t.a);
}
