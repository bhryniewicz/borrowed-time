// Taśmy przemiany automatu (kurtyna krwi, szczeliny żaru – ReelBonusMorph) w zieleni Alembiku: te same klatki, czerwone
// tokeny zamienione na stopnie `void-deep` → `grace-dark` → `grace`. Używa AlembicDistillPanel.
shader_type canvas_item;

uniform vec4 deep : source_color = vec4(0.0, 0.0, 0.0, 1.0);   // Pal.VOID_DEEP
uniform vec4 dark : source_color = vec4(0.0, 0.5, 0.0, 1.0);   // Pal.GRACE_DARK
uniform vec4 light : source_color = vec4(0.0, 1.0, 0.0, 1.0);  // Pal.GRACE
uniform vec4 pale : source_color = vec4(1.0);                  // jasny brzeg szczelin

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 o = deep.rgb;
	if (c.g > 0.5) {
		o = pale.rgb;
	} else if (c.r > 0.8) {  // alarm
		o = light.rgb;
	} else if (c.r > 0.55) {  // blood
		o = dark.rgb;
	} else if (c.r > 0.33) {  // scab
		o = mix(deep.rgb, dark.rgb, 0.62);
	} else if (c.r > 0.12) {  // scab-dark, scab-deep
		o = mix(deep.rgb, dark.rgb, 0.30);
	}
	COLOR = vec4(o, c.a) * COLOR.a;
}
