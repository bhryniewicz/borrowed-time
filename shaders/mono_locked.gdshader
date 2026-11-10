// M10 (Grafik): ikona zablokowanej zębatki drzewka Maszyny – monochrom w tokenach żelaza zamiast przezroczystości
// (kamień M10 §5: „zablokowane ikony rysowane w `ash-light` monochrom”). Jasność piksela → 3 tokeny podane przez
// skrypt z `Pal` (`col_dark` obrys, `col_mid`, `col_light` = ash-light). Alfa zostaje 0/255.
shader_type canvas_item;

uniform vec4 col_dark : source_color;
uniform vec4 col_mid : source_color;
uniform vec4 col_light : source_color;
// v3 (G7): malowana ikona (filtr liniowy) – szarość ciągła między col_dark a col_light zamiast 3 progów; alfa z pliku.
uniform bool soft = false;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	if (soft) {
		vec3 g = l < 0.5 ? mix(col_dark.rgb, col_mid.rgb, l * 2.0) : mix(col_mid.rgb, col_light.rgb, l * 2.0 - 1.0);
		COLOR = vec4(g, c.a);
	} else {
		vec3 o = l < 0.16 ? col_dark.rgb : (l < 0.5 ? col_mid.rgb : col_light.rgb);
		COLOR = vec4(o, c.a < 0.5 ? 0.0 : 1.0);
	}
}
