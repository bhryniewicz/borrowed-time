// Taśmy z alfą przemnożoną zapisane stratnie (WebP): kolor nie może być większy od alfy – inaczej wokół drobnych
// odłamków świecą kwadraty kompresji.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

void fragment() {
	COLOR.rgb = min(COLOR.rgb, vec3(COLOR.a));
}
