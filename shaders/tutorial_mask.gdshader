// Portret przyciety do ksztaltu ramy (samouczek, 26.12.2026): alfa z maski.
shader_type canvas_item;

uniform sampler2D mask : filter_linear;

void fragment() {
	COLOR.a *= texture(mask, UV).a;
}
