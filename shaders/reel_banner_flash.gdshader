// Komunikat „OSTATECZNA PRÓBA” v6 (Karta Wyroku): błysk sprite'a – piksele zalane kolorem `flash_color`
// w proporcji `amount` (uderzenie karty, odsłonięcie, ciemna sylwetka napisu przed uderzeniem), alfa bez zmian.
// Kolor ustawia skrypt z tokenów `Pal` (gładkie przejścia – decyzja autora dla komunikatu).
shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = COLOR;  // Godot 4: COLOR w fragment() = tekstura × modulate
	COLOR = vec4(mix(c.rgb, flash_color.rgb, amount), c.a);
}
