// Maszyna z życiem (MachineHealthView): `dead` – zepsuta (szara i przygaszona), `flash` – krótki błysk trafienia
// albo naprawy w kolorze `flash_color` (token z Pal ustawia skrypt). Alfa z tekstury bez zmian.
shader_type canvas_item;

uniform float dead : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dead_tint : source_color = vec4(1.0);
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = COLOR;
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 cold = dead_tint.rgb * g * 2.4;
	c.rgb = mix(mix(c.rgb, cold, dead), flash_color.rgb, flash);
	COLOR = c;
}
