// Uszkodzona pułapka (scripts/ui/machine_damage_fx.gd): kopia bryły nad bryłą – zostaje z niej tylko osmalenie i pęknięcia
// z maski `trap_dmg_mask` (R – od ilu osmala, G – od ilu pęka), przygaszenie `dim`, a przy `dead` cała bryła bez świateł.
// `wipe` (naprawa): powyżej tej wysokości już czysto, na granicy jasny pas. Kolory (tokeny Pal) ustawia skrypt.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform vec2 rect_size = vec2(120.0);
uniform vec2 mask_side = vec2(1.0, 0.0); // (−1, 1) – odbicie
uniform float soot : hint_range(0.0, 1.0) = 0.0;
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform float dead : hint_range(0.0, 1.0) = 0.0;
uniform float ember : hint_range(0.0, 1.0) = 0.0;
uniform float wipe = -1.0;
uniform vec4 soot_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 crack_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0);
uniform vec4 band_color : source_color = vec4(1.0);

varying vec2 at;

void vertex() {
	at = VERTEX / rect_size;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 m = texture(mask, vec2(at.x * mask_side.x + mask_side.y, at.y)).rg;
	float lum = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float lamp = smoothstep(0.18, 0.45, max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b)));
	vec3 cold = mix(t.rgb, vec3(lum) * vec3(0.86, 0.80, 0.88), max(lamp, 0.6));
	vec3 rgb = mix(vec3(0.0), cold, dead);
	float a = mix(dim, 1.0, dead);
	float s = (m.r <= soot * 0.55 ? 0.82 : (m.r <= soot ? 0.5 : 0.0)) * (1.0 - 0.3 * dead); // zepsuta: sylwetka ma zostać czytelna
	rgb = mix(mix(rgb, soot_color.rgb, s / max(s + a * (1.0 - s), 0.001)), rgb, step(s, 0.0));
	a = s + a * (1.0 - s);
	if (m.g <= crack) {
		rgb = m.g <= crack * 0.62 ? mix(crack_color.rgb, ember_color.rgb, ember) : crack_color.rgb;
		a = 1.0;
	}
	float clean = step(at.y, wipe);
	a *= 1.0 - clean;
	float band = 1.0 - step(0.02, abs(at.y - wipe));
	rgb = mix(rgb, band_color.rgb, band);
	a = max(a, band * 0.75);
	COLOR = vec4(rgb, a * t.a);
}
