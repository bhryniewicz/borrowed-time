// Przejście między ilustracjami postaci przy „Ogranicz ruch”: zwykłe przenikanie `old_tex` → TEXTURE.
// Ilustracja świata (filtr liniowy).
shader_type canvas_item;
#include "res://shaders/char_enter_common.gdshaderinc"  // kadr: zoom / breath (domyślnie bez zmian)

uniform sampler2D old_tex : filter_linear_mipmap, repeat_disable;
uniform bool has_old = false;
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec4 old = has_old ? texture(old_tex, frame_uv(UV)) : vec4(ink.rgb, 1.0);
	COLOR = mix(old, texture(TEXTURE, frame_uv(UV)), progress);
}
