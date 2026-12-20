// Wygrane v2 (mieszanie addytywne – żar, poświaty) – biała maska Animatora barwiona modulate (token Pal); pęknięcia / zacieki odsłaniane kanałem R
// (kolejność 0..1) do `progress` (kontrakt art/anim_v3/reels_bonus_src/wygrane_v2/README.md, fx_crack_*).
shader_type canvas_item;
render_mode blend_add;

uniform float progress = 2.0;   // > 1 – całość
uniform float use_r = 0.0;      // 1 – R = kolejność odsłaniania (dane), barwa tylko z modulate

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float a = t.a;
	vec3 c = COLOR.rgb * t.rgb;
	if (use_r > 0.5) {
		a *= 1.0 - smoothstep(progress - 0.04, progress, t.r);
		c = COLOR.rgb;
	}
	COLOR = vec4(c, a * COLOR.a);
}
