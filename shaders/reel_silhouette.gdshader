// Sylwetka tekstury w kolorze wywołania rysowania (automat v3 – obwódka trafionych symboli w barwie symbolu).
// Kolor i alfa = modulate z draw_texture* (kolor przewodni symbolu z data/assets.json `accent` – token palety);
// z tekstury bierzemy tylko alfę.
shader_type canvas_item;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * tint.a);
}
