// Zasłona po zatwierdzeniu postaci („play life”): farba w kolorze postaci zalewa cały ekran w kolejności maski
// motywu (char_enter_motif_<id>.R), tuż za nią czerń z rysunkiem motywu (B), który gaśnie; koniec – pełna czerń.
// `fade_only` („Ogranicz ruch”) – zwykłe ściemnienie. Rysowane nad całym UI ekranu.
shader_type canvas_item;
#include "res://shaders/char_enter_common.gdshaderinc"

uniform sampler2D mask : filter_linear, repeat_disable;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool fade_only = false;
uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 accent : source_color = vec4(0.6, 0.1, 0.1, 1.0);
uniform vec4 accent_dark : source_color = vec4(0.3, 0.05, 0.05, 1.0);
uniform vec4 accent_rim : source_color = vec4(0.9, 0.2, 0.2, 1.0);

void fragment() {
	if (fade_only || progress >= 1.0) {
		COLOR = vec4(ink.rgb, progress);
	} else {
		vec3 m = texture(mask, UV).rgb;
		float grain = e_fbm(UV * vec2(24.0, 13.0));
		float at = m.r * 0.42;
		float lay = smoothstep(at, at + 0.012, progress);
		float dk = at + 0.13 + 0.1 * (grain - 0.5);
		float dark = smoothstep(dk, dk + 0.1, progress);
		float lead = 1.0 - smoothstep(0.0, 0.06, progress - at);
		vec3 paint = mix(accent_dark.rgb, accent.rgb, smoothstep(0.25, 0.7, grain));
		paint = mix(paint, accent_rim.rgb, clamp(lead * 0.8 + m.b * 0.6, 0.0, 1.0));
		float glow = 1.0 - smoothstep(0.6, 0.97, progress);
		vec3 col = mix(paint, ink.rgb + accent_rim.rgb * m.b * glow, dark);
		COLOR = vec4(col, lay);
	}
}
