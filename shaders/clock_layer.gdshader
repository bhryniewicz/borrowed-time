shader_type canvas_item;
// Warstwa zegara terminu (scripts/ui/j4/clock_niche.gd). `dial` = tarcza: część od wskazówki do XII (pozostały czas)
// z tekstury węzła, część miniona – z `spent`, w końcówce pozostały czas przechodzi w `red`. `gray` = pauza.
uniform sampler2D spent : filter_linear_mipmap;
uniform sampler2D red : filter_linear_mipmap;
uniform bool dial = false;
uniform vec2 center = vec2(0.5, 0.525);
uniform float left_frac : hint_range(0.0, 1.0) = 1.0;
uniform float red_amt : hint_range(0.0, 1.0) = 0.0;
uniform float gain_from : hint_range(0.0, 1.0) = 0.0;  // odzyskany wycinek (zysk czasu): od tej części terminu…
uniform float gain_amt : hint_range(0.0, 1.0) = 0.0;  // …rozjaśniony z tą siłą
uniform float gray : hint_range(0.0, 1.0) = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 1.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (dial) {
		vec2 p = UV - center;
		float gone = atan(p.x, -p.y) / TAU;  // 0 na XII, zgodnie z ruchem wskazówek
		gone = gone < 0.0 ? gone + 1.0 : gone;
		float left = 1.0 - gone;  // część terminu w tym miejscu tarczy
		float aa = 0.0032 / max(length(p) * TAU, 0.05);
		float on = left_frac >= 0.9995 ? 1.0 : smoothstep(-aa, aa, left_frac - left);
		on *= left_frac <= 0.0005 ? 0.0 : 1.0;
		vec4 live = mix(c, texture(red, UV) * vec4(1.3, 1.1, 1.1, 1.0), red_amt);
		live.rgb *= 1.0 + gain_amt * 0.4 * smoothstep(-aa, aa, left - gain_from);
		c = vec4(mix(texture(spent, UV).rgb, live.rgb, on), c.a);
	}
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(l) * vec3(0.94, 0.94, 1.06), gray) * dim;
	COLOR = c * tint;
}
