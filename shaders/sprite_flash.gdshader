// Błysk sprite'a (pomocnicy v5): kolor `flash_color` nałożony na piksele tekstury w proporcji `amount` (0..1),
// alfa z tekstury bez zmian. Kolor ustawia skrypt z tokenów `Pal` (grace / alarm / bone-shade).
shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = COLOR;  // Godot 4: COLOR w fragment() = tekstura × modulate (bez ponownego mnożenia przez TEXTURE)
	COLOR = vec4(mix(c.rgb, flash_color.rgb, amount), c.a);
}
